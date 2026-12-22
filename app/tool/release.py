#!/usr/bin/env python3
"""OASX 的唯一发布入口。

发布顺序固定为：标签推送创建草稿 -> 产物上传并逐条回读 -> 生成并签名更新清单
-> 草稿转正式 -> 可选镜像。任何一步失败都在切换活动清单前停止。
"""

from __future__ import annotations

import argparse
import base64
import hashlib
import json
import logging
import os
import re
import sys
import xml.etree.ElementTree as ET
from dataclasses import dataclass, field, replace
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Any, Iterable, Mapping, Protocol, Sequence
from urllib.parse import quote

import requests
from cryptography.exceptions import InvalidSignature
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric.ed25519 import (
    Ed25519PrivateKey,
    Ed25519PublicKey,
)

APP_ID = "com.oas.oasx"
REPOSITORY = "nearaura/OASX"
UPDATE_PUBLIC_KEY_B64 = "vCbe9FtRnZdvwLNwGLX0gxZ21lWcgt1eIZY7S+6KC+o="
UTC8 = timezone(timedelta(hours=8))
RELEASE_PAGE = "https://github.com/{repo}/releases/tag/{tag}"
SPARKLE_NS = "http://www.andymatuschak.org/xml-namespaces/sparkle"
ET.register_namespace("sparkle", SPARKLE_NS)
_METADATA_RE = re.compile(r"\n\n<!-- oasx-release: (\{.*?\}) -->\s*$", re.DOTALL)
_VERSION_RE = re.compile(r"^v?(\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?)$")
_SEMVER_RE = re.compile(r"^(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.-]+))?$")

logger = logging.getLogger("oasx.release")


class ReleaseError(RuntimeError):
    pass


class SignatureError(ReleaseError):
    pass


@dataclass(frozen=True)
class ArtifactSpec:
    name: str
    platform: str
    architecture: str
    content_type: str


@dataclass(frozen=True)
class ReleasePlan:
    tag: str
    version: str
    build: int
    channel: str
    prerelease: bool
    notes: str
    published_at: datetime

    def body(self) -> str:
        metadata = {
            "version": self.version,
            "build": self.build,
            "channel": self.channel,
            "publishedAt": self.published_at.isoformat(),
        }
        marker = json.dumps(metadata, sort_keys=True, separators=(",", ":"))
        notes = self.notes.rstrip()
        return f"{notes}\n\n<!-- oasx-release: {marker} -->"

    def release_page(self, repo: str = REPOSITORY) -> str:
        return RELEASE_PAGE.format(repo=repo, tag=self.tag)


@dataclass(frozen=True)
class AssetInfo:
    name: str
    size: int
    digest: str | None
    download_url: str
    id: int | str
    url: str | None = None


@dataclass
class ReleaseInfo:
    id: int | str
    tag: str
    name: str
    body: str
    draft: bool
    prerelease: bool
    created_at: datetime | None
    assets: dict[str, AssetInfo] = field(default_factory=dict)
    upload_url: str = ""
    html_url: str = ""


@dataclass(frozen=True)
class FeedCandidate:
    version: str
    build: int
    source: str


@dataclass(frozen=True)
class ManifestFile:
    name: str
    data: bytes
    content_type: str


def version_from_tag(tag: str) -> str:
    match = _VERSION_RE.fullmatch(tag.strip())
    if match is None:
        raise ReleaseError(f"发布标签必须是 vX.Y.Z 或 vX.Y.Z-预发布后缀：{tag}")
    return match.group(1)


def tag_for_version(version: str) -> str:
    if not _VERSION_RE.fullmatch(f"v{version}"):
        raise ReleaseError(f"版本号不是合法的 semver：{version}")
    return f"v{version}"


def channel_for(version: str) -> str:
    return "beta" if "-" in version else "stable"


def build_number(now: datetime) -> int:
    local = now.astimezone(UTC8)
    stamp = int(f"{local.month:02d}{local.day:02d}{local.hour:02d}{local.minute:02d}")
    value = (local.year - 2026) * 100_000_000 + stamp
    if value <= 0:
        raise ReleaseError("构建号必须大于 0，检查系统时钟。")
    return value


def build_plan(
    *,
    tag: str | None,
    version: str | None,
    channel: str | None,
    now: datetime,
    notes: str,
) -> ReleasePlan:
    if version is None:
        if tag is None:
            raise ReleaseError("必须提供 --tag 或 --version。")
        version = version_from_tag(tag)
        tag = tag_for_version(version)
    else:
        expected_tag = tag_for_version(version)
        if tag is not None and tag != expected_tag:
            raise ReleaseError(f"标签 {tag} 与版本 {version} 不一致。")
        tag = expected_tag
    selected_channel = channel or channel_for(version)
    if selected_channel not in {"stable", "beta"}:
        raise ReleaseError(f"不支持的渠道：{selected_channel}")
    prerelease = "-" in version or selected_channel == "beta"
    if selected_channel == "stable" and "-" in version:
        raise ReleaseError("预发布版本不能发布到 stable 渠道。")
    published = now.astimezone(UTC8).replace(microsecond=0)
    return ReleasePlan(
        tag=tag,
        version=version,
        build=build_number(now),
        channel=selected_channel,
        prerelease=prerelease,
        notes=notes,
        published_at=published,
    )


def parse_portable_datetime(value: str) -> datetime:
    parsed = datetime.fromisoformat(value)
    if parsed.tzinfo is None:
        parsed = parsed.replace(tzinfo=UTC8)
    return parsed


def plan_from_release(release: ReleaseInfo) -> ReleasePlan:
    match = _METADATA_RE.search(release.body)
    if match is None:
        raise ReleaseError(
            f"Release {release.tag} 缺少 oasx-release 元数据标记，不能继续发布。"
        )
    try:
        metadata = json.loads(match.group(1))
        version = metadata["version"]
        build = int(metadata["build"])
        channel = metadata["channel"]
        published = parse_portable_datetime(metadata["publishedAt"])
    except (KeyError, TypeError, ValueError, json.JSONDecodeError) as error:
        raise ReleaseError(f"Release {release.tag} 的元数据损坏：{error}") from error
    notes = release.body[: match.start()].rstrip()
    return ReleasePlan(
        tag=release.tag,
        version=version,
        build=build,
        channel=channel,
        prerelease="-" in version or channel == "beta",
        notes=notes,
        published_at=published,
    )


