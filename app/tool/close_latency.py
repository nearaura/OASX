"""关闭耗时验收：启动真实构建，等应用就绪后发 WM_CLOSE，测窗口消失和进程结束。

背景：`windowManager.destroy()` 只是 `PostQuitMessage`，窗口会停在屏幕上等引擎和
COM 收尾，Windows 实测 3296 ms；改走 `setPreventClose(false)` + `close()` 后约
300 ms。这个脚本把「不超过 1 秒」变成可重复执行的检查，回归时非 0 退出。

就绪判定用托盘图标：托盘在启动初始化末尾注册，图标出现说明启动流程已跑完。
在启动中途关窗会把初始化收尾算进耗时，测出来是 1 秒以上的假慢。

用法：
  python tool/close_latency.py --exe build/windows/x64/runner/Debug/oasx.exe
  python tool/close_latency.py --exe <exe> --budget-ms 1000 --samples 3

窗口消失或进程结束的中位数超过预算即判失败。仅支持 Windows。
"""

import argparse
import ctypes
import statistics
import subprocess
import sys
import time
from ctypes import wintypes

WINDOW_CLASS = "FLUTTER_RUNNER_WIN32_WINDOW"
WM_CLOSE = 0x0010

# WinDLL / WINFUNCTYPE 只有 Windows 有；CI 在 Linux 上跑纯判定测试，
# 系统调用只在 win32 下加载（见 docs/testing/notifications-windows.md）。
if sys.platform == "win32":
    CALLBACK = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    user32 = ctypes.WinDLL("user32", use_last_error=True)
    shell32 = ctypes.WinDLL("shell32", use_last_error=True)
    Shell_NotifyIconGetRect = shell32.Shell_NotifyIconGetRect


class NOTIFYICONIDENTIFIER(ctypes.Structure):
    _fields_ = [
        ("cbSize", wintypes.DWORD),
        ("hWnd", wintypes.HWND),
        ("uID", wintypes.UINT),
        ("guidItem", ctypes.c_byte * 16),
    ]


class RECT(ctypes.Structure):
    _fields_ = [
        ("left", wintypes.LONG),
        ("top", wintypes.LONG),
        ("right", wintypes.LONG),
        ("bottom", wintypes.LONG),
    ]


def find_window(pid: int):
    found = []

    def callback(hwnd, _):
        owner = wintypes.DWORD()
        user32.GetWindowThreadProcessId(hwnd, ctypes.byref(owner))
        if owner.value != pid:
            return True
        name = ctypes.create_unicode_buffer(256)
        user32.GetClassNameW(hwnd, name, 256)
        if name.value == WINDOW_CLASS:
            found.append(hwnd)
            return False
        return True

    user32.EnumWindows(CALLBACK(callback), 0)
    return found[0] if found else None


def tray_registered(hwnd) -> bool:
    ident = NOTIFYICONIDENTIFIER(
        cbSize=ctypes.sizeof(NOTIFYICONIDENTIFIER), hWnd=hwnd, uID=1
    )
    rect = RECT()
    return Shell_NotifyIconGetRect(ctypes.byref(ident), ctypes.byref(rect)) == 0


def wait_until(predicate, deadline: float):
    while time.monotonic() < deadline:
        if predicate():
            return time.monotonic()
        time.sleep(0.005)
    return None


def wait_for_value(produce, deadline: float):
    while time.monotonic() < deadline:
        value = produce()
        if value:
            return value
        time.sleep(0.005)
    return None


def measure(exe: str, ready_timeout_s: float, timeout_s: float):
    process = subprocess.Popen([exe])
    deadline = time.monotonic() + ready_timeout_s
    window = wait_for_value(lambda: find_window(process.pid), deadline)
    if window is None:
        process.kill()
        raise RuntimeError("no app window before ready timeout")
    if not wait_until(lambda: tray_registered(window), deadline):
        process.kill()
        raise RuntimeError("tray icon never registered before ready timeout")
    time.sleep(0.2)

    close_deadline = time.monotonic() + timeout_s
    posted_at = time.monotonic()
    user32.PostMessageW(window, WM_CLOSE, 0, 0)
    window_gone = wait_until(
        lambda: not user32.IsWindow(window), close_deadline
    )
    process_gone = wait_until(lambda: process.poll() is not None, close_deadline)
    if window_gone is None or process_gone is None:
        process.kill()
        raise RuntimeError("window or process still alive after timeout")
    return (
        round((window_gone - posted_at) * 1000),
        round((process_gone - posted_at) * 1000),
    )


def medians(windows: list[int], processes: list[int]) -> tuple[int, int]:
    """两组样本各取中位数，四舍五入到毫秒。"""
    return round(statistics.median(windows)), round(statistics.median(processes))


def verdict(window_ms: int, process_ms: int, budget_ms: int) -> int:
    """任一指标超过预算返回 1；等于预算算通过。比较方向写反这道门就永远绿。"""
    return 1 if max(window_ms, process_ms) > budget_ms else 0


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--exe", required=True, help="built executable path")
    parser.add_argument("--budget-ms", type=int, default=1000)
    parser.add_argument("--samples", type=int, default=3)
    parser.add_argument("--ready-timeout-ms", type=int, default=30000)
    parser.add_argument("--timeout-ms", type=int, default=15000)
    args = parser.parse_args()

    if sys.platform != "win32":
        print("close_latency: Windows only")
        return 2

    windows, processes = [], []
    try:
        for index in range(args.samples):
            window_ms, process_ms = measure(
                args.exe, args.ready_timeout_ms / 1000, args.timeout_ms / 1000
            )
            print(
                f"sample{index + 1} window_gone_ms={window_ms} "
                f"process_gone_ms={process_ms}"
            )
            windows.append(window_ms)
            processes.append(process_ms)
    except (OSError, RuntimeError) as error:
        print(f"close_latency: {error}")
        return 2

    window_median, process_median = medians(windows, processes)
    print(f"median window_gone_ms={window_median} process_gone_ms={process_median}")
    if verdict(window_median, process_median, args.budget_ms):
        print(f"close_latency: exceed budget {args.budget_ms} ms")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
