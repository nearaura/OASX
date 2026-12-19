"""启动探针：跑 profile 构建 N 次，采节点表 + 应用日志桩，输出报告到仓库。

节点定义见 docs/openspec/changes/app-start/design.md §1.1。可采到的：
进程创建（GetProcessTimes）、引擎入口（由 startupStarted 反推）、main()（startupStarted）、
首帧构建、首帧光栅化、窗口显示（EnumWindows + IsWindowVisible 轮询）。
DLL 加载没有标记，报告里并入「进程创建 → 引擎入口」；窗口显示的精度等于轮询间隔。

Windows only：其它平台的进程创建与窗口可见需要各自的 API，先不假装支持。

只保留一份最新报告，固定写到 docs/assets/performance/：
  startup-report.html   给人看：横轴、每段名称与毫秒数、测试条件
  startup.md            给 diff 看：同一张表
  startup-latest.json   给脚本看：原始样本与中位

测量期间应用窗口会被压到 z 序最底层并加 WS_EX_NOACTIVATE：照常渲染、不抢前台。

用法：
  python tool/startup_probe.py --samples 5
  python tool/startup_probe.py --samples 3 --open

flutter 不在 PATH 时设 FLUTTER_BIN 指向 flutter.bat。
"""

import argparse
import ctypes
import json
import os
import platform
import re
import shutil
import socket
import statistics
import subprocess
import sys
import time
from ctypes import wintypes
from datetime import datetime, timezone
from pathlib import Path

WINDOW_CLASS = "FLUTTER_RUNNER_WIN32_WINDOW"
PROCESS_NAME = "oasx.exe"
LOG_LINE = re.compile(r"^(\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d+)Z (\w+) (\w+)")
POLL_SECONDS = 0.005
DEBUG = False

GWL_EXSTYLE = -20
WS_EX_NOACTIVATE = 0x08000000
HWND_BOTTOM = 1
SWP_NOSIZE = 0x0001
SWP_NOMOVE = 0x0002
SWP_NOACTIVATE = 0x0010
SWP_NOOWNERZORDER = 0x0200

try:
    kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)
    user32 = ctypes.WinDLL("user32", use_last_error=True)

    user32.GetWindowLongPtrW.restype = ctypes.c_ssize_t
    user32.GetWindowLongPtrW.argtypes = [wintypes.HWND, ctypes.c_int]
    user32.SetWindowLongPtrW.restype = ctypes.c_ssize_t
    user32.SetWindowLongPtrW.argtypes = [wintypes.HWND, ctypes.c_int, ctypes.c_ssize_t]
except (AttributeError, OSError):
    # 非 Windows 上保持可导入：格式化、刻度、中位这些纯函数要能在任何平台
    # 被 `python -m unittest` 测到（守卫测试）。
    kernel32 = None
    user32 = None

WINDOWS = user32 is not None


class FILETIME(ctypes.Structure):
    _fields_ = [("low", wintypes.DWORD), ("high", wintypes.DWORD)]


class RECT(ctypes.Structure):
    _fields_ = [
        ("left", wintypes.LONG),
        ("top", wintypes.LONG),
        ("right", wintypes.LONG),
        ("bottom", wintypes.LONG),
    ]


if WINDOWS:
    user32.GetWindowRect.argtypes = [wintypes.HWND, ctypes.POINTER(RECT)]
    user32.GetClientRect.argtypes = [wintypes.HWND, ctypes.POINTER(RECT)]


class PROCESSENTRY32(ctypes.Structure):
    _fields_ = [
        ("dwSize", wintypes.DWORD),
        ("cntUsage", wintypes.DWORD),
        ("th32ProcessID", wintypes.DWORD),
        ("th32DefaultHeapID", ctypes.POINTER(ctypes.c_ulong)),
        ("th32ModuleID", wintypes.DWORD),
        ("cntThreads", wintypes.DWORD),
        ("th32ParentProcessID", wintypes.DWORD),
        ("pcPriClassBase", ctypes.c_long),
        ("dwFlags", wintypes.DWORD),
        ("szExeFile", ctypes.c_char * 260),
    ]