def release_notes(body: str) -> str:
    match = _METADATA_RE.search(body)
    return (body[: match.start()] if match else body).rstrip()


def artifacts_for(tag: str) -> tuple[ArtifactSpec, ...]:
    return (
        ArtifactSpec(
            name=f"oasx_{tag}_windows.zip",
            platform="windows",
            architecture="x64",
            content_type="application/zip",
        ),
        ArtifactSpec(
            name=f"oasx_{tag}_universal.apk",
            platform="android",
            architecture="universal",
            content_type="application/vnd.android.package-archive",
        ),
        ArtifactSpec(
            name=f"oasx_{tag}_armeabi-v7a.apk",
            platform="android",
            architecture="armv7",
            content_type="application/vnd.android.package-archive",
        ),
        ArtifactSpec(
            name=f"oasx_{tag}_arm64-v8a.apk",
            platform="android",
            architecture="arm64",
            content_type="application/vnd.android.package-archive",
        ),
        ArtifactSpec(
            name=f"oasx_{tag}_x86_64.apk",
            platform="android",
            architecture="x64",
            content_type="application/vnd.android.package-archive",
        ),
    )


def artifact_specs_for_platform(tag: str, platform: str) -> tuple[ArtifactSpec, ...]:
    specs = artifacts_for(tag)
    if platform == "all":
        return specs
    selected = tuple(spec for spec in specs if spec.platform == platform)
    if not selected:
        raise ReleaseError(f"不支持的平台：{platform}")
    return selected


def manifest_names(platform: str) -> tuple[str, str]:
    if platform == "windows":
        return ("appcast.xml", "appcast.xml.sig")
    if platform == "android":
        return ("release.json", "release.json.sig")
    raise ReleaseError(f"不支持的平台：{platform}")


def required_manifest_names() -> tuple[str, ...]:
    return ("appcast.xml", "appcast.xml.sig", "release.json", "release.json.sig")


def _sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def _b64_signature(data: bytes) -> str:
    key = _signing_key()
    return base64.b64encode(key.sign(data)).decode("ascii")


def _load_public_key() -> Ed25519PublicKey:
    return Ed25519PublicKey.from_public_bytes(base64.b64decode(UPDATE_PUBLIC_KEY_B64))


def verify_signature(data: bytes, signature_b64: str) -> None:
    try:
        _load_public_key().verify(base64.b64decode(signature_b64.strip()), data)
    except (InvalidSignature, ValueError) as error:
        raise SignatureError("更新清单签名校验失败。") from error


def _signing_key() -> Ed25519PrivateKey:
    raw = os.environ.get("OASX_UPDATE_SIGNING_KEY", "").strip()
    pem = os.environ.get("OASX_UPDATE_SIGNING_KEY_PEM", "").strip()
    key_file = os.environ.get("OASX_UPDATE_SIGNING_KEY_FILE", "").strip()
    if raw:
        try:
            return Ed25519PrivateKey.from_private_bytes(base64.b64decode(raw))
        except ValueError as error:
            raise ReleaseError("OASX_UPDATE_SIGNING_KEY 不是合法的 base64 Ed25519 种子。") from error
    if pem:
        try:
            return serialization.load_pem_private_key(pem.encode("utf-8"), password=None)
        except ValueError as error:
            raise ReleaseError("OASX_UPDATE_SIGNING_KEY_PEM 不是合法的 Ed25519 私钥。") from error
    if key_file:
        data = Path(key_file).read_bytes()
        if len(data) == 32:
            return Ed25519PrivateKey.from_private_bytes(data)
        try:
            return serialization.load_pem_private_key(data, password=None)
        except ValueError as error:
            raise ReleaseError(f"无法读取签名私钥文件：{key_file}") from error
    raise ReleaseError(
        "未提供签名私钥，请设置 OASX_UPDATE_SIGNING_KEY 或 OASX_UPDATE_SIGNING_KEY_FILE。"
    )


def _local_name(tag: str) -> str:
    return tag.rsplit("}", 1)[-1]


def _first_text(element: ET.Element, name: str) -> str | None:
    value = None
    for child in element.iter():
        if _local_name(child.tag) == name:
            text = (child.text or "").strip()
            if text:
                return text
    for node in element.iter():
        for attr_name, attr_value in node.attrib.items():
            if _local_name(attr_name) == name and attr_value.strip():
                value = attr_value.strip()
                break
        if value:
            return value
    return None


def _appcast_item_candidate(
    item: ET.Element,
    *,
    channel: str,
    architecture: str,
) -> FeedCandidate | None:
    version = _first_text(item, "shortVersionString")
    build_text = _first_text(item, "version")
    if version is None or build_text is None:
        return None
    try:
        build = int(build_text)
    except ValueError:
        return None
    item_channel = _first_text(item, "channel") or "stable"
    item_platform = _first_text(item, "platform") or "windows"
    item_arch = _first_text(item, "architecture") or "x64"
    if item_channel != channel or item_platform != "windows" or item_arch != architecture:
        return None
    if channel == "stable" and "-" in version:
        return None
    return FeedCandidate(version=version, build=build, source="")


def parse_appcast(data: bytes, *, channel: str, architecture: str = "x64") -> FeedCandidate | None:
    try:
        root = ET.fromstring(data)
    except ET.ParseError as error:
        raise ReleaseError("appcast 不是合法 XML。") from error
    candidates = [
        candidate
        for item in root.iter()
        if _local_name(item.tag) == "item"
        for candidate in [_appcast_item_candidate(item, channel=channel, architecture=architecture)]
        if candidate is not None
    ]
    return select_candidate(candidates)


def parse_release_json(
    data: bytes, *, channel: str, architecture: str = "arm64"
) -> FeedCandidate | None:
    try:
        manifest = json.loads(data.decode("utf-8"))
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise ReleaseError("release.json 不是合法 JSON。") from error
    if not isinstance(manifest, dict):
        raise ReleaseError("release.json 根节点必须是对象。")
    if manifest.get("schema") != 1 or manifest.get("appId") != APP_ID:
        raise ReleaseError("release.json 的 schema 或 appId 不受支持。")
    if manifest.get("channel") != channel:
        return None
    version = manifest.get("version")
    build = manifest.get("build")
    if not isinstance(version, str) or not isinstance(build, int):
        raise ReleaseError("release.json 缺少版本或构建号。")
    if channel == "stable" and "-" in version:
        return None
    assets = manifest.get("assets")
    if not isinstance(assets, list) or not any(
        isinstance(asset, dict)
        and asset.get("platform") == "android"
        and asset.get("channel", channel) == channel
        and asset.get("architecture") == architecture
        for asset in assets
    ):
        return None
    return FeedCandidate(version=version, build=build, source="")


