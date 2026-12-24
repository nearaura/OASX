from __future__ import annotations

import json
import re
from datetime import datetime
from pathlib import Path

from release_core.models import (
    ArtifactSpec,
    ReleaseError,
    ReleaseInfo,
    ReleasePlan,
    UTC8,
    _METADATA_RE,
    _SEMVER_RE,
    _VERSION_RE,
)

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