def _snapshot() -> list[tuple[int, str]]:
    TH32CS_SNAPPROCESS = 0x00000002
    snap = kernel32.CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0)
    if snap == -1:
        return []
    entry = PROCESSENTRY32()
    entry.dwSize = ctypes.sizeof(PROCESSENTRY32)
    result = []
    try:
        ok = kernel32.Process32First(snap, ctypes.byref(entry))
        while ok:
            result.append((entry.th32ProcessID, entry.szExeFile.decode(errors="ignore")))
            ok = kernel32.Process32Next(snap, ctypes.byref(entry))
    finally:
        kernel32.CloseHandle(snap)
    return result


def _creation_epoch(pid: int) -> float | None:
    PROCESS_QUERY_LIMITED_INFORMATION = 0x1000
    handle = kernel32.OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, False, pid)
    if not handle:
        return None
    try:
        created, exited, kernel, user = FILETIME(), FILETIME(), FILETIME(), FILETIME()
        ok = kernel32.GetProcessTimes(
            handle,
            ctypes.byref(created),
            ctypes.byref(exited),
            ctypes.byref(kernel),
            ctypes.byref(user),
        )
        if not ok:
            return None
        ticks = (created.high << 32) | created.low
        return ticks / 1e7 - 11644473600.0
    finally:
        kernel32.CloseHandle(handle)


def _find_window(pid: int) -> int | None:
    found: list[int] = []

    @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    def callback(hwnd, _):
        buffer = ctypes.create_unicode_buffer(256)
        user32.GetClassNameW(hwnd, buffer, 256)
        if buffer.value != WINDOW_CLASS:
            return True
        owner = wintypes.DWORD()
        user32.GetWindowThreadProcessId(hwnd, ctypes.byref(owner))
        if owner.value != pid:
            return True
        found.append(hwnd)
        return False

    user32.EnumWindows(callback, 0)
    return found[0] if found else None


def _pin_to_bottom(hwnd: int) -> None:
    """窗口压到最底层，且不抢焦点；测量期间不打扰前台的工作。"""
    style = user32.GetWindowLongPtrW(hwnd, GWL_EXSTYLE)
    user32.SetWindowLongPtrW(hwnd, GWL_EXSTYLE, style | WS_EX_NOACTIVATE)
    user32.SetWindowPos(
        hwnd,
        HWND_BOTTOM,
        0,
        0,
        0,
        0,
        SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE | SWP_NOOWNERZORDER,
    )


def _window_sizes(hwnd: int) -> tuple[list[int] | None, list[int] | None]:
    """外框与客户区尺寸。抓帧抓的是客户区（Flutter 渲染面），两者差一圈边框。"""
    outer = RECT()
    client = RECT()
    if not user32.GetWindowRect(hwnd, ctypes.byref(outer)):
        return None, None
    if not user32.GetClientRect(hwnd, ctypes.byref(client)):
        return None, None
    return (
        [outer.right - outer.left, outer.bottom - outer.top],
        [client.right - client.left, client.bottom - client.top],
    )


def _visible_window_epoch(pid: int) -> float | None:
    found: list[float] = []

    @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    def callback(hwnd, _):
        buffer = ctypes.create_unicode_buffer(256)
        user32.GetClassNameW(hwnd, buffer, 256)
        if buffer.value != WINDOW_CLASS:
            return True
        owner = wintypes.DWORD()
        user32.GetWindowThreadProcessId(hwnd, ctypes.byref(owner))
        if owner.value != pid:
            return True
        if user32.IsWindowVisible(hwnd):
            found.append(time.time())
            return False
        return True

    user32.EnumWindows(callback, 0)
    return found[0] if found else None


def _log_dir() -> Path:
    appdata = os.environ.get("APPDATA")
    if not appdata:
        raise SystemExit("APPDATA 未设置，无法定位日志目录")
    return Path(appdata) / "com.oas" / "oasx" / "app-logs"


def _read_events(start_epoch: float, slack: float = 5.0) -> dict[str, float]:
    """读日志事件，只保留 `start_epoch - slack` 之后的。

    锚在进程创建时刻时 slack 必须很小（0.5 s）：给 5 s 会把上一个样本的
    startupStarted 放进来，算出负的「进程创建 → 引擎入口」。
    """
    events: dict[str, float] = {}
    directory = _log_dir()
    if not directory.exists():
        return events
    for path in sorted(directory.glob("*.txt")):
        if path.stat().st_mtime < start_epoch - 300:
            continue
        try:
            lines = path.read_text(encoding="utf-8", errors="ignore").splitlines()
        except OSError:
            continue
        for line in lines:
            match = LOG_LINE.match(line)
            if not match:
                continue
            stamp = datetime.strptime(match.group(1), "%Y-%m-%dT%H:%M:%S.%f")
            epoch = stamp.replace(tzinfo=timezone.utc).timestamp()
            if epoch < start_epoch - slack:
                continue
            # 同一探针触发两次启动时，取最早的那个事件，别被后一次覆盖。
            previous = events.get(match.group(3))
            events[match.group(3)] = epoch if previous is None else min(previous, epoch)
    return events