def compare_versions(left: str, right: str) -> int:
    left_match = _SEMVER_RE.fullmatch(left)
    right_match = _SEMVER_RE.fullmatch(right)
    if left_match is None or right_match is None:
        raise ReleaseError(f"无法比较版本：{left} / {right}")
    left_core = tuple(int(left_match.group(index)) for index in range(1, 4))
    right_core = tuple(int(right_match.group(index)) for index in range(1, 4))
    if left_core != right_core:
        return 1 if left_core > right_core else -1
    left_pre = left_match.group(4)
    right_pre = right_match.group(4)
    if left_pre is None and right_pre is None:
        return 0
    if left_pre is None:
        return 1
    if right_pre is None:
        return -1
    left_parts = left_pre.split(".")
    right_parts = right_pre.split(".")
    for left_part, right_part in zip(left_parts, right_parts):
        if left_part == right_part:
            continue
        left_numeric = left_part.isdigit()
        right_numeric = right_part.isdigit()
        if left_numeric and right_numeric:
            return 1 if int(left_part) > int(right_part) else -1
        if left_numeric != right_numeric:
            return 1 if left_numeric else -1
        return 1 if left_part > right_part else -1
    if len(left_parts) == len(right_parts):
        return 0
    return 1 if len(left_parts) > len(right_parts) else -1


def select_candidate(candidates: Iterable[FeedCandidate]) -> FeedCandidate | None:
    selected: FeedCandidate | None = None
    for candidate in candidates:
        if selected is None:
            selected = candidate
            continue
        comparison = compare_versions(candidate.version, selected.version)
        if comparison > 0 or (
            comparison == 0 and candidate.build > selected.build
        ):
            selected = candidate
    return selected


def build_appcast(
    plan: ReleasePlan,
    artifact: ArtifactSpec,
    data: bytes,
    repo: str = REPOSITORY,
) -> bytes:
    signature = _b64_signature(data)
    root = ET.Element("rss", {"version": "2.0"})
    channel_node = ET.SubElement(root, "channel")
    ET.SubElement(channel_node, "title").text = "OASX"
    ET.SubElement(channel_node, "link").text = plan.release_page(repo)
    ET.SubElement(channel_node, "description").text = "OASX 更新源"
    item = ET.SubElement(channel_node, "item")
    ET.SubElement(item, "title").text = f"OASX {plan.version}"
    ET.SubElement(item, "link").text = plan.release_page(repo)
    ET.SubElement(item, "description").text = plan.notes
    ET.SubElement(item, f"{{{SPARKLE_NS}}}version").text = str(plan.build)
    ET.SubElement(item, f"{{{SPARKLE_NS}}}shortVersionString").text = plan.version
    ET.SubElement(item, f"{{{SPARKLE_NS}}}channel").text = plan.channel
    ET.SubElement(item, f"{{{SPARKLE_NS}}}platform").text = "windows"
    ET.SubElement(item, f"{{{SPARKLE_NS}}}architecture").text = artifact.architecture
    ET.SubElement(item, f"{{{SPARKLE_NS}}}sha256").text = _sha256(data)
    ET.SubElement(item, f"{{{SPARKLE_NS}}}publishedAt").text = plan.published_at.isoformat()
    ET.SubElement(
        item,
        "enclosure",
        {
            "url": artifact.name,
            "length": str(len(data)),
            "type": artifact.content_type,
            f"{{{SPARKLE_NS}}}edSignature": signature,
        },
    )
    ET.indent(root, space="  ")
    return ET.tostring(root, encoding="utf-8", xml_declaration=True) + b"\n"


def build_release_json(
    plan: ReleasePlan,
    artifacts: Sequence[tuple[ArtifactSpec, bytes]],
    repo: str = REPOSITORY,
) -> bytes:
    assets = []
    for artifact, data in artifacts:
        assets.append(
            {
                "platform": "android",
                "architecture": artifact.architecture,
                "channel": plan.channel,
                "url": artifact.name,
                "fileName": artifact.name,
                "size": len(data),
                "sha256": _sha256(data),
                "signature": _b64_signature(data),
            }
        )
    manifest = {
        "schema": 1,
        "appId": APP_ID,
        "channel": plan.channel,
        "version": plan.version,
        "build": plan.build,
        "publishedAt": plan.published_at.isoformat(),
        "notes": plan.notes,
        "releasePage": plan.release_page(repo),
        "assets": assets,
    }
    return (json.dumps(manifest, ensure_ascii=False, indent=2, sort_keys=True) + "\n").encode(
        "utf-8"
    )


def build_manifests(
    plan: ReleasePlan,
    artifacts: Mapping[str, tuple[ArtifactSpec, bytes]],
    *,
    platform: str,
    repo: str = REPOSITORY,
) -> list[ManifestFile]:
    files: list[ManifestFile] = []
    if platform in {"all", "windows"}:
        spec = next(spec for spec in artifacts_for(plan.tag) if spec.platform == "windows")
        data = artifacts[spec.name][1]
        appcast = build_appcast(plan, spec, data, repo=repo)
        files.extend(
            [
                ManifestFile("appcast.xml", appcast, "application/xml"),
                ManifestFile(
                    "appcast.xml.sig",
                    (_b64_signature(appcast) + "\n").encode("ascii"),
                    "text/plain",
                ),
            ]
        )
    if platform in {"all", "android"}:
        selected = [
            (spec, artifacts[spec.name][1])
            for spec in artifacts_for(plan.tag)
            if spec.platform == "android"
        ]
        release_json = build_release_json(plan, selected, repo=repo)
        files.extend(
            [
                ManifestFile("release.json", release_json, "application/json"),
                ManifestFile(
                    "release.json.sig",
                    (_b64_signature(release_json) + "\n").encode("ascii"),
                    "text/plain",
                ),
            ]
        )
    return files


def _content_type(name: str) -> str:
    if name.endswith(".zip"):
        return "application/zip"
    if name.endswith(".apk"):
        return "application/vnd.android.package-archive"
    if name.endswith(".json"):
        return "application/json"
    if name.endswith(".xml"):
        return "application/xml"
    return "text/plain"


