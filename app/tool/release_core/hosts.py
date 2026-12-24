from __future__ import annotations

from dataclasses import replace
from typing import Any, Iterable, Mapping, Protocol
from urllib.parse import quote

import requests

from release_core.manifests import (
    parse_appcast,
    parse_release_json,
    select_candidate,
)
from release_core.models import (
    REPOSITORY,
    AssetInfo,
    FeedCandidate,
    ReleaseError,
    ReleaseInfo,
    ReleasePlan,
)
from release_core.planning import (
    manifest_names,
    parse_portable_datetime,
)
from release_core.signing import verify_signature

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
