#!/usr/bin/env python3
"""OASX 的唯一发布入口。

发布顺序固定为：标签推送创建草稿 -> 产物上传并逐条回读 -> 生成并签名更新清单
-> 草稿转正式 -> 可选镜像。任何一步失败都在切换活动清单前停止。
"""

from __future__ import annotations

from release_core.cli import _now, main
from release_core.hosts import (
    GitHubReleaseService,
    GiteeLikeReleaseService,
    ReleaseHost,
    _host_label,
    _host_required,
    _resolve_github,
    _RequestsMixin,
    feed_candidate_for_host,
    latest_feed_hosts,
    parse_config_mirrors,
    simulate_client_selection,
)
from release_core.manifests import (
    _appcast_item_candidate,
    _content_type,
    _first_text,
    _local_name,
    _sha256,
    build_appcast,
    build_manifests,
    build_release_json,
    parse_appcast,
    parse_release_json,
    select_candidate,
)
from release_core.models import (
    APP_ID,
    RELEASE_PAGE,
    REPOSITORY,
    SPARKLE_NS,
    UPDATE_PUBLIC_KEY_B64,
    UTC8,
    ArtifactSpec,
    AssetInfo,
    FeedCandidate,
    ManifestFile,
    ReleaseError,
    ReleaseInfo,
    ReleasePlan,
    SignatureError,
    _METADATA_RE,
    _SEMVER_RE,
    _VERSION_RE,
    logger,
)
from release_core.planning import (
    artifact_specs_for_platform,
    artifacts_for,
    build_number,
    build_plan,
    channel_for,
    compare_versions,
    manifest_names,
    parse_portable_datetime,
    plan_from_release,
    read_changelog,
    release_notes,
    required_manifest_names,
    stamp_version,
    tag_for_version,
    version_from_tag,
)
from release_core.signing import (
    _b64_signature,
    _load_public_key,
    _signing_key,
    verify_signature,
)
from release_core.workflow import (
    _read_required_artifact,
    ensure_draft,
    ensure_manifests_present,
    ensure_required_artifacts,
    finalize_release,
    has_all_manifests,
    mirror_release,
    rollback_release,
    upload_and_verify,
    upload_artifacts,
)

if __name__ == "__main__":
    raise SystemExit(main())