def _read_required_artifact(
    host: ReleaseHost,
    release: ReleaseInfo,
    spec: ArtifactSpec,
) -> bytes:
    asset = release.assets.get(spec.name)
    if asset is None:
        raise ReleaseError(f"Release {release.tag} 缺少必需产物：{spec.name}")
    data = host.read_asset(release, asset)
    digest = asset.digest
    if digest is not None:
        expected = digest.removeprefix("sha256:").lower()
        if _sha256(data) != expected:
            raise ReleaseError(f"Release {release.tag} 的产物回读校验失败：{spec.name}")
    return data


def upload_and_verify(
    host: ReleaseHost,
    release: ReleaseInfo,
    name: str,
    data: bytes,
    *,
    content_type: str | None = None,
) -> AssetInfo:
    existing = release.assets.get(name)
    if existing is not None:
        existing_data = host.read_asset(release, existing)
        if existing_data == data:
            return existing
        if not release.draft:
            raise ReleaseError(
                f"Release {release.tag} 已正式发布，不能覆盖版本化文件：{name}"
            )
        host.delete_asset(release, existing)
        release.assets.pop(name, None)
    if not release.draft:
        raise ReleaseError(f"Release {release.tag} 已正式发布，不能新增产物：{name}")
    asset = host.upload_asset(
        release,
        name,
        data,
        content_type or _content_type(name),
    )
    release.assets[name] = asset
    readback = host.read_asset(release, asset)
    if readback != data:
        raise ReleaseError(f"上传后回读校验失败：{name}")
    return asset


def ensure_required_artifacts(
    host: ReleaseHost,
    release: ReleaseInfo,
    tag: str,
) -> dict[str, tuple[ArtifactSpec, bytes]]:
    result: dict[str, tuple[ArtifactSpec, bytes]] = {}
    for spec in artifacts_for(tag):
        data = _read_required_artifact(host, release, spec)
        result[spec.name] = (spec, data)
    return result


def ensure_manifests_present(
    host: ReleaseHost,
    release: ReleaseInfo,
    *,
    platform: str,
) -> None:
    names = required_manifest_names() if platform == "all" else manifest_names(platform)
    for name in names:
        asset = release.assets.get(name)
        if asset is None:
            raise ReleaseError(f"Release {release.tag} 缺少更新清单：{name}")
        data = host.read_asset(release, asset)
        if name.endswith(".sig"):
            continue
        signature_name = f"{name}.sig"
        signature_asset = release.assets.get(signature_name)
        if signature_asset is None:
            raise ReleaseError(f"Release {release.tag} 缺少更新清单签名：{signature_name}")
        signature = host.read_asset(release, signature_asset).decode("ascii")
        verify_signature(data, signature)


def has_all_manifests(release: ReleaseInfo) -> bool:
    return all(name in release.assets for name in required_manifest_names())


def ensure_draft(
    host: ReleaseHost | None,
    *,
    tag: str | None,
    version: str | None,
    channel: str | None,
    now: datetime,
    notes: str | None,
    dry_run: bool,
    repo: str = REPOSITORY,
    changelog_path: Path | None = None,
) -> tuple[ReleasePlan, ReleaseInfo | None]:
    resolved_version = version
    if resolved_version is None and tag is not None:
        resolved_version = version_from_tag(tag)
    if resolved_version is None:
        raise ReleaseError("必须提供 --tag 或 --version。")
    resolved_tag = tag_for_version(resolved_version)
    if host is None and not dry_run:
        raise ReleaseError("缺少发布服务，不能创建草稿 Release。")
    existing = host.find_release(resolved_tag) if host is not None else None
    if existing is not None:
        plan = plan_from_release(existing)
        if channel is not None and channel != plan.channel:
            raise ReleaseError(f"Release {resolved_tag} 的渠道是 {plan.channel}，与 {channel} 不一致。")
        if plan.version != resolved_version:
            raise ReleaseError(
                f"Release {resolved_tag} 的版本是 {plan.version}，与 {resolved_version} 不一致。"
            )
        return plan, existing
    if resolved_version is not None and tag is not None and tag != resolved_tag:
        raise ReleaseError(f"标签 {tag} 与版本 {resolved_version} 不一致。")
    if notes is None:
        notes = read_changelog(resolved_version, changelog_path)
    plan = build_plan(
        tag=resolved_tag,
        version=resolved_version,
        channel=channel,
        now=now,
        notes=notes,
    )
    if dry_run or host is None:
        return plan, None
    release = host.create_release(plan, plan.body(), draft=True, repo=repo)
    return plan, release


def read_changelog(version: str, path: Path | None = None) -> str:
    if path is None:
        path = Path.cwd() / "docs" / "changelog.md"
    text = path.read_text(encoding="utf-8")
    heading = re.search(rf"^## v{re.escape(version)}\b.*$", text, re.MULTILINE)
    if heading is None:
        raise ReleaseError(f"docs/changelog.md 中没有 v{version} 的章节。")
    next_heading = re.search(r"^## v", text[heading.end() :], re.MULTILINE)
    end = heading.end() + (next_heading.start() if next_heading else len(text))
    notes = text[heading.end() : end].strip()
    if not notes:
        raise ReleaseError(f"docs/changelog.md 中 v{version} 的正文为空。")
    return notes


def stamp_version(
    version: str,
    build: int,
    *,
    pubspec_path: Path | None = None,
    dry_run: bool = False,
) -> str:
    if build <= 0:
        raise ReleaseError("构建号必须大于 0。")
    if pubspec_path is None:
        pubspec_path = Path.cwd() / "app" / "pubspec.yaml"
    text = pubspec_path.read_text(encoding="utf-8")
    pattern = re.compile(r"^version:\s*[^\n]*$", re.MULTILINE)
    if pattern.search(text) is None:
        raise ReleaseError(f"{pubspec_path} 中没有 version 字段。")
    replacement = f"version: {version}+{build}"
    updated = pattern.sub(replacement, text, count=1)
    if not dry_run and updated != text:
        pubspec_path.write_text(updated, encoding="utf-8")
    return replacement


