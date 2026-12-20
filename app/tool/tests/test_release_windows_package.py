"""打包守卫：版本号与 Release 目录决定 zip 的名字和入包内容。

取错版本会发出名字不对的包，取错目录会打出空包，两种都不报错。
"""

import os
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import release_windows_package as package  # noqa: E402


class ChangelogVersionTest(unittest.TestCase):
    def test_picks_the_first_release_heading(self):
        text = "# 更新记录\n\n## v1.2.3\n\n## v1.2.2\n"
        self.assertEqual(package.changelog_version(text), "v1.2.3")

    def test_accepts_the_version_inside_a_sentence(self):
        self.assertEqual(package.changelog_version("本次 v0.9.1 修复退出耗时"), "v0.9.1")

    def test_missing_version_is_an_error_not_an_empty_package_name(self):
        with self.assertRaises(ValueError):
            package.changelog_version("没有版本号")


class ReleasePathTest(unittest.TestCase):
    def setUp(self):
        self._dir = tempfile.TemporaryDirectory()
        self.addCleanup(self._dir.cleanup)
        self.addCleanup(os.chdir, os.getcwd())
        os.chdir(self._dir.name)

    def touch_exe(self, folder):
        target = Path(folder) / "oasx.exe"
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(b"")

    def test_prefers_the_x64_layout(self):
        self.touch_exe("build/windows/x64/runner/Release")
        self.touch_exe("build/windows/runner/Release")
        self.assertEqual(
            package.release_path(None), "./build/windows/x64/runner/Release"
        )

    def test_falls_back_to_the_legacy_layout(self):
        self.touch_exe("build/windows/runner/Release")
        self.assertEqual(
            package.release_path(None), "./build/windows/runner/Release"
        )

    def test_explicit_path_wins(self):
        self.assertEqual(
            package.release_path("./build/custom/Release"), "./build/custom/Release"
        )

    def test_no_build_is_an_error(self):
        with self.assertRaises(FileNotFoundError):
            package.release_path(None)


class NormalizeReleasePathTest(unittest.TestCase):
    def test_keeps_the_build_relative_part(self):
        self.assertEqual(
            package.normalize_release_path("./build/windows/x64/runner/Release"),
            "build/windows/x64/runner/Release",
        )

    def test_handles_absolute_windows_paths(self):
        self.assertEqual(
            package.normalize_release_path(
                "C:\\proj\\build\\windows\\runner\\Release"
            ),
            "build/windows/runner/Release",
        )

    def test_unmatched_path_is_returned_unchanged(self):
        self.assertEqual(package.normalize_release_path("nonsense"), "nonsense")


if __name__ == "__main__":
    unittest.main()