def run_once(
    flutter: str,
    app_dir: Path,
    exe: Path,
    info: Path,
    timeout: float,
    frame_trace: bool = False,
) -> dict:
    known = {pid for pid, name in _snapshot() if name.lower() == PROCESS_NAME}
    before = info.stat().st_mtime if info.exists() else None
    started = time.time()
    previous_foreground = user32.GetForegroundWindow()

    frames_run = app_dir / "build" / "frame-trace" / "latest" / "run.json"
    if frame_trace and frames_run.exists():
        frames_run.unlink()

    command = [
        flutter,
        "run",
        "-d",
        "windows",
        "--profile",
        "--trace-startup",
    ]
    if frame_trace:
        # --use-application-binary 是「原样运行已构建的二进制」，
        # --dart-define 会被忽略；抓帧必须让 flutter run 带 define 重新编译。
        command.append("--dart-define=OASX_FRAME_TRACE=true")
    else:
        command += ["--use-application-binary", str(exe)]
    if flutter.lower().endswith((".bat", ".cmd")):
        command = ["cmd", "/c", *command]

    process = subprocess.Popen(
        command,
        cwd=str(app_dir),
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )

    pid = None
    hwnd = None
    pinned = False
    created = None
    visible = None
    window_outer = None
    window_client = None
    trace_at = None
    deadline = started + timeout

    try:
        while time.time() < deadline:
            if pid is None:
                for candidate, name in _snapshot():
                    if name.lower() == PROCESS_NAME and candidate not in known:
                        pid = candidate
                        created = _creation_epoch(candidate)
                        break
            if pid is not None and hwnd is None:
                hwnd = _find_window(pid)
            if hwnd is not None and not pinned:
                _pin_to_bottom(hwnd)
                pinned = True
                if DEBUG:
                    ex = user32.GetWindowLongPtrW(hwnd, GWL_EXSTYLE)
                    fg = user32.GetForegroundWindow()
                    print(
                        f"[debug] pinned hwnd={hwnd} exstyle=0x{ex & 0xFFFFFFFF:08x} "
                        f"noactivate={bool(ex & WS_EX_NOACTIVATE)} fg={fg}",
                        flush=True,
                    )
            if pid is not None and visible is None:
                visible = _visible_window_epoch(pid)
                if visible is not None and hwnd is not None:
                    _pin_to_bottom(hwnd)
                    window_outer, window_client = _window_sizes(hwnd)
                    if DEBUG:
                        ex = user32.GetWindowLongPtrW(hwnd, GWL_EXSTYLE)
                        print(
                            f"[debug] visible exstyle=0x{ex & 0xFFFFFFFF:08x} "
                            f"noactivate={bool(ex & WS_EX_NOACTIVATE)} "
                            f"fg={user32.GetForegroundWindow()} prev={previous_foreground}",
                            flush=True,
                        )
                    if previous_foreground and user32.GetForegroundWindow() != previous_foreground:
                        user32.SetForegroundWindow(previous_foreground)
            if trace_at is None:
                if info.exists() and (before is None or info.stat().st_mtime > before):
                    trace_at = info.stat().st_mtime
            if trace_at is not None and visible is not None:
                # 抓帧模式下必须等 2 秒的帧写完，否则会把应用提前杀掉。
                # 只认本次运行写出的 run.json（mtime 晚于本次启动），
                # 上一次运行残留的 run.json 会让这里提前收工。
                ours = frames_run.exists() and frames_run.stat().st_mtime >= started
                if not frame_trace or ours:
                    if ours:
                        time.sleep(0.3)
                    break
            if trace_at is not None and time.time() > trace_at + (20 if frame_trace else 5):
                if frame_trace and not frames_run.exists():
                    print("警告：抓帧没有写出 run.json，报告可能不完整", file=sys.stderr)
                break
            time.sleep(POLL_SECONDS)
    finally:
        process.terminate()
        try:
            process.wait(timeout=10)
        except subprocess.TimeoutExpired:
            process.kill()
        # flutter run 退出后还会冒出新实例；按名字多扫几遍，只杀本次新增的。
        for _attempt in range(3):
            stray = [
                candidate
                for candidate, name in _snapshot()
                if name.lower() == PROCESS_NAME and candidate not in known
            ]
            if not stray:
                break
            for candidate in stray:
                subprocess.run(
                    ["taskkill", "/F", "/PID", str(candidate)], capture_output=True
                )
            time.sleep(1.0)

    if trace_at is None or pid is None:
        raise RuntimeError("没有等到首帧或进程；看 flutter run 的输出")
    if frame_trace and not (
        frames_run.exists() and frames_run.stat().st_mtime >= started
    ):
        raise RuntimeError(
            "抓帧没有写出本次的 run.json（可能被上一次运行的残留或提前杀进程打断）；"
            "这次测量作废，不要拿它当报告"
        )

    report = json.loads(info.read_text(encoding="utf-8"))
    # 事件必须锚在「本次进程创建」之后：用 flutter run 的启动时刻会把上一次样本
    # 还落在窗口内的 startupStarted 也算进来，得到负的「进程创建 → 引擎入口」。
    if created is not None:
        events = _read_events(created, slack=0.5)
    else:
        events = _read_events(started)
    framework = report["timeToFrameworkInitMicros"] / 1000.0
    first_frame = report["timeToFirstFrameMicros"] / 1000.0
    rasterized = report["timeToFirstFrameRasterizedMicros"] / 1000.0

    p2 = events.get("startupStarted")
    if p2 is None:
        raise RuntimeError("日志里没有 startupStarted，无法对齐时钟")
    if created is not None and p2 < created:
        raise RuntimeError(
            "日志里的 startupStarted 早于本次进程创建，事件串到了上一次运行；"
            "这次测量作废"
        )
    if visible is not None and created is not None and visible < created:
        raise RuntimeError("窗口显示早于进程创建，事件串到了上一次运行；这次测量作废")
    p1 = p2 - framework / 1000.0

    return {
        "pid": pid,
        "windowOuter": window_outer,
        "windowClient": window_client,
        "p0ProcessCreated": created,
        "p1EngineEnter": p1,
        "p2Main": p2,
        "p9FirstFrame": p1 + first_frame / 1000.0,
        "p10Rasterized": p1 + rasterized / 1000.0,
        "p11WindowVisible": visible,
        "startupInitialized": events.get("startupInitialized"),
        "appearanceLoaded": events.get("appearanceLoaded"),
        "traceDurationsMs": {
            "frameworkInit": framework,
            "firstFrame": first_frame,
            "rasterized": rasterized,
            "afterFrameworkInit": report["timeAfterFrameworkInitMicros"] / 1000.0,
        },
    }


