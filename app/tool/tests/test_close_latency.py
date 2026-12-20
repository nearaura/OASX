"""关闭耗时门禁的守卫：预算判定写反，这道门就会永远绿。

真实测量要 Windows 桌面会话和已构建的 exe，这里只替换系统调用，
守的是判定逻辑、退出码，以及「取不到窗口不许当成功」。
"""

import io
import sys
import time
import unittest
from contextlib import redirect_stdout
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import close_latency  # noqa: E402


class VerdictTest(unittest.TestCase):
    def test_under_budget_passes(self):
        self.assertEqual(close_latency.verdict(188, 266, 1000), 0)

    def test_exactly_on_budget_passes(self):
        self.assertEqual(close_latency.verdict(1000, 266, 1000), 0)

    def test_one_millisecond_over_fails(self):
        self.assertEqual(close_latency.verdict(1001, 266, 1000), 1)

    def test_either_metric_over_budget_fails(self):
        self.assertEqual(close_latency.verdict(188, 1001, 1000), 1)

    def test_numbers_from_the_destroy_path_fail(self):
        self.assertEqual(close_latency.verdict(3296, 3500, 1000), 1)


class MedianTest(unittest.TestCase):
    def test_medians_of_three_samples(self):
        self.assertEqual(
            close_latency.medians([300, 350, 400], [320, 360, 410]), (350, 360)
        )


class GateTest(unittest.TestCase):
    def run_main(self, samples, budget_ms=1000):
        count = len(samples) if isinstance(samples, list) else 1
        argv = [
            "close_latency.py",
            "--exe",
            "fake.exe",
            "--samples",
            str(count),
            "--budget-ms",
            str(budget_ms),
        ]
        output = io.StringIO()
        with mock.patch.object(sys, "argv", argv), mock.patch.object(
            sys, "platform", "win32"
        ), mock.patch.object(
            close_latency, "measure", side_effect=samples
        ), redirect_stdout(output):
            code = close_latency.main()
        return code, output.getvalue()

    def test_fast_close_exits_zero(self):
        code, output = self.run_main([(300, 320), (350, 360), (400, 410)])
        self.assertEqual(code, 0)
        self.assertIn("median window_gone_ms=350 process_gone_ms=360", output)

    def test_slow_close_exits_one(self):
        code, output = self.run_main([(1200, 1300)], budget_ms=1000)
        self.assertEqual(code, 1)
        self.assertIn("exceed budget 1000 ms", output)

    def test_measurement_failure_exits_two(self):
        code, output = self.run_main(RuntimeError("no app window"))
        self.assertEqual(code, 2)
        self.assertIn("close_latency: no app window", output)


class MeasureTest(unittest.TestCase):
    def test_missing_window_kills_the_process_and_raises(self):
        process = mock.Mock(pid=1)
        with mock.patch.object(
            close_latency.subprocess, "Popen", return_value=process
        ), mock.patch.object(close_latency, "find_window", return_value=None):
            with self.assertRaises(RuntimeError):
                close_latency.measure("fake.exe", 0, 0)
        process.kill.assert_called_once()

    def test_tray_never_registered_is_a_failure(self):
        process = mock.Mock(pid=1)
        with mock.patch.object(
            close_latency.subprocess, "Popen", return_value=process
        ), mock.patch.object(
            close_latency, "find_window", return_value=4242
        ), mock.patch.object(
            close_latency, "tray_registered", return_value=False
        ):
            with self.assertRaises(RuntimeError):
                close_latency.measure("fake.exe", 0, 0)
        process.kill.assert_called_once()


class WaitTest(unittest.TestCase):
    def test_returns_the_value_when_ready(self):
        self.assertEqual(
            close_latency.wait_for_value(lambda: 7, time.monotonic() + 1), 7
        )

    def test_returns_none_instead_of_spinning_past_the_deadline(self):
        self.assertIsNone(close_latency.wait_for_value(lambda: None, time.monotonic()))


if __name__ == "__main__":
    unittest.main()