class ReleaseHost(Protocol):
    name: str

    def find_release(self, tag: str) -> ReleaseInfo | None: ...

    def create_release(
        self,
        plan: ReleasePlan,
        body: str,
        *,
        draft: bool,
        repo: str = REPOSITORY,
    ) -> ReleaseInfo: ...

    def update_release(
        self,
        release: ReleaseInfo,
        *,
        draft: bool | None = None,
        prerelease: bool | None = None,
    ) -> ReleaseInfo: ...

    def upload_asset(
        self,
        release: ReleaseInfo,
        name: str,
        data: bytes,
        content_type: str,
    ) -> AssetInfo: ...

    def read_asset(self, release: ReleaseInfo, asset: AssetInfo) -> bytes: ...

    def delete_asset(self, release: ReleaseInfo, asset: AssetInfo) -> None: ...

    def latest_official(self) -> ReleaseInfo | None: ...


class _RequestsMixin:
    def __init__(self, token: str, session: requests.Session | None = None) -> None:
        self._token = token
        self._session = session or requests.Session()
        self._session.headers.update({"Authorization": f"Bearer {token}"})

    def _request(self, method: str, url: str, **kwargs: Any) -> requests.Response:
        response = self._session.request(method, url, timeout=60, **kwargs)
        if response.status_code >= 400:
            detail = response.text[:300].replace(self._token, "***")
            raise ReleaseError(
                f"{method} {url} 失败：HTTP {response.status_code} {detail}"
            )
        return response


class GitHubReleaseService(_RequestsMixin):
    name = "github"

    def __init__(
        self,
        token: str,
        repo: str = REPOSITORY,
        *,
        session: requests.Session | None = None,
        api: str = "https://api.github.com",
    ) -> None:
        super().__init__(token, session)
        self.repo = repo
        self.api = api.rstrip("/")
        self._session.headers.setdefault("Accept", "application/vnd.github+json")
        self._session.headers.setdefault("X-GitHub-Api-Version", "2022-11-28")

    def _url(self, path: str) -> str:
        return f"{self.api}/repos/{self.repo}/{path}"

    def _release_from_json(self, data: Mapping[str, Any]) -> ReleaseInfo:
        assets = {
            asset["name"]: AssetInfo(
                name=asset["name"],
                size=int(asset.get("size") or 0),
                digest=asset.get("digest"),
                download_url=asset.get("browser_download_url") or asset["url"],
                id=asset.get("id") or asset["name"],
                url=asset.get("url"),
            )
            for asset in data.get("assets") or []
        }
        created = data.get("created_at")
        return ReleaseInfo(
            id=data["id"],
            tag=data["tag_name"],
            name=data.get("name") or data["tag_name"],
            body=data.get("body") or "",
            draft=bool(data.get("draft")),
            prerelease=bool(data.get("prerelease")),
            created_at=parse_portable_datetime(created) if created else None,
            assets=assets,
            upload_url=data.get("upload_url") or "",
            html_url=data.get("html_url") or "",
        )

    def find_release(self, tag: str) -> ReleaseInfo | None:
        page = 1
        while True:
            response = self._request(
                "GET",
                self._url("releases") + f"?per_page=100&page={page}",
            )
            releases = response.json()
            if not releases:
                return None
            for release in releases:
                if release.get("tag_name") == tag:
                    return self._release_from_json(release)
            if len(releases) < 100:
                return None
            page += 1

    def create_release(
        self,
        plan: ReleasePlan,
        body: str,
        *,
        draft: bool,
        repo: str = REPOSITORY,
    ) -> ReleaseInfo:
        response = self._request(
            "POST",
            f"{self.api}/repos/{repo}/releases",
            json={
                "tag_name": plan.tag,
                "name": f"OASX {plan.version}",
                "body": body,
                "draft": draft,
                "prerelease": plan.prerelease,
            },
        )
        return self._release_from_json(response.json())

    def update_release(
        self,
        release: ReleaseInfo,
        *,
        draft: bool | None = None,
        prerelease: bool | None = None,
    ) -> ReleaseInfo:
        payload: dict[str, Any] = {}
        if draft is not None:
            payload["draft"] = draft
        if prerelease is not None:
            payload["prerelease"] = prerelease
        if not payload:
            return release
        response = self._request(
            "PATCH",
            self._url(f"releases/{release.id}"),
            json=payload,
        )
        return self._release_from_json(response.json())

    def upload_asset(
        self,
        release: ReleaseInfo,
        name: str,
        data: bytes,
        content_type: str,
    ) -> AssetInfo:
        upload_url = release.upload_url.split("{", 1)[0]
        response = self._request(
            "POST",
            upload_url,
            params={"name": name},
            data=data,
            headers={"Content-Type": content_type},
        )
        payload = response.json()
        return AssetInfo(
            name=payload["name"],
            size=int(payload.get("size") or len(data)),
            digest=payload.get("digest"),
            download_url=payload.get("browser_download_url") or payload["url"],
            id=payload["id"],
            url=payload.get("url"),
        )

    def read_asset(self, release: ReleaseInfo, asset: AssetInfo) -> bytes:
        url = asset.url or asset.download_url
        response = self._request(
            "GET",
            url,
            headers={"Accept": "application/octet-stream"},
        )
        return response.content

    def delete_asset(self, release: ReleaseInfo, asset: AssetInfo) -> None:
        self._request("DELETE", self._url(f"releases/assets/{asset.id}"))

    def latest_official(self) -> ReleaseInfo | None:
        response = self._request(
            "GET",
            self._url("releases") + "?per_page=100",
        )
        releases = [
            self._release_from_json(item)
            for item in response.json()
            if not item.get("draft") and not item.get("prerelease")
        ]
        if not releases:
            return None
        releases.sort(
            key=lambda release: release.created_at or datetime.min.replace(tzinfo=UTC8),
            reverse=True,
        )
        return releases[0]