def durations(sample: dict) -> dict[str, float]:
    def span(start, end):
        if start is None or end is None:
            return None
        return round((end - start) * 1000.0, 1)

    return {
        "processToEngine": span(sample["p0ProcessCreated"], sample["p1EngineEnter"]),
        "engineToMain": span(sample["p1EngineEnter"], sample["p2Main"]),
        "mainToFirstFrame": span(sample["p2Main"], sample["p9FirstFrame"]),
        "firstFrameToRaster": round(
            sample["traceDurationsMs"]["rasterized"]
            - sample["traceDurationsMs"]["firstFrame"],
            1,
        ),
        "rasterToVisible": span(sample["p10Rasterized"], sample["p11WindowVisible"]),
        "processToVisible": span(sample["p0ProcessCreated"], sample["p11WindowVisible"]),
        "mainToInitialized": span(sample["p2Main"], sample["startupInitialized"]),
        "mainToAppearance": span(sample["p2Main"], sample["appearanceLoaded"]),
    }


SEGMENTS = [
    ("processToEngine", "进程创建 → 引擎入口", "#8b8fa3"),
    ("engineToMain", "引擎入口 → main()", "#6a8caf"),
    ("mainToFirstFrame", "main() → 首帧构建", "#c9a227"),
    ("firstFrameToRaster", "首帧构建 → 光栅化", "#c96f2b"),
    ("rasterToVisible", "光栅化 → 窗口显示", "#4f9d69"),
]

