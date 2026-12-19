"""README 转 Dart 常量的守卫：产物会被当成 Dart 源文件编译。

上游是旧仓库（runhey/OnmyojiAutoScript），拉取和写文件那半已经不可用；
这里只锁纯函数，防止有人把它改成会写出坏 Dart 的东西。
"""

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import update_readme  # noqa: E402


class ProcessReadmeTest(unittest.TestCase):
    def test_wraps_the_text_in_a_dart_constant(self):
        result = update_readme.process_readme("hello")
        self.assertTrue(result.startswith('const String githubReadme = """\n# \n'))
        self.assertTrue(result.endswith('""";'))
        self.assertIn("hello", result)

    def test_html_line_breaks_become_markdown(self):
        result = update_readme.process_readme("a<br>b</div>c")
        self.assertIn("a\nb\nc", result)

    def test_badge_block_is_removed(self):
        result = update_readme.process_readme(update_readme.bagde_html + "正文")
        self.assertNotIn("img.shields.io", result)
        self.assertNotIn("<div>", result)


if __name__ == "__main__":
    unittest.main()
