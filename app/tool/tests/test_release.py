"""发布脚本守卫：草稿、回读、清单、回滚与镜像时机。

测试只用内存假服务和固定 fixture，不访问真实 GitHub / Gitee / GitCode。
"""

from __future__ import annotations

import base64
import os
import sys
import tempfile
import unittest
from dataclasses import replace
from datetime import datetime, timedelta, timezone
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from cryptography.hazmat.primitives import serialization  # noqa: E402
from cryptography.hazmat.primitives.asymmetric.ed25519 import (  # noqa: E402
    Ed25519PrivateKey,
)

import release  # noqa: E402
from release_core import signing as release_signing  # noqa: E402

UTC8 = timezone(timedelta(hours=8))


class FakeHost:
    def __init__(self, name: str = "github") -> None:
        self.name = name
        self.releases: dict[str, release.ReleaseInfo] = {}
        self.contents: dict[tuple[str, str], bytes] = {}
        self.calls: list[tuple[str, str]] = []
        self.corrupt_reads: set[str] = set()
        self.fail_upload: str | None = None
        self._next_id = 1

    def find_release(self, tag: str) -> release.ReleaseInfo | None:
        return self.releases.get(tag)

    def create_release(
        self,
        plan: release.ReleasePlan,
        body: str,
        *,
        draft: bool,
        repo: str = release.REPOSITORY,
    ) -> release.ReleaseInfo:
        if plan.tag in self.releases:
            raise release.ReleaseError(f"release already exists: {plan.tag}")
        info = release.ReleaseInfo(
            id=self._next_id,
            tag=plan.tag,
            name=f"OASX {plan.version}",
            body=body,
            draft=draft,
            prerelease=plan.prerelease,
            created_at=plan.published_at,
            assets={},
        )
        self._next_id += 1
        self.releases[plan.tag] = info
        self.calls.append(("create", plan.tag))
        return info

    def update_release(
        self,
        release_info: release.ReleaseInfo,
        *,
        draft: bool | None = None,
        prerelease: bool | None = None,
    ) -> release.ReleaseInfo:
        if draft is not None:
            release_info.draft = draft
        if prerelease is not None:
            release_info.prerelease = prerelease
        self.calls.append(("update", release_info.tag))
        return release_info

    def upload_asset(
        self,
        release_info: release.ReleaseInfo,
        name: str,
        data: bytes,
        content_type: str,
    ) -> release.AssetInfo:
        if self.fail_upload == name:
            raise release.ReleaseError(f"upload failed: {name}")
        if name in release_info.assets:
            raise release.ReleaseError(f"asset already exists: {name}")
        self.contents[(release_info.tag, name)] = data
        asset = release.AssetInfo(
            name=name,
            size=len(data),
            digest="sha256:" + release._sha256(data),
            download_url=f"memory://{release_info.tag}/{name}",
            id=name,
        )
        release_info.assets[name] = asset
        self.calls.append(("upload", name))
        return asset

    def read_asset(self, release_info: release.ReleaseInfo, asset: release.AssetInfo) -> bytes:
        if asset.name in self.corrupt_reads:
            return b"corrupted readback"
        return self.contents[(release_info.tag, asset.name)]

    def delete_asset(self, release_info: release.ReleaseInfo, asset: release.AssetInfo) -> None:
        self.contents.pop((release_info.tag, asset.name), None)
        release_info.assets.pop(asset.name, None)
        self.calls.append(("delete", asset.name))

    def latest_official(self) -> release.ReleaseInfo | None:
        releases = [
            info
            for info in self.releases.values()
            if not info.draft and not info.prerelease
        ]
        if not releases:
            return None
        releases.sort(key=lambda info: info.created_at or datetime.min.replace(tzinfo=UTC8))
        return releases[-1]


