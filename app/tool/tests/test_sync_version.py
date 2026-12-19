"""版本同步守卫：pubspec 的 version / msix_version 是发布口径。

改错这两行会让 tag、包版本和商店提审对不上，所以这里把输入输出钉死。
只碰临时文件，不动仓库里的 pubspec.yaml。
"""

import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import ruamel.yaml  # noqa: E402

import sync_version  # noqa: E402

PUBSPEC = """\
name: oasx
version: 1.0.0+3
environment:
  sdk: ^3.9.0
# 构建号由 CI 递增，不要手改
msix_config:
  msix_version: 1.0.0.0
"""


class SyncVersionTest(unittest.TestCase):
    def setUp(self):
        self._dir = tempfile.TemporaryDirectory()
        self.addCleanup(self._dir.cleanup)
        self.path = Path(self._dir.name) / "pubspec.yaml"
        self.path.write_text(PUBSPEC, encoding="utf-8")

    def read(self):
        yaml = ruamel.yaml.YAML()
        with open(self.path, encoding="utf-8") as handle:
            return yaml.load(handle)

    def test_default_bumps_build_number_and_keeps_version(self):
        sync_version.sync_version(pubspec_path=self.path)
        data = self.read()
        self.assertEqual(data["version"], "1.0.0+4")
        self.assertEqual(data["msix_config"]["msix_version"], "1.0.0.0")

    def test_new_version_also_moves_msix_version(self):
        sync_version.sync_version("2.0.0", self.path)
        data = self.read()
        self.assertEqual(data["version"], "2.0.0+4")
        self.assertEqual(data["msix_config"]["msix_version"], "2.0.0.0")

    def test_invalid_version_fails_without_touching_the_file(self):
        self.path.write_text(PUBSPEC.replace("1.0.0+3", "1.0.0"), encoding="utf-8")
        before = self.path.read_text(encoding="utf-8")
        with self.assertRaises(ValueError):
            sync_version.sync_version(pubspec_path=self.path)
        self.assertEqual(self.path.read_text(encoding="utf-8"), before)

    def test_comments_and_other_keys_survive_the_round_trip(self):
        sync_version.sync_version(pubspec_path=self.path)
        self.assertIn("# 构建号由 CI 递增，不要手改", self.path.read_text(encoding="utf-8"))
        data = self.read()
        self.assertEqual(data["name"], "oasx")
        self.assertEqual(data["environment"]["sdk"], "^3.9.0")


class SplitVersionTest(unittest.TestCase):
    def test_splits_version_and_build_number(self):
        self.assertEqual(sync_version.split_version("1.0.0+3"), ("1.0.0", 3))

    def test_missing_build_number_is_an_error(self):
        with self.assertRaises(ValueError):
            sync_version.split_version("1.0.0")


if __name__ == "__main__":
    unittest.main()