TABLE_ROWS = SEGMENTS + [
    ("mainToInitialized", "main() → 两次 await 结束", ""),
    ("mainToAppearance", "main() → 外观就绪", ""),
    ("processToVisible", "进程创建 → 窗口显示（总计）", ""),
]


def _median(values: list[float]) -> float | None:
    values = [v for v in values if v is not None]
    return round(statistics.median(values), 1) if values else None


def _fmt_ms(value: float | None, poll_ms: int) -> str:
    """小于轮询精度的段写成 ≈0，不假装有符号精度。"""
    if value is None:
        return "—"
    if value < -poll_ms:
        return f"异常 {value:.0f} ms"
    if abs(value) < poll_ms:
        return f"≈0（≤{poll_ms} ms）"
    return f"{value:.0f} ms"


def _collect_meta(app_dir: Path, exe: Path, flutter: str, samples: int) -> dict:
    def run(*command: str) -> str | None:
        try:
            result = subprocess.run(
                command,
                cwd=str(app_dir),
                capture_output=True,
                encoding="utf-8",
                errors="replace",
                timeout=20,
            )
        except (OSError, subprocess.TimeoutExpired):
            return None
        return (result.stdout or "").strip()

    commit = run("git", "rev-parse", "--short", "HEAD")
    status = run("git", "status", "--porcelain")
    flutter_version = run(flutter, "--version")
    version_line = flutter_version.splitlines()[0] if flutter_version else "unknown"
    return {
        "collectedAt": datetime.now().astimezone().isoformat(timespec="seconds"),
        "host": socket.gethostname(),
        "os": platform.platform(),
        "cpu": platform.processor() or "unknown",
        "flutter": version_line,
        "commit": commit or "unknown",
        "dirty": bool(status),
        "exe": str(exe.relative_to(app_dir)),
        "mode": "profile",
        "samples": samples,
        "pollMs": int(POLL_SECONDS * 1000),
    }


def _ticks(maximum: float) -> list[tuple[float, float]]:
    step = 100 if maximum <= 1000 else 200
    values = list(range(0, int(maximum) + 1, step))
    return [(value, value / maximum * 100 if maximum else 0) for value in values]


def _post_html(frame: dict) -> str:
    """窗口显示之后的记录：独占一行，挂在启动节点图下面。"""
    duration = float(frame.get("durationMs") or 0)
    captured = frame.get("frames") or 0
    rendered = frame.get("rendered") or 0
    readback = frame.get("readbackMs")
    changes = frame.get("changes") or []
    step = 500 if duration >= 1500 else 250
    ticks = (
        "".join(
            f'<span style="left:{value / duration * 100:.2f}%">{int(value)}</span>'
            for value in range(0, int(duration) + 1, step)
        )
        if duration
        else ""
    )
    marks = "".join(
        f'<div class="mark" style="left:{change["offsetMs"] / duration * 100:.2f}%" '
        f'title="第 {change["frame"]} 帧 {change["offsetMs"]:.0f} ms"></div>'
        for change in changes
        if duration
    )
    items = (
        "".join(
            f'<span class="item"><i style="background:#c0392b"></i>'
            f'{change["offsetMs"]:.0f} ms · {change["ratio"]:.2f}%'
            f'（{change["changedPixels"]} px）</span>'
            for change in changes
        )
        or '<span class="item">整段没有检测到变化</span>'
    )
    readback_text = f" · 单帧回读 {readback:.1f} ms" if isinstance(readback, (int, float)) else ""
    return f"""<h2>首帧之后</h2>
<p class="sub">窗口显示之后连抓 {duration:.0f} ms：抓到 {captured} 帧 / 期间渲染 {rendered} 帧{readback_text}；
判据为单通道差 &gt; 8、变化像素占比 &gt; 0.05%。</p>
<div class="axis">{ticks}</div>
<p class="axis-cap">横轴：首帧之后 0–{duration:.0f} ms；红线 = 检测到变化的时刻</p>
<div class="track post">{marks}</div>
<div class="legend">{items}</div>
<p class="note">帧图与差分图见 <a href="frame-trace.html">frame-trace.html</a>，图片只在 build/，不入库。</p>"""


