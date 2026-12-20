"""构建脚本守卫：build 失败必须非 0 退出。

原来的写法只打印 stdout，flutter 失败也返回 0，调用方会把失败当成功。
"""

import io
import sys
import unittest
from contextlib import redirect_stdout
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import release_windows  # noqa: E402

FLUTTER_OUTPUT = """\
Building Windows application...
Built build\\windows\\x64\\runner\\Release\\oasx.exe
"""


class ReleaseDirTest(unittest.TestCase):
    def test_finds_the_nested_release_directory(self):
        self.assertEqual(
            release_windows.release_dir(FLUTTER_OUTPUT),
            "build\\windows\\x64\\runner\\Release",
        )

    def test_missing_directory_is_none(self):
        self.assertIsNone(release_windows.release_dir("Building Windows application..."))


class MainTest(unittest.TestCase):
    def run_main(self, returncode, stdout):
        result = mock.Mock(returncode=returncode, stdout=stdout)
        output = io.StringIO()
        with mock.patch.object(
            release_windows.subprocess, "run", return_value=result
        ), mock.patch.object(release_windows.os, "chdir"), redirect_stdout(output):
            code = release_windows.main()
        return code, output.getvalue()

    def test_success_prints_the_release_directory(self):
        code, output = self.run_main(0, FLUTTER_OUTPUT)
        self.assertEqual(code, 0)
        self.assertIn("build\\windows\\x64\\runner\\Release", output)

    def test_failure_does_not_exit_zero(self):
        code, output = self.run_main(1, "error: build failed")
        self.assertEqual(code, 1)
        self.assertIn("退出码 1", output)


if __name__ == "__main__":
    unittest.main()
