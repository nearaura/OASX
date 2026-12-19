"""启动预算守卫：仓库里最新一次启动报告必须存在、口径正确、且不超过预算。

这里不重新测量（CI 机器不可比），只守仓库里那份被提交的报告：
每次重采都会覆盖它，跑得慢了就会被这条测试拦下来。

预算改动必须同步改 `docs/openspec/changes/app-start/design.md`，
否则 `test_budget_is_documented` 会失败。
"""

import json
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[3]
REPORT = REPO / "docs" / "assets" / "performance" / "startup-latest.json"
DESIGN = REPO / "docs" / "openspec" / "changes" / "app-start" / "design.md"

# 进程创建 → 窗口显示的预算（毫秒）。本机近期单样本 605–713 ms。
BUDGET_MS = 700


class StartupBudgetTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        if not REPORT.exists():
            raise AssertionError(
                f"缺少 {REPORT}；先跑 `python tool/startup_probe.py --samples 5`"
            )
        cls.data = json.loads(REPORT.read_text(encoding="utf-8"))

    def test_report_is_profile_and_has_samples(self):
        self.assertEqual(self.data["kind"], "startup-probe")
        self.assertEqual(self.data["meta"]["mode"], "profile")
        self.assertGreaterEqual(
            self.data["meta"]["samples"],
            3,
            "入库报告至少 3 次样本（默认 5 次）；"
            "单样本噪声可达 ±130 ms，只配调试看，不能当基线",
        )
        self.assertGreaterEqual(len(self.data["samples"]), 1)

    def test_total_within_budget(self):
        total = self.data["median"]["processToVisible"]
        self.assertIsNotNone(total, "median.processToVisible 缺失")
        self.assertLessEqual(
            total,
            BUDGET_MS,
            f"进程创建 → 窗口显示 {total} ms 超过 {BUDGET_MS} ms 预算："
            "要么修，要么在 design.md 里记录原因并显式调高预算",
        )

    def test_segments_are_sane(self):
        median = self.data["median"]
        for key in (
            "processToEngine",
            "engineToMain",
            "mainToFirstFrame",
            "firstFrameToRaster",
        ):
            self.assertIsNotNone(median[key], f"{key} 缺失")
            self.assertGreaterEqual(median[key], 0, key)
        self.assertIsNotNone(median["rasterToVisible"])
        self.assertLessEqual(
            median["rasterToVisible"],
            2 * self.data["meta"]["pollMs"],
            "该段由轮询决定，最多晚一个轮询周期；超出两倍说明窗口时间戳取错了",
        )
        self.assertGreaterEqual(
            median["rasterToVisible"], 0, "不许出现负的「光栅化 → 窗口显示」"
        )

    def test_samples_are_ordered_in_time(self):
        for sample in self.data["samples"]:
            self.assertLess(
                sample["p0ProcessCreated"],
                sample["p11WindowVisible"],
                "窗口显示早于进程创建，说明两次运行的事件串了",
            )

    def test_budget_is_documented(self):
        text = DESIGN.read_text(encoding="utf-8")
        self.assertIn(f"{BUDGET_MS} ms", text, "预算改了要同步 design.md")
        self.assertIn(
            "test_startup_baseline.py",
            text,
            "design.md 要写明这份预算由哪条测试守着",
        )


if __name__ == "__main__":
    unittest.main()