class GiteeLikeReleaseService(_RequestsMixin):
    name = "mirror"

    def __init__(
        self,
        token: str,
        repo: str,
        *,
        api: str,
        session: requests.Session | None = None,
    ) -> None:
        super().__init__(token, session)
        self.repo = repo
        self.api = api.rstrip("/")

    def _url(self, path: str) -> str:
        return f"{self.api}/repos/{self.repo}/{path}"

    def _release_from_json(self, data: Mapping[str, Any]) -> ReleaseInfo:
        assets = {
            asset["name"]: AssetInfo(
                name=asset["name"],
                size=int(asset.get("size") or 0),
                digest=asset.get("digest"),
                download_url=asset.get("browser_download_url")
                or asset.get("url")
                or "",
                id=asset.get("id") or asset["name"],
                url=asset.get("url"),
            )
            for asset in data.get("assets") or []
        }
        created = data.get("created_at")
        return ReleaseInfo(
            id=data["id"],
            tag=data["tag_name"],
            name=data.get("name") or data["tag_name"],
            body=data.get("body") or "",
            draft=bool(data.get("prerelease")),
            prerelease=bool(data.get("prerelease")),
            created_at=parse_portable_datetime(created) if created else None,
            assets=assets,
            html_url=data.get("html_url") or "",
        )

    def find_release(self, tag: str) -> ReleaseInfo | None:
        try:
            response = self._request(
                "GET",
                self._url(f"releases/tags/{quote(tag, safe='')}"),
            )
        except ReleaseError as error:
            if "HTTP 404" in str(error):
                return None
            raise
        return self._release_from_json(response.json())

    def create_release(
        self,
        plan: ReleasePlan,
        body: str,
        *,
        draft: bool,
        repo: str = REPOSITORY,
    ) -> ReleaseInfo:
        response = self._request(
            "POST",
            self._url("releases"),
            json={
                "tag_name": plan.tag,
                "name": f"OASX {plan.version}",
                "body": body,
                "prerelease": bool(draft) or plan.prerelease,
            },
        )
        return self._release_from_json(response.json())

    def update_release(
        self,
        release: ReleaseInfo,
        *,
        draft: bool | None = None,
        prerelease: bool | None = None,
    ) -> ReleaseInfo:
        payload: dict[str, Any] = {}
        if draft is not None and draft:
            payload["prerelease"] = True
        if prerelease is not None:
            payload["prerelease"] = prerelease
        if not payload:
            return release
        response = self._request(
            "PATCH",
            self._url(f"releases/{release.id}"),
            json=payload,
        )
        return self._release_from_json(response.json())

    def upload_asset(
        self,
        release: ReleaseInfo,
        name: str,
        data: bytes,
        content_type: str,
    ) -> AssetInfo:
        response = self._request(
            "POST",
            self._url(f"releases/{release.id}/attach_files"),
            files={"file": (name, data, content_type)},
        )
        payload = response.json()
        return AssetInfo(
            name=payload.get("name", name),
            size=int(payload.get("size") or len(data)),
            digest=payload.get("digest"),
            download_url=payload.get("browser_download_url") or payload.get("url") or "",
            id=payload.get("id") or name,
            url=payload.get("url"),
        )

    def read_asset(self, release: ReleaseInfo, asset: AssetInfo) -> bytes:
        response = self._request("GET", asset.download_url)
        return response.content

    def delete_asset(self, release: ReleaseInfo, asset: AssetInfo) -> None:
        self._request(
            "DELETE",
            self._url(f"releases/{release.id}/attach_files/{asset.id}"),
        )

    def latest_official(self) -> ReleaseInfo | None:
        response = self._request("GET", self._url("releases") + "?per_page=100")
        releases = [
            self._release_from_json(item)
            for item in response.json()
            if not item.get("prerelease") and not item.get("draft")
        ]
        if not releases:
            return None
        releases.sort(
            key=lambda release: release.created_at or datetime.min.replace(tzinfo=UTC8),
            reverse=True,
        )
        return releases[0]


def latest_feed_hosts(repo: str, github: ReleaseHost) -> list[ReleaseHost]:
    return [github]


def feed_candidate_for_host(
    host: ReleaseHost,
    *,
    platform: str,
    channel: str,
) -> FeedCandidate | None:
    release = host.latest_official()
    if release is None:
        return None
    names = manifest_names(platform)
    manifest_asset = release.assets.get(names[0])
    signature_asset = release.assets.get(names[1])
    if manifest_asset is None or signature_asset is None:
        return None
    manifest = host.read_asset(release, manifest_asset)
    signature = host.read_asset(release, signature_asset).decode("ascii")
    verify_signature(manifest, signature)
    if platform == "windows":
        candidate = parse_appcast(manifest, channel=channel)
    else:
        candidate = parse_release_json(manifest, channel=channel)
    if candidate is None:
        return None
    return replace(candidate, source=host.name)


def simulate_client_selection(
    hosts: Iterable[ReleaseHost],
    *,
    channel: str,
) -> FeedCandidate | None:
    candidates: list[FeedCandidate] = []
    for host in hosts:
        for platform in ("windows", "android"):
            candidate = feed_candidate_for_host(host, platform=platform, channel=channel)
            if candidate is not None:
                candidates.append(candidate)
    return select_candidate(candidates)


def _host_label(host: ReleaseHost) -> str:
    return host.name


def finalize_release(
    host: ReleaseHost,
    *,
    tag: str | None,
    version: str | None,
    platform: str,
    dry_run: bool,
    repo: str = REPOSITORY,
) -> ReleaseInfo:
    if tag is None and version is not None:
        tag = tag_for_version(version)
    if tag is None:
        raise ReleaseError("finalize 需要 --tag 或 --version。")
    release = host.find_release(tag)
    if release is None:
        raise ReleaseError(f"找不到 Release {tag}，标签推送后应先创建草稿。")
    plan = plan_from_release(release)
    if release.draft is False and has_all_manifests(release):
        ensure_required_artifacts(host, release, tag)
        ensure_manifests_present(host, release, platform="all")
        return release
    if release.draft is False and not has_all_manifests(release):
        raise ReleaseError(f"Release {tag} 已正式发布但缺少更新清单。")
    artifacts = ensure_required_artifacts(host, release, tag)
    manifests = build_manifests(plan, artifacts, platform=platform, repo=repo)
    if not dry_run:
        for manifest in manifests:
            upload_and_verify(
                host,
                release,
                manifest.name,
                manifest.data,
                content_type=manifest.content_type,
            )
        if has_all_manifests(release):
            release = host.update_release(release, draft=False)
        else:
            raise ReleaseError(
                "Windows / Android 更新清单尚未齐备，Release 保持草稿；不能切换活动清单。"
            )
    return release


