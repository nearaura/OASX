"""test_file_size_test 守卫本身的 md5 锁：这个测试文件一旦被改动，守卫规则可能被悄悄移除或放宽。

要改 test/arch/test_file_size_test.dart，必须同时更新这里的 EXPECTED_MD5。
"""

import hashlib
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[3]
GUARD = REPO / "app" / "test" / "arch" / "test_file_size_test.dart"
EXPECTED_MD5 = "396fb3363cd6f8c5941d5aec2d97a360"


class TestFileSizeGuardTest(unittest.TestCase):
    def test_guard_file_md5_unchanged(self):
        self.assertTrue(GUARD.is_file(), f"缺少守卫文件: {GUARD}")
        # Normalize line endings: checkouts on Windows may contain CRLF while CI/Linux uses LF.
        actual = hashlib.md5(GUARD.read_text(encoding="utf-8").replace("\r\n", "\n").encode("utf-8")).hexdigest()
        self.assertEqual(
            actual,
            EXPECTED_MD5,
            "test/arch/test_file_size_test.dart 被改动了；"
            "如果是有意修改，请同步更新 EXPECTED_MD5。",
        )


if __name__ == "__main__":
    unittest.main()