def _post_markdown(frame: dict) -> str:
    duration = float(frame.get("durationMs") or 0)
    captured = frame.get("frames") or 0
    rendered = frame.get("rendered") or 0
    readback = frame.get("readbackMs")
    changes = frame.get("changes") or []
    lines = [
        "## 首帧之后",
        "",
        f"- 窗口显示之后连抓 {duration:.0f} ms：抓到 {captured} 帧 / 期间渲染 {rendered} 帧"
        + (f"，单帧回读 {readback:.1f} ms" if isinstance(readback, (int, float)) else ""),
        "- 判据：单通道差 > 8、变化像素占比 > 0.05%",
    ]
    if changes:
        for change in changes:
            lines.append(
                f"- 变化：{change['offsetMs']:.0f} ms · {change['ratio']:.2f}%"
                f"（{change['changedPixels']} px，包围盒 {','.join(str(v) for v in change['bbox'])}）"
                if change.get("bbox")
                else f"- 变化：{change['offsetMs']:.0f} ms · {change['ratio']:.2f}%"
                f"（{change['changedPixels']} px）"
            )
    else:
        lines.append("- 变化：整段没有检测到变化")
    lines.append("- 帧图：`frame-trace.html`（图片在 build/，不入库）")
    return "\n".join(lines)


def render_html(payload: dict) -> str:
    samples = payload["samples"]
    meta = payload["meta"]
    poll = meta["pollMs"]
    rows = [(index, durations(sample)) for index, sample in enumerate(samples, 1)]
    totals = [d["processToVisible"] or 0 for _, d in rows]
    maximum = max(totals) if totals else 0

    ticks = "".join(
        f'<span style="left:{left:.2f}%">{int(value)}</span>' for value, left in _ticks(maximum)
    )

    chart = []
    for label, d in rows:
        total = d["processToVisible"] or 0
        blocks = []
        for key, name, color in SEGMENTS:
            value = d[key]
            if not value or value <= 0:
                continue
            width = value / maximum * 100 if maximum else 0
            if width >= 15:
                text = f"{name} {value:.0f} ms"
            elif width >= 6:
                text = f"{value:.0f} ms"
            else:
                text = ""
            blocks.append(
                f'<span class="seg" style="width:{width:.2f}%;background:{color}">{text}</span>'
            )
        legend = "".join(
            f'<span class="item"><i style="background:{color}"></i>{name} '
            f'<b>{_fmt_ms(d[key], poll)}</b></span>'
            for key, name, color in SEGMENTS
            if d[key]
        )
        chart.append(
            f'<div class="sample"><div class="head">第 {label} 次'
            f'<span>{total:.0f} ms</span></div>'
            f'<div class="track">{"".join(blocks)}</div>'
            f'<div class="legend">{legend}</div></div>'
        )

    header = "".join(f"<th>第 {label} 次</th>" for label, _ in rows) + "<th>中位</th>"
    body = ""
    for key, name, _color in TABLE_ROWS:
        cells = "".join(f"<td>{_fmt_ms(d[key], poll)}</td>" for _, d in rows)
        median = payload["median"][key]
        body += f"<tr><td>{name}</td>{cells}<td>{_fmt_ms(median, poll)}</td></tr>"

    frame = payload.get("frameTrace")
    post = _post_html(frame) if frame else ""

    return f"""<!doctype html>
<html lang="zh"><meta charset="utf-8">
<title>启动报告</title>
<style>
body{{font:14px/1.65 system-ui,"Segoe UI",sans-serif;margin:32px auto;max-width:1080px;color:#1d1f24;background:#fbfbfc}}
h1{{font-size:22px;margin:0 0 2px}} .sub{{color:#666;margin:0 0 18px}}
.meta{{display:grid;grid-template-columns:auto 1fr auto 1fr;gap:4px 12px;background:#fff;border:1px solid #e6e8ec;border-radius:8px;padding:12px 16px;margin-bottom:26px}}
.meta b{{color:#555;font-weight:600}} .meta span{{color:#222}}
h2{{font-size:15px;margin:26px 0 10px}}
.sample{{margin-bottom:18px}}
.head{{display:flex;justify-content:space-between;font-size:12px;color:#555;margin-bottom:4px}}
.head span{{font-weight:600;color:#111}}
.track{{display:flex;height:30px;border-radius:4px;overflow:hidden;background:#eef0f3}}
.track.post{{position:relative;display:block;overflow:visible;background:#f4f5f7}}
.track.post .mark{{position:absolute;top:0;width:2px;height:30px;background:#c0392b}}
.seg{{display:flex;align-items:center;justify-content:center;color:#fff;font-size:11px;font-weight:600;white-space:nowrap;overflow:hidden}}
.legend{{display:flex;flex-wrap:wrap;gap:4px 16px;margin-top:5px;font-size:12px;color:#444}}
.legend .item{{white-space:nowrap}} .legend i{{display:inline-block;width:9px;height:9px;border-radius:2px;margin-right:5px}}
.axis{{position:relative;height:20px;margin:2px 0 2px 0;border-bottom:1px solid #d8dbe0}}
.axis span{{position:absolute;transform:translateX(-50%);font-size:11px;color:#666}}
.axis-cap{{font-size:12px;color:#666;margin:0 0 14px}}
table{{border-collapse:collapse;background:#fff;margin-top:8px;width:100%}}
th,td{{border:1px solid #e6e8ec;padding:7px 12px;text-align:right;font-variant-numeric:tabular-nums}}
th:first-child,td:first-child{{text-align:left}}
tr:last-child td{{font-weight:600}}
.note{{color:#666;font-size:12px;margin-top:18px}}
</style>
<h1>启动报告</h1>
<p class="sub">双击图标到窗口显示。横轴从进程创建开始，单位毫秒；每段直接标出耗时，不需要悬停。</p>
<div class="meta">
  <b>采集时间</b><span>{meta["collectedAt"]}</span>
  <b>机器</b><span>{meta["host"]} · {meta["cpu"]}</span>
  <b>系统</b><span>{meta["os"]}</span>
  <b>Flutter</b><span>{meta["flutter"]}</span>
  <b>仓库</b><span>{meta["commit"]}{"（有未提交改动）" if meta["dirty"] else ""}</span>
  <b>构建</b><span>{meta["mode"]} · {meta["exe"]}</span>
  <b>样本</b><span>{meta["samples"]} 次 · 窗口轮询 {meta["pollMs"]} ms</span>
</div>
<div class="axis">{ticks}</div>
<p class="axis-cap">横轴：0 = 进程创建，右端 = 窗口显示（毫秒）</p>
{"".join(chart)}
{post}
<h2>明细</h2>
<table><tr><th>阶段</th>{header}</tr>{body}</table>
<p class="note">「引擎入口」由日志 startupStarted 减去框架初始化耗时反推，误差在毫秒级；DLL 加载没有单独标记，含在「进程创建 → 引擎入口」里；「光栅化 → 窗口显示」小于轮询间隔（{meta["pollMs"]} ms）的一律记为 ≈0，不写负数。</p>
</html>"""


