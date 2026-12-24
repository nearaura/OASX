from __future__ import annotations

import argparse
import os
import sys
from datetime import datetime
from pathlib import Path
from typing import Mapping, Sequence

import requests

from release_core.hosts import (
    _host_required,
    _resolve_github,
    parse_config_mirrors,
)
from release_core.models import REPOSITORY, UTC8, ReleaseError
from release_core.planning import stamp_version
from release_core.workflow import (
    ensure_draft,
    finalize_release,
    mirror_release,
    rollback_release,
    upload_artifacts,
)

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