class ReleaseScriptTest(unittest.TestCase):
    seed = bytes(range(32))

    def setUp(self) -> None:
        key = Ed25519PrivateKey.from_private_bytes(self.seed)
        public = key.public_key().public_bytes(
            serialization.Encoding.Raw, serialization.PublicFormat.Raw
        )
        self.signing_key = base64.b64encode(self.seed).decode()
        public_b64 = base64.b64encode(public).decode()
        self.env_patch = mock.patch.dict(
            os.environ, {"OASX_UPDATE_SIGNING_KEY": self.signing_key}
        )
        self.env_patch.start()
        self.addCleanup(self.env_patch.stop)
        self.pub_patch = mock.patch.object(
            release_signing, "UPDATE_PUBLIC_KEY_B64", public_b64
        )
        self.pub_patch.start()
        self.addCleanup(self.pub_patch.stop)

    def plan(self, version: str = "1.2.0", channel: str | None = None, minute: int = 0):
        return release.build_plan(
            tag=f"v{version}",
            version=None,
            channel=channel,
            now=datetime(2026, 12, 23, 6, 30 + minute, tzinfo=timezone.utc),
            notes=f"版本 {version} 的说明",
        )

    def artifacts(self, tag: str) -> dict[str, tuple[release.ArtifactSpec, bytes]]:
        result = {}
        for spec in release.artifacts_for(tag):
            result[spec.name] = (
                spec,
                f"{spec.platform}/{spec.architecture}/{tag}".encode(),
            )
        return result

    def draft_with_artifacts(self, host: FakeHost, plan: release.ReleasePlan):
        if host.find_release(plan.tag) is None:
            host.create_release(plan, plan.body(), draft=True)
        mapping = self.artifacts(plan.tag)
        with tempfile.TemporaryDirectory() as directory:
            for spec in release.artifacts_for(plan.tag):
                path = Path(directory) / spec.name
                path.write_bytes(mapping[spec.name][1])
            release.upload_artifacts(
                host,
                tag=plan.tag,
                version=None,
                platform="windows",
                paths=[Path(directory) / release.artifacts_for(plan.tag)[0].name],
                dry_run=False,
            )
            release.upload_artifacts(
                host,
                tag=plan.tag,
                version=None,
                platform="android",
                paths=[
                    Path(directory) / spec.name
                    for spec in release.artifacts_for(plan.tag)
                    if spec.platform == "android"
                ],
                dry_run=False,
            )
        return mapping

    def publish(self, host: FakeHost, plan: release.ReleasePlan):
        self.draft_with_artifacts(host, plan)
        return release.finalize_release(
            host,
            tag=plan.tag,
            version=None,
            platform="all",
            dry_run=False,
        )

    def test_ensure_draft_creates_only_draft_and_reuses_metadata(self):
        host = FakeHost()
        plan, info = release.ensure_draft(
            host,
            tag="v1.2.0",
            version=None,
            channel=None,
            now=self.plan().published_at.astimezone(timezone.utc),
            notes="草稿说明",
            dry_run=False,
            changelog_path=None,
        )
        self.assertTrue(info.draft)
        self.assertFalse(info.prerelease)
        self.assertEqual(plan.version, "1.2.0")
        self.assertEqual(plan.build, 12231430)

        again_plan, again_info = release.ensure_draft(
            host,
            tag="v1.2.0",
            version=None,
            channel=None,
            now=datetime(2026, 12, 24, tzinfo=timezone.utc),
            notes="另一份说明",
            dry_run=False,
            changelog_path=None,
        )
        self.assertEqual(again_plan.build, plan.build)
        self.assertEqual(again_info.id, info.id)
        self.assertEqual([call for call in host.calls if call[0] == "create"], [("create", "v1.2.0")])

    def test_dry_run_does_not_create_release(self):
        host = FakeHost()
        plan, info = release.ensure_draft(
            host,
            tag="v1.2.0",
            version=None,
            channel=None,
            now=datetime(2026, 12, 23, 6, 30, tzinfo=timezone.utc),
            notes="草稿说明",
            dry_run=True,
        )
        self.assertIsNone(info)
        self.assertEqual(plan.version, "1.2.0")
        self.assertEqual(host.releases, {})

    def test_version_platform_and_channel_selection(self):
        with self.assertRaises(release.ReleaseError):
            release.version_from_tag("1.2")
        with self.assertRaises(release.ReleaseError):
            release.build_plan(
                tag="v1.2.0-beta.1",
                version=None,
                channel="stable",
                now=datetime(2026, 12, 23, tzinfo=timezone.utc),
                notes="",
            )
        beta = release.build_plan(
            tag="v1.2.0-beta.1",
            version=None,
            channel=None,
            now=datetime(2026, 12, 23, tzinfo=timezone.utc),
            notes="",
        )
        self.assertTrue(beta.prerelease)
        self.assertEqual(beta.channel, "beta")
        self.assertEqual(
            [spec.name for spec in release.artifact_specs_for_platform("v1.2.0", "windows")],
            ["oasx_v1.2.0_windows.zip"],
        )
        self.assertEqual(
            len(release.artifact_specs_for_platform("v1.2.0", "android")),
            4,
        )
        candidates = [
            release.FeedCandidate("1.2.0", 2, "a"),
            release.FeedCandidate("1.2.0-beta.1", 9, "b"),
            release.FeedCandidate("1.1.0", 99, "c"),
        ]
        self.assertEqual(release.select_candidate(candidates).version, "1.2.0")

    def test_manifests_are_reproducible_and_signed(self):
        plan = self.plan()
        mapping = self.artifacts(plan.tag)
        windows_only = {
            spec.name: mapping[spec.name]
            for spec in release.artifacts_for(plan.tag)
            if spec.platform == "windows"
        }
        android_only = {
            spec.name: mapping[spec.name]
            for spec in release.artifacts_for(plan.tag)
            if spec.platform == "android"
        }
        appcast = release.build_manifests(plan, windows_only, platform="windows")
        android = release.build_manifests(plan, android_only, platform="android")
        self.assertEqual([item.name for item in appcast], ["appcast.xml", "appcast.xml.sig"])
        self.assertEqual([item.name for item in android], ["release.json", "release.json.sig"])
        self.assertEqual(
            appcast,
            release.build_manifests(plan, windows_only, platform="windows"),
        )
        self.assertEqual(
            android,
            release.build_manifests(plan, android_only, platform="android"),
        )
        release.verify_signature(
            appcast[0].data, appcast[1].data.decode("ascii").strip()
        )
        release.verify_signature(
            android[0].data, android[1].data.decode("ascii").strip()
        )
        self.assertEqual(
            release.parse_appcast(appcast[0].data, channel="stable").version,
            "1.2.0",
        )
        self.assertEqual(
            release.parse_release_json(android[0].data, channel="stable").build,
            plan.build,
        )

    def test_upload_readback_failure_is_fatal(self):
        host = FakeHost()
        plan = self.plan()
        host.create_release(plan, plan.body(), draft=True)
        host.corrupt_reads.add("oasx_v1.2.0_windows.zip")
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "oasx_v1.2.0_windows.zip"
            path.write_bytes(b"zip")
            with self.assertRaisesRegex(release.ReleaseError, "回读"):
                release.upload_artifacts(
                    host,
                    tag=plan.tag,
                    version=None,
                    platform="windows",
                    paths=[path],
                    dry_run=False,
                )

    def test_draft_assets_can_be_replaced_but_official_versions_cannot(self):
        host = FakeHost()
        plan = self.plan()
        host.create_release(plan, plan.body(), draft=True)
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "oasx_v1.2.0_windows.zip"
            path.write_bytes(b"first build")
            release.upload_artifacts(
                host,
                tag=plan.tag,
                version=None,
                platform="windows",
                paths=[path],
                dry_run=False,
            )
            path.write_bytes(b"rebuilt")
            release.upload_artifacts(
                host,
                tag=plan.tag,
                version=None,
                platform="windows",
                paths=[path],
                dry_run=False,
            )
            self.assertEqual(
                host.read_asset(
                    host.releases[plan.tag],
                    host.releases[plan.tag].assets["oasx_v1.2.0_windows.zip"],
                ),
                b"rebuilt",
            )
        self.draft_with_artifacts(host, plan)
        release.finalize_release(
            host,
            tag=plan.tag,
            version=None,
            platform="all",
            dry_run=False,
        )
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "oasx_v1.2.0_windows.zip"
            path.write_bytes(b"post-publish replacement")
            with self.assertRaisesRegex(release.ReleaseError, "不能覆盖"):
                release.upload_artifacts(
                    host,
                    tag=plan.tag,
                    version=None,
                    platform="windows",
                    paths=[path],
                    dry_run=False,
                )

    def test_finalize_requires_both_platforms_and_promotes_last(self):
        host = FakeHost()
        plan = self.plan()
        host.create_release(plan, plan.body(), draft=True)
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "oasx_v1.2.0_windows.zip"
            path.write_bytes(self.artifacts(plan.tag)[path.name][1])
            release.upload_artifacts(
                host,
                tag=plan.tag,
                version=None,
                platform="windows",
                paths=[path],
                dry_run=False,
            )
        with self.assertRaisesRegex(release.ReleaseError, "缺少必需产物"):
            release.finalize_release(
                host,
                tag=plan.tag,
                version=None,
                platform="all",
                dry_run=False,
            )
        self.assertTrue(host.releases[plan.tag].draft)

        self.draft_with_artifacts(host, plan)
        before = len(host.calls)
        result = release.finalize_release(
            host,
            tag=plan.tag,
            version=None,
            platform="all",
            dry_run=False,
        )
        self.assertFalse(result.draft)
        self.assertFalse(result.prerelease)
        finalize_calls = host.calls[before:]
        self.assertEqual(finalize_calls[-1], ("update", plan.tag))
        self.assertTrue(
            all(call[0] == "upload" for call in finalize_calls[:-1])
        )
        self.assertEqual(
            {call[1] for call in finalize_calls[:-1]},
            set(release.required_manifest_names()),
        )
        self.assertIn("appcast.xml", result.assets)
        self.assertIn("release.json", result.assets)

    def test_finalize_is_idempotent(self):
        host = FakeHost()
        plan = self.plan()
        self.publish(host, plan)
        before = len(host.calls)
        result = release.finalize_release(
            host,
            tag=plan.tag,
            version=None,
            platform="all",
            dry_run=False,
        )
        self.assertFalse(result.draft)
        self.assertEqual(host.calls[before:], [])

    def test_dry_run_finalize_does_not_upload_or_promote(self):
        host = FakeHost()
        plan = self.plan()
        self.draft_with_artifacts(host, plan)
        result = release.finalize_release(
            host,
            tag=plan.tag,
            version=None,
            platform="all",
            dry_run=True,
        )
        self.assertTrue(result.draft)
        self.assertFalse(release.has_all_manifests(host.releases[plan.tag]))

    def test_prerelease_stays_out_of_latest_and_public_mirrors(self):
        host = FakeHost()
        plan = self.plan(version="1.3.0-beta.1")
        ensure_plan, info = release.ensure_draft(
            host,
            tag=plan.tag,
            version=None,
            channel=None,
            now=datetime(2026, 12, 23, 6, 30, tzinfo=timezone.utc),
            notes="内测说明",
            dry_run=False,
        )
        self.assertEqual(ensure_plan.channel, "beta")
        self.assertTrue(info.prerelease)
        self.draft_with_artifacts(host, ensure_plan)
        release.finalize_release(
            host,
            tag=ensure_plan.tag,
            version=None,
            platform="all",
            dry_run=False,
        )
        self.assertIsNone(host.latest_official())
        mirror = FakeHost("gitee")
        self.assertEqual(
            release.mirror_release(
                host,
                [mirror],
                tag=ensure_plan.tag,
                version=None,
                dry_run=False,
            ),
            [],
        )
        self.assertEqual(mirror.releases, {})

    def test_mirror_failure_leaves_github_official_and_rerun_is_idempotent(self):
        host = FakeHost()
        plan = self.plan()
        self.publish(host, plan)
        mirror = FakeHost("gitee")
        mirror.fail_upload = "release.json"
        with self.assertRaisesRegex(release.ReleaseError, "upload failed"):
            release.mirror_release(
                host,
                [mirror],
                tag=plan.tag,
                version=None,
                dry_run=False,
            )
        github_release = host.releases[plan.tag]
        self.assertFalse(github_release.draft)
        self.assertFalse(github_release.prerelease)
        mirror_release = mirror.find_release(plan.tag)
        self.assertIsNotNone(mirror_release)
        self.assertTrue(mirror_release.draft)
        mirror.fail_upload = None
        released = release.mirror_release(
            host,
            [mirror],
            tag=plan.tag,
            version=None,
            dry_run=False,
        )
        self.assertEqual(released, ["gitee"])
        self.assertFalse(mirror.find_release(plan.tag).draft)
        self.assertFalse(mirror.find_release(plan.tag).prerelease)
        before = len(mirror.calls)
        self.assertEqual(
            release.mirror_release(
                host,
                [mirror],
                tag=plan.tag,
                version=None,
                dry_run=False,
            ),
            ["gitee"],
        )
        self.assertEqual(mirror.calls[before:], [])

    def test_rollback_revalidates_using_client_selection(self):
        host = FakeHost()
        old_plan = self.plan(version="1.2.0")
        new_plan = self.plan(version="1.3.0", minute=5)
        self.publish(host, old_plan)
        self.publish(host, new_plan)
        self.assertEqual(host.latest_official().tag, "v1.3.0")

        candidate = release.rollback_release(
            [host],
            tag="v1.3.0",
            to_tag="v1.2.0",
            dry_run=False,
        )
        self.assertEqual(candidate.version, "1.2.0")
        self.assertNotEqual(candidate.version, "1.3.0")
        self.assertEqual(host.latest_official().tag, "v1.2.0")
        self.assertTrue(host.releases["v1.3.0"].prerelease)
        self.assertIn(("v1.3.0", "oasx_v1.3.0_windows.zip"), host.contents)

    def test_mirror_configuration_is_explicit_and_token_is_not_in_manifests(self):
        mirrors = release.parse_config_mirrors(
            {
                "OASX_MIRROR_GITEE_TOKEN": "sentinel-token",
                "OASX_MIRROR_GITEE_REPO": "nearaura/OASX",
            }
        )
        self.assertEqual(len(mirrors), 1)
        self.assertEqual(mirrors[0].name, "gitee")
        plan = self.plan()
        mapping = self.artifacts(plan.tag)
        files = release.build_manifests(plan, mapping, platform="all")
        for file in files:
            self.assertNotIn(b"sentinel-token", file.data)
            self.assertNotIn(b"OASX_MIRROR", file.data)

    def test_stamp_updates_pubspec_and_is_dry_run_safe(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "pubspec.yaml"
            path.write_text("name: oasx\nversion: 0.3.2+1\n", encoding="utf-8")
            release.stamp_version("1.2.0", 202612231430, pubspec_path=path, dry_run=True)
            self.assertIn("version: 0.3.2+1", path.read_text(encoding="utf-8"))
            release.stamp_version("1.2.0", 202612231430, pubspec_path=path)
            self.assertIn(
                "version: 1.2.0+202612231430",
                path.read_text(encoding="utf-8"),
            )

    def test_rollback_dry_run_reports_target_without_mutating(self):
        host = FakeHost()
        old_plan = self.plan(version="1.2.0")
        new_plan = self.plan(version="1.3.0", minute=5)
        self.publish(host, old_plan)
        self.publish(host, new_plan)
        before = len(host.calls)
        candidate = release.rollback_release(
            [host],
            tag="v1.3.0",
            to_tag="v1.2.0",
            dry_run=True,
        )
        self.assertEqual(candidate.version, "1.2.0")
        self.assertEqual(candidate.source, "dry-run")
        self.assertEqual(host.calls[before:], [])
        self.assertEqual(host.latest_official().tag, "v1.3.0")

    def test_read_changelog_takes_version_body(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "changelog.md"
            path.write_text(
                "# 更新\n\n## v1.2.0 · 2026-12-23\n\n- 新增发布脚本\n\n## v1.1.0 · 2026-12-01\n\n- 旧版本\n",
                encoding="utf-8",
            )
            notes = release.read_changelog("1.2.0", path)
            self.assertEqual(notes, "- 新增发布脚本")
            with self.assertRaises(release.ReleaseError):
                release.read_changelog("1.2.1", path)

    def test_rollback_is_blocked_when_revoked_reference_still_active(self):
        host = FakeHost()
        old_plan = self.plan(version="1.2.0")
        new_plan = self.plan(version="1.3.0", minute=5)
        self.publish(host, old_plan)
        self.publish(host, new_plan)
        with self.assertRaises(release.ReleaseError):
            release.rollback_release(
                [host],
                tag="v1.3.0",
                to_tag="v1.3.0",
                dry_run=True,
            )


if __name__ == "__main__":
    unittest.main()