def render_markdown(payload: dict) -> str:
    meta = payload["meta"]
    poll = meta["pollMs"]
    rows = [(index, durations(sample)) for index, sample in enumerate(payload["samples"], 1)]
    header = "| 阶段 | " + " | ".join(f"第 {label} 次" for label, _ in rows) + " | 中位 |"
    divider = "|---|" + "---|" * (len(rows) + 1)
    body = []
    for key, name, _ in TABLE_ROWS:
        cells = " | ".join(_fmt_ms(d[key], poll) for _, d in rows)
        median = payload["median"][key]
        body.append(f"| {name} | {cells} | {_fmt_ms(median, poll)} |")
    frame = payload.get("frameTrace")
    post = _post_markdown(frame) + "\n" if frame else ""
    return f"""# 启动报告

- 采集时间：{meta["collectedAt"]}
- 机器：{meta["host"]} · {meta["cpu"]}
- 系统：{meta["os"]}
- Flutter：{meta["flutter"]}
- 仓库：{meta["commit"]}{"（有未提交改动）" if meta["dirty"] else ""}
- 构建：{meta["mode"]} · `{meta["exe"]}`
- 样本：{meta["samples"]} 次 · 窗口轮询 {meta["pollMs"]} ms

{header}
{divider}
{chr(10).join(body)}

{post}
「引擎入口」由日志 `startupStarted` 减去框架初始化耗时反推；DLL 加载没有单独标记，含在「进程创建 → 引擎入口」里；「光栅化 → 窗口显示」小于轮询间隔（{meta["pollMs"]} ms）的一律记为 ≈0。
"""


