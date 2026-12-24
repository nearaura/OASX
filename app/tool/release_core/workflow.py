from __future__ import annotations

from datetime import datetime
from pathlib import Path
from typing import Mapping, Sequence

from release_core.hosts import ReleaseHost, _host_label, simulate_client_selection
from release_core.manifests import (
    _content_type,
    _sha256,
    build_manifests,
)
from release_core.models import (
    REPOSITORY,
    AssetInfo,
    FeedCandidate,
    ManifestFile,
    ReleaseError,
    ReleaseInfo,
    ReleasePlan,
)
from release_core.planning import (
    artifact_specs_for_platform,
    artifacts_for,
    build_plan,
    compare_versions,
    manifest_names,
    plan_from_release,
    read_changelog,
    required_manifest_names,
    tag_for_version,
    version_from_tag,
)
from release_core.signing import verify_signature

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