def upload_artifacts(
    host: ReleaseHost,
    *,
    tag: str | None,
    version: str | None,
    platform: str,
    paths: Sequence[Path],
    dry_run: bool,
) -> list[AssetInfo]:
    if tag is None and version is not None:
        tag = tag_for_version(version)
    if tag is None:
        raise ReleaseError("upload 需要 --tag 或 --version。")
    release = host.find_release(tag)
    if release is None:
        raise ReleaseError(f"找不到 Release {tag}，标签推送后应先创建草稿。")
    plan_from_release(release)
    expected = {
        spec.name: spec
        for spec in artifact_specs_for_platform(tag, platform)
    }
    uploaded: list[AssetInfo] = []
    for path in paths:
        spec = expected.get(path.name)
        if spec is None:
            raise ReleaseError(
                f"{platform} 发布不接受产物 {path.name}；期望：{', '.join(sorted(expected))}"
            )
        data = path.read_bytes()
        if dry_run:
            print(f"dry-run: 将上传并回读 {path.name} ({len(data)} bytes)")
            continue
        asset = upload_and_verify(
            host,
            release,
            path.name,
            data,
            content_type=spec.content_type,
        )
        uploaded.append(asset)
        print(f"verified {path.name} {_sha256(data)}")
    return uploaded


def mirror_release(
    github: ReleaseHost,
    mirrors: Sequence[ReleaseHost],
    *,
    tag: str | None,
    version: str | None,
    dry_run: bool,
    repo: str = REPOSITORY,
) -> list[str]:
    if tag is None and version is not None:
        tag = tag_for_version(version)
    if tag is None:
        raise ReleaseError("mirror 需要 --tag 或 --version。")
    release = github.find_release(tag)
    if release is None:
        raise ReleaseError(f"找不到官方 Release {tag}。")
    plan = plan_from_release(release)
    if release.draft:
        raise ReleaseError("官方 Release 仍是草稿，不能同步镜像。")
    if plan.prerelease or plan.channel != "stable":
        print("预发布/内测版本不触发公开镜像。")
        return []
    if not mirrors:
        print("没有配置镜像，跳过。")
        return []
    artifacts = ensure_required_artifacts(github, release, tag)
    ensure_manifests_present(github, release, platform="all")
    synced: list[str] = []
    for mirror in mirrors:
        mirror_release = mirror.find_release(tag)
        if mirror_release is not None and not mirror_release.prerelease and not mirror_release.draft:
            for spec in artifacts_for(tag):
                asset = mirror_release.assets.get(spec.name)
                if asset is None:
                    raise ReleaseError(f"镜像 {_host_label(mirror)} 已有正式 Release 但缺少 {spec.name}")
                if mirror.read_asset(mirror_release, asset) != artifacts[spec.name][1]:
                    raise ReleaseError(f"镜像 {_host_label(mirror)} 的 {spec.name} 与官方不一致")
            ensure_manifests_present(mirror, mirror_release, platform="all")
            for name in required_manifest_names():
                official_asset = release.assets.get(name)
                mirror_asset = mirror_release.assets.get(name)
                if official_asset is None or mirror_asset is None:
                    raise ReleaseError(f"镜像 {_host_label(mirror)} 缺少清单 {name}")
                if mirror.read_asset(mirror_release, mirror_asset) != github.read_asset(
                    release, official_asset
                ):
                    raise ReleaseError(f"镜像 {_host_label(mirror)} 的清单 {name} 与官方不一致")
            synced.append(_host_label(mirror))
            continue
        if dry_run:
            print(f"dry-run: 将同步镜像 {_host_label(mirror)}")
            synced.append(_host_label(mirror))
            continue
        if mirror_release is None:
            mirror_release = mirror.create_release(plan, release.body, draft=True, repo=repo)
        elif not mirror_release.prerelease:
            mirror_release = mirror.update_release(mirror_release, draft=True)
        for spec in artifacts_for(tag):
            upload_and_verify(
                mirror,
                mirror_release,
                spec.name,
                artifacts[spec.name][1],
                content_type=spec.content_type,
            )
        for name in required_manifest_names():
            asset = release.assets.get(name)
            if asset is None:
                raise ReleaseError(f"官方 Release 缺少镜像清单：{name}")
            upload_and_verify(
                mirror,
                mirror_release,
                name,
                github.read_asset(release, asset),
                content_type=_content_type(name),
            )
        mirror_release = mirror.update_release(
            mirror_release, draft=False, prerelease=False
        )
        synced.append(_host_label(mirror))
    return synced


def rollback_release(
    hosts: Sequence[ReleaseHost],
    *,
    tag: str,
    to_tag: str,
    dry_run: bool,
) -> FeedCandidate:
    github = hosts[0]
    revoked = github.find_release(tag)
    target = github.find_release(to_tag)
    if revoked is None:
        raise ReleaseError(f"找不到要撤回的 Release {tag}。")
    if target is None:
        raise ReleaseError(f"找不到回滚目标 Release {to_tag}。")
    if revoked.draft or target.draft:
        raise ReleaseError("撤回目标和回滚目标都必须是正式 Release。")
    if revoked.prerelease or target.prerelease:
        raise ReleaseError("公开回滚只处理稳定版本。")
    revoked_plan = plan_from_release(revoked)
    target_plan = plan_from_release(target)
    if compare_versions(target_plan.version, revoked_plan.version) >= 0:
        raise ReleaseError("回滚目标版本必须低于撤回版本。")
    if dry_run:
        return FeedCandidate(
            version=target_plan.version,
            build=target_plan.build,
            source="dry-run",
        )
    github.update_release(revoked, prerelease=True)
    for mirror in hosts[1:]:
        mirror_release = mirror.find_release(tag)
        if mirror_release is not None and not mirror_release.prerelease:
            mirror.update_release(mirror_release, prerelease=True)
    candidate = simulate_client_selection(hosts, channel="stable")
    if candidate is None:
        raise ReleaseError("回滚后没有任何可用更新源。")
    if candidate.version == revoked_plan.version or candidate.build == revoked_plan.build:
        raise ReleaseError("回滚后撤回版本仍在候选更新源中。")
    if compare_versions(candidate.version, target_plan.version) > 0:
        raise ReleaseError(
            f"回滚后候选版本 {candidate.version} 仍高于目标 {target_plan.version}。"
        )
    return candidate