def _render_frame_trace(app_dir: Path, out_dir: Path) -> None:
    dart = shutil.which("dart")
    if dart is None:
        flutter = os.environ.get("FLUTTER_BIN")
        if flutter:
            candidate = Path(flutter).parent / ("dart.bat" if os.name == "nt" else "dart")
            if candidate.exists():
                dart = str(candidate)
    if dart is None:
        print("找不到 dart，跳过逐帧报告", file=sys.stderr)
        return
    command = [
        dart,
        "run",
        "tool/frame_trace_report.dart",
        "--dir",
        "build/frame-trace/latest",
        "--docs",
        str(out_dir),
        "--startup-latest",
        str(out_dir / "startup-latest.json"),
    ]
    result = subprocess.run(
        command,
        cwd=str(app_dir),
        capture_output=True,
        encoding="utf-8",
        errors="replace",
        timeout=300,
    )
    text = (result.stdout or "").strip() or (result.stderr or "").strip()
    if text:
        print(text, flush=True)
    if result.returncode != 0:
        raise RuntimeError(
            f"逐帧报告生成失败，退出码 {result.returncode}：{text or '无输出'}"
        )


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--samples", type=int, default=5)
    parser.add_argument("--exe", default="build/windows/x64/runner/Profile/oasx.exe")
    parser.add_argument("--out", default=None, help="默认写到仓库的 docs/assets/performance")
    parser.add_argument("--timeout", type=float, default=120.0)
    parser.add_argument("--open", action="store_true")
    parser.add_argument("--debug", action="store_true")
    parser.add_argument(
        "--frame-trace",
        action="store_true",
        help="首帧后连抓 2 秒帧，生成差分与逐帧报告（图片不入库）",
    )
    args = parser.parse_args()

    if args.samples < 3:
        print(
            "警告：样本少于 3 次会覆盖入库报告，启动预算守卫要求 ≥3；"
            "单样本只适合本机调试",
            file=sys.stderr,
        )

    global DEBUG
    DEBUG = args.debug

    if sys.platform != "win32":
        raise SystemExit("startup_probe 目前只支持 Windows；其它平台需要自己的进程/窗口 API")

    app_dir = Path(__file__).resolve().parent.parent
    exe = (app_dir / args.exe).resolve()
    flutter = os.environ.get("FLUTTER_BIN") or shutil.which("flutter") or "flutter"
    info = app_dir / "build" / "start_up_info.json"

    if not exe.exists():
        raise SystemExit(f"找不到 {exe}，先跑 flutter build windows --profile")

    samples = []
    for index in range(args.samples):
        print(f"sample {index + 1}/{args.samples} ...", flush=True)
        samples.append(
            run_once(flutter, app_dir, exe, info, args.timeout, args.frame_trace)
        )

    payload = {
        "kind": "startup-probe",
        "meta": _collect_meta(app_dir, exe, flutter, args.samples),
        "samples": samples,
        "median": {
            key: _median([durations(s)[key] for s in samples]) for key, _, _ in TABLE_ROWS
        },
    }

    out_dir = (
        (app_dir / args.out).resolve()
        if args.out
        else app_dir.parent / "docs" / "assets" / "performance"
    )
    out_dir.mkdir(parents=True, exist_ok=True)
    # 先落 JSON：逐帧报告要读这一次的启动中位。
    (out_dir / "startup-latest.json").write_text(
        json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8"
    )

    if args.frame_trace:
        _render_frame_trace(app_dir, out_dir)
        summary_path = app_dir / "build" / "frame-trace" / "latest" / "summary.json"
        if summary_path.exists():
            payload["frameTrace"] = json.loads(summary_path.read_text(encoding="utf-8"))

    (out_dir / "startup-latest.json").write_text(
        json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    (out_dir / "startup-report.html").write_text(render_html(payload), encoding="utf-8")
    (out_dir / "startup.md").write_text(render_markdown(payload), encoding="utf-8")

    print(f"{'stage':<28}{'median':>10}")
    for key, _name, _color in TABLE_ROWS:
        value = payload["median"][key]
        print(f"{key:<28}{('—' if value is None else f'{value:.1f} ms'):>10}")
    print(f"\nhtml: {out_dir / 'startup-report.html'}")
    if args.open:
        os.startfile(out_dir / "startup-report.html")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
