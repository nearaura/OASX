"""启动探针的守卫测试：段定义、单位、格式化规则、报告内容。

这些测试故意写得死板：改动分段名称/顺序/单位/`≈0` 规则时，测试必须先改。
它们不碰 Windows API，任何平台都能跑：

    cd app
    python -m unittest discover -s tool/tests -p "test_*.py"
"""

import re
import sys
import unittest
from pathlib import Path

# 测试放在 tool/tests/，把 tool/ 加进 sys.path 才能 import 被测模块。
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import startup_probe as probe  # noqa: E402

META = {
    "collectedAt": "2026-12-19T19:33:35+08:00",
    "host": "TESTHOST",
    "os": "Windows-11",
    "cpu": "AMD64",
    "flutter": "Flutter 3.50.1",
    "commit": "58ea4b8",
    "dirty": False,
    "exe": "build/oasx.exe",
    "mode": "profile",
    "samples": 1,
    "pollMs": 5,
}

SAMPLE = {
    "pid": 1,
    "p0ProcessCreated": 100.0,
    "p1EngineEnter": 100.1,
    "p2Main": 100.13,
    "p9FirstFrame": 100.36,
    "p10Rasterized": 100.6,
    "p11WindowVisible": 100.602,
    "startupInitialized": 100.35,
    "appearanceLoaded": 100.38,
    "traceDurationsMs": {
        "frameworkInit": 30.0,
        "firstFrame": 260.0,
        "rasterized": 500.0,
        "afterFrameworkInit": 230.0,
    },
}


def payload():
    durations = probe.durations(SAMPLE)
    return {
        "kind": "startup-probe",
        "meta": dict(META),
        "samples": [SAMPLE],
        "median": durations,
    }


class SegmentContractTest(unittest.TestCase):
    """节点名字、顺序、单位是报告的口径，改它必须改测试。"""

    def test_segments_exact(self):
        self.assertEqual(
            [(key, name) for key, name, _ in probe.SEGMENTS],
            [
                ("processToEngine", "进程创建 → 引擎入口"),
                ("engineToMain", "引擎入口 → main()"),
                ("mainToFirstFrame", "main() → 首帧构建"),
                ("firstFrameToRaster", "首帧构建 → 光栅化"),
                ("rasterToVisible", "光栅化 → 窗口显示"),
            ],
        )

    def test_table_rows_exact(self):
        self.assertEqual(
            [(key, name) for key, name, _ in probe.TABLE_ROWS],
            [
                ("processToEngine", "进程创建 → 引擎入口"),
                ("engineToMain", "引擎入口 → main()"),
                ("mainToFirstFrame", "main() → 首帧构建"),
                ("firstFrameToRaster", "首帧构建 → 光栅化"),
                ("rasterToVisible", "光栅化 → 窗口显示"),
                ("mainToInitialized", "main() → 两次 await 结束"),
                ("mainToAppearance", "main() → 外观就绪"),
                ("processToVisible", "进程创建 → 窗口显示（总计）"),
            ],
        )

    def test_every_row_has_a_colour_only_for_chart_segments(self):
        for key, _name, colour in probe.SEGMENTS:
            self.assertRegex(colour, r"^#[0-9a-f]{6}$", key)
        for key, _name, colour in probe.TABLE_ROWS[len(probe.SEGMENTS):]:
            self.assertEqual(colour, "", key)


class FormattingTest(unittest.TestCase):
    def test_approx_zero_below_poll_interval(self):
        self.assertEqual(probe._fmt_ms(0.7, 5), "≈0（≤5 ms）")
        self.assertEqual(probe._fmt_ms(-1.0, 5), "≈0（≤5 ms）")

    def test_negative_beyond_poll_interval_is_an_anomaly(self):
        self.assertEqual(probe._fmt_ms(-8.0, 5), "异常 -8 ms")

    def test_milliseconds_are_rounded_without_sign(self):
        self.assertEqual(probe._fmt_ms(109.1, 5), "109 ms")
        self.assertEqual(probe._fmt_ms(5.0, 5), "5 ms")

    def test_missing_value(self):
        self.assertEqual(probe._fmt_ms(None, 5), "—")

    def test_median_ignores_missing_and_rounds(self):
        self.assertEqual(probe._median([1.0, 2.0, 3.0]), 2.0)
        self.assertEqual(probe._median([1.0, None, 3.0]), 2.0)
        self.assertIsNone(probe._median([None]))


