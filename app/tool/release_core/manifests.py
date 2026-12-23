from __future__ import annotations

import hashlib
import json
import xml.etree.ElementTree as ET
from dataclasses import replace
from typing import Iterable, Mapping, Sequence

from release_core.models import (
    APP_ID,
    REPOSITORY,
    SPARKLE_NS,
    ArtifactSpec,
    FeedCandidate,
    ManifestFile,
    ReleaseError,
    ReleasePlan,
)
from release_core.planning import artifacts_for, compare_versions
from release_core.signing import _b64_signature

ET.register_namespace("sparkle", SPARKLE_NS)

def _sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()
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