def parse_config_mirrors(
    env: Mapping[str, str],
    session: requests.Session | None = None,
) -> list[GiteeLikeReleaseService]:
    services: list[GiteeLikeReleaseService] = []
    for key in ("GITEE", "GITCODE"):
        token = env.get(f"OASX_MIRROR_{key}_TOKEN", "").strip()
        repo = env.get(f"OASX_MIRROR_{key}_REPO", "").strip()
        if not token or not repo:
            continue
        api = env.get(f"OASX_MIRROR_{key}_API", "").strip()
        if not api:
            api = (
                "https://gitee.com/api/v5"
                if key == "GITEE"
                else "https://api.gitcode.com/api/v5"
            )
        service = GiteeLikeReleaseService(token, repo, api=api, session=session)
        service.name = key.lower()
        services.append(service)
    return services


def _resolve_github(env: Mapping[str, str]) -> GitHubReleaseService | None:
    token = env.get("OASX_GITHUB_TOKEN", "").strip() or env.get(
        "GITHUB_TOKEN", ""
    ).strip()
    if not token:
        return None
    repo = env.get("OASX_GITHUB_REPO", REPOSITORY).strip() or REPOSITORY
    api = env.get("OASX_GITHUB_API", "https://api.github.com").strip()
    return GitHubReleaseService(token, repo, api=api)


def _host_required(env: Mapping[str, str]) -> GitHubReleaseService:
    host = _resolve_github(env)
    if host is None:
        raise ReleaseError("缺少 GitHub 令牌：OASX_GITHUB_TOKEN 或 GITHUB_TOKEN。")
    return host


def _now() -> datetime:
    return datetime.now(UTC8)


def main(argv: Sequence[str] | None = None, env: Mapping[str, str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="OASX 唯一发布入口")
    subparsers = parser.add_subparsers(dest="command", required=True)

    ensure_parser = subparsers.add_parser("ensure-draft", help="创建或读取草稿 Release")
    ensure_parser.add_argument("--tag")
    ensure_parser.add_argument("--version")
    ensure_parser.add_argument("--channel", choices=("stable", "beta"))
    ensure_parser.add_argument("--dry-run", action="store_true")
    ensure_parser.add_argument("--github-output", action="store_true")

    stamp_parser = subparsers.add_parser("stamp", help="把版本和构建号写入 app/pubspec.yaml")
    stamp_parser.add_argument("--version", required=True)
    stamp_parser.add_argument("--build", type=int, required=True)
    stamp_parser.add_argument("--dry-run", action="store_true")

    upload_parser = subparsers.add_parser("upload", help="上传并回读平台产物")
    upload_parser.add_argument("--tag")
    upload_parser.add_argument("--version")
    upload_parser.add_argument("--platform", choices=("windows", "android"), required=True)
    upload_parser.add_argument("--asset", action="append", type=Path, required=True)
    upload_parser.add_argument("--dry-run", action="store_true")

    finalize_parser = subparsers.add_parser("finalize", help="生成清单并转正式 Release")
    finalize_parser.add_argument("--tag")
    finalize_parser.add_argument("--version")
    finalize_parser.add_argument("--platform", choices=("windows", "android", "all"), default="all")
    finalize_parser.add_argument("--dry-run", action="store_true")

    mirror_parser = subparsers.add_parser("mirror", help="正式发布后同步可选镜像")
    mirror_parser.add_argument("--tag")
    mirror_parser.add_argument("--version")
    mirror_parser.add_argument("--dry-run", action="store_true")

    rollback_parser = subparsers.add_parser("rollback", help="撤回版本并回滚活动更新源")
    rollback_parser.add_argument("--tag", required=True)
    rollback_parser.add_argument("--to-tag", required=True)
    rollback_parser.add_argument("--dry-run", action="store_true")

    args = parser.parse_args(argv)
    env = env if env is not None else os.environ
    try:
        if args.command == "ensure-draft":
            host = _resolve_github(env)
            if host is None and not args.dry_run:
                raise ReleaseError("缺少 GitHub 令牌，不能创建草稿 Release。")
            plan, _ = ensure_draft(
                host,
                tag=args.tag,
                version=args.version,
                channel=args.channel,
                now=_now(),
                notes=None,
                dry_run=args.dry_run,
                repo=host.repo if host is not None else REPOSITORY,
                changelog_path=Path.cwd() / "docs" / "changelog.md",
            )
            if args.github_output:
                print(f"tag={plan.tag}")
                print(f"version={plan.version}")
                print(f"build={plan.build}")
                print(f"channel={plan.channel}")
                print(f"prerelease={'true' if plan.prerelease else 'false'}")
            else:
                print(f"{plan.tag} {plan.version}+{plan.build} {plan.channel}")
                if args.dry_run:
                    print("dry-run: 未创建或修改 Release")
            return 0
        if args.command == "stamp":
            replacement = stamp_version(
                args.version,
                args.build,
                pubspec_path=Path.cwd() / "app" / "pubspec.yaml",
                dry_run=args.dry_run,
            )
            print(("dry-run: " if args.dry_run else "") + replacement)
            return 0
        if args.command == "upload":
            host = _host_required(env)
            upload_artifacts(
                host,
                tag=args.tag,
                version=args.version,
                platform=args.platform,
                paths=args.asset,
                dry_run=args.dry_run,
            )
            return 0
        if args.command == "finalize":
            host = _host_required(env)
            release = finalize_release(
                host,
                tag=args.tag,
                version=args.version,
                platform=args.platform,
                dry_run=args.dry_run,
                repo=host.repo,
            )
            print(
                f"{'草稿' if release.draft else '正式'} Release {release.tag} "
                f"({release.id})"
            )
            if args.dry_run:
                print("dry-run: 未上传清单、未转正式")
            return 0
        if args.command == "mirror":
            github = _host_required(env)
            mirrors = parse_config_mirrors(env)
            synced = mirror_release(
                github,
                mirrors,
                tag=args.tag,
                version=args.version,
                dry_run=args.dry_run,
            )
            if synced:
                print("镜像已同步：" + ", ".join(synced))
            return 0
        if args.command == "rollback":
            github = _host_required(env)
            mirrors = parse_config_mirrors(env)
            candidate = rollback_release(
                [github, *mirrors],
                tag=args.tag,
                to_tag=args.to_tag,
                dry_run=args.dry_run,
            )
            print(
                f"{'dry-run: ' if args.dry_run else ''}回滚后候选 "
                f"{candidate.version}+{candidate.build} ({candidate.source})"
            )
            return 0
    except ReleaseError as error:
        print(f"发布失败：{error}", file=sys.stderr)
        return 1
    except requests.RequestException as error:
        print(f"发布失败：网络请求异常：{error}", file=sys.stderr)
        return 1
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