class TicksTest(unittest.TestCase):
    def test_ticks_never_pass_the_maximum(self):
        for maximum in (0, 3.5, 626.1, 999, 1000, 1500, 2400):
            ticks = probe._ticks(maximum)
            for value, percent in ticks:
                self.assertLessEqual(value, maximum)
                self.assertGreaterEqual(percent, 0)
                self.assertLessEqual(percent, 100)

    def test_tick_step_switches_at_one_second(self):
        self.assertEqual(probe._ticks(626.1)[1][0], 100)
        self.assertEqual(probe._ticks(1500)[1][0], 200)


class DurationsTest(unittest.TestCase):
    def test_spans_are_milliseconds(self):
        result = probe.durations(SAMPLE)
        self.assertEqual(result["processToEngine"], 100.0)
        self.assertEqual(result["engineToMain"], 30.0)
        self.assertEqual(result["mainToFirstFrame"], 230.0)
        self.assertEqual(result["firstFrameToRaster"], 240.0)
        self.assertEqual(result["rasterToVisible"], 2.0)
        self.assertEqual(result["processToVisible"], 602.0)
        self.assertEqual(result["mainToInitialized"], 220.0)
        self.assertEqual(result["mainToAppearance"], 250.0)

    def test_missing_end_is_none(self):
        sample = dict(SAMPLE)
        sample["p11WindowVisible"] = None
        self.assertIsNone(probe.durations(sample)["processToVisible"])


class ReportContractTest(unittest.TestCase):
    def test_html_contains_every_node_and_no_codes(self):
        html = probe.render_html(payload())
        for _key, name, _colour in probe.TABLE_ROWS:
            self.assertIn(name, html)
        self.assertIn("≈0（≤5 ms）", html)
        self.assertIn("中位", html)
        self.assertIn("横轴：0 = 进程创建", html)
        self.assertIsNone(re.search(r"\bP\d", html), "报告里不允许出现 P0/P11 这类代号")

    def test_html_axis_ticks_stay_inside_the_chart(self):
        html = probe.render_html(payload())
        axis = re.search(r'<div class="axis">(.*?)</div>', html)
        self.assertIsNotNone(axis)
        percentages = [float(value) for value in re.findall(r"left:([\d.]+)%", axis.group(1))]
        self.assertTrue(percentages)
        self.assertLessEqual(max(percentages), 100.0)

    def test_markdown_matches_html(self):
        markdown = probe.render_markdown(payload())
        for _key, name, _colour in probe.TABLE_ROWS:
            self.assertIn(name, markdown)
        self.assertIn("≈0（≤5 ms）", markdown)

    def test_meta_fields_are_rendered(self):
        html = probe.render_html(payload())
        for field in ("TESTHOST", "Windows-11", "Flutter 3.50.1", "58ea4b8", "profile"):
            self.assertIn(field, html)


def with_frame_trace(base):
    data = dict(base)
    data["frameTrace"] = {
        "durationMs": 2000,
        "frames": 48,
        "rendered": 65,
        "readbackMs": 15.7,
        "changes": [
            {
                "frame": 2,
                "previous": 1,
                "offsetMs": 416.7,
                "ratio": 79.02,
                "changedPixels": 740078,
                "bbox": [0, 0, 1184, 791],
            }
        ],
    }
    return data


class FramePostSectionTest(unittest.TestCase):
    """窗口显示之后的记录必须单独一段，接在节点图下面，不能挤进节点那一行。"""

    def test_html_puts_post_section_after_the_chart(self):
        html = probe.render_html(with_frame_trace(payload()))
        self.assertIn("首帧之后", html)
        self.assertIn("抓到 48 帧", html)
        self.assertIn("单帧回读 15.7 ms", html)
        self.assertIn("track post", html)
        self.assertLess(
            html.index("横轴：0 = 进程创建"),
            html.index("首帧之后"),
            "首帧之后的记录要排在节点图后面",
        )
        self.assertLess(
            html.index("首帧之后"),
            html.index("明细"),
            "明细表在最后，首帧之后不能跑到表后面",
        )

    def test_html_without_trace_has_no_post_section(self):
        self.assertNotIn("首帧之后", probe.render_html(payload()))

    def test_markdown_post_section(self):
        markdown = probe.render_markdown(with_frame_trace(payload()))
        self.assertIn("## 首帧之后", markdown)
        self.assertIn("抓到 48 帧", markdown)
        self.assertIn("417 ms", markdown)

    def test_post_section_without_changes(self):
        data = with_frame_trace(payload())
        data["frameTrace"] = dict(data["frameTrace"], changes=[])
        html = probe.render_html(data)
        self.assertIn("整段没有检测到变化", html)


if __name__ == "__main__":
    unittest.main()
