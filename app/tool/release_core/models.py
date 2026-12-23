from __future__ import annotations

import json
import logging
import re
from dataclasses import dataclass, field
from datetime import datetime, timedelta, timezone

APP_ID = "com.oas.oasx"
REPOSITORY = "nearaura/OASX"
UPDATE_PUBLIC_KEY_B64 = "vCbe9FtRnZdvwLNwGLX0gxZ21lWcgt1eIZY7S+6KC+o="
UTC8 = timezone(timedelta(hours=8))
RELEASE_PAGE = "https://github.com/{repo}/releases/tag/{tag}"
SPARKLE_NS = "http://www.andymatuschak.org/xml-namespaces/sparkle"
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
