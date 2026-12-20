# Windows startup responsiveness

Date: 2026-12-18, updated 2026-12-20. Platform: Windows 11. Flutter 3.50.1 / Dart 3.14.0.

## 2026-12-20: premium shader stall — investigation and library upgrade

Full step-by-step record: `docs/openspec/changes/app-start/design.md` §1.5.

1. **Symptom.** After PR #11 forced `GlassWarmUpMode.always` on Windows, the user saw several seconds of unresponsive input right after launch. Measuring only `initializeLiquidGlass()` (2–3 ms await) was misleading: it measures asset loading, not compilation.
2. **Probes.** Frame timings (`addTimingsCallback`, slow frame ≥16 ms), event-loop drift (50 ms timer, >100 ms), global pointer events (`pointerRouter`).
   - release + `always`: single slow first frame (raster 155–255 ms), no >16 ms frames in the next 8 s, no >100 ms timer drift, real mouse clicks reached `pointerDown` in ~35 ms. Startup itself was fine.
   - debug + `always`: first-frame rasterization took **9.2–9.8 s** (`build=0 raster≈9.6s`), `auto` ~330 ms. Windows shows the window only after first-frame rasterization, so nothing was clickable for seconds.
3. **First fix, incomplete.** Moved `initializeLiquidGlass()` on Windows to after the first frame (`main.dart`, `addPostFrameCallback`). Debug first frame dropped to 33–51 ms, window appeared in ~1.2 s. But a cold-process integration test (`启动后立即点击导航`) still failed to show the menu within 10 s: the first `toImage` of a premium glass widget took 12.2–14.1 s in debug and ~13.1 s in profile; the second call took 8 ms. The stall had only moved from startup to the first premium render.
4. **Control.** `GlassQuality.standard` (`LightweightLiquidGlass`) rendered its first `toImage` in 25 ms. The cost was specific to the premium multi-pass shaders on Windows Impeller/ANGLE.
5. **Upstream and library.** `flutter/flutter#193048` (open, P2): on Windows `FragmentProgram.fromAsset` returns after asset parsing; actual compile/link happens later on the raster thread and stalls frames; shaders combining `sampler2D` with early returns are slow on ANGLE, and the suggested workaround is single-exit `main()`. `liquid_glass_widgets` 1.17.4 made all 5 fragment shaders single-exit; 1.30.0 shrank the geometry shader (2.29 MB → 67 KB) and switched to lazy compile with a semi-transparent fallback. Engine-side disk cache PR `flutter/flutter#193419` (ANGLE `EGL_ANDROID_blob_cache`, `%LOCALAPPDATA%\<Company>\<Product>\flutter_program_cache`) is still open/unmerged; companion PR `#193066` was closed unmerged. Flutter 3.50.1 does not include either.
6. **Upgrade.** `app/pubspec.yaml`: `liquid_glass_widgets: 1.16.1` → `^1.31.0` (resolved 1.31.0).
   - debug first premium `toImage`: 12–14 s → **4.3–4.9 s**;
   - cold-process startup click test: failed (10 s timeout) on 1.16.1, passes on 1.31.0 (`startup→menu 1427 ms`, tapping Settings → Appearance reaches `/settings/appearanceview` immediately);
   - release launch log: `startupStarted → windowReady 252 ms → firstFrame 2 ms → liquidGlassReady 5 ms → appearanceLoaded`; startup is not stalled.
   - The fallback does not cover the compile: `fromAsset` resolves quickly on Windows, so the fallback window is short and the real compile happens afterwards. Entering a premium page for the first time in a process still costs ~4 s on Windows (debug).
7. **Current policy.**
   - `liquidGlassWarmUpMode`: `always` only on Android/iOS/macOS with shader filter support; Windows/Linux use `auto` (no forced premium preload). On Windows `initializeLiquidGlass()` still runs in a post-frame callback; other platforms keep the pre-`runApp` await.
   - New appearance setting「玻璃渲染」(`GlassRenderMode.auto` / `premium` / `standard`, default `auto`): persisted in `AppSettings`, applied via `glassQualityProvider` after storage restore; `auto` = premium on mobile, standard on Windows/Linux. `LiquidSurface` and the home showcase follow it. So Windows defaults to standard (no first-use stall) and users can opt into「最高」knowing the compile cost.
   - Window and tray behavior is unchanged: opaque mist background, native runner shows the window on the first Flutter frame.

Instrumentation kept in the code: `startupStarted`, `windowReady`, `liquidGlassReady`, `firstFrame`, `appearanceLoaded` log events (used by `tool/startup_probe.py`).

Instrumentation check (`configureDesktopWindow()` ~241 ms in profile vs `initializeLiquidGlass()` 2–3 ms; `Future.wait` parallel only saved ~6.7 ms, not adopted; details in `docs/openspec/changes/app-start/design.md` §1.4).

## 2026-12-20: gate 端最高档位预热

- **用户报告**：Windows 选「最高」后冷启动会卡约 30 秒（比本文上面 debug 的 4–5 秒更长；尚未在同一台机器上复测）。
- **方案**：`/gate` 判定后、导航前，在右下角挂一张真实 `LiquidSurface` 提示卡；先让卡片以 fallback 上屏，再 `warmUpPremiumLiquidGlass()` + `toImage()` 等首帧光栅化。首帧不包含玻璃，窗口仍立即出现；编译发生在启动壳上，不再落在首页首帧。
- **只对谁生效**：Windows / Linux、shader filter 可用、持久化档位为「最高」。`standard`、移动端、Web 不等待。
- **为什么没有百分比**：raster 线程被 shader 编译占住，所有帧（包括 spinner / 进度条）都会停；卡片只显示固定文案「正在编译液态玻璃…」，不做假进度。卡片本身可见的是 `LiquidSurface` 的加载态，真实玻璃那一帧就是编译帧。
- **恢复路径**：90 秒超时后记录 `glassWarmUpFinished | reason=timeout` 并继续导航，不把用户锁在 `/gate`。正常完成记录 `glassWarmUpFinished | reason=<ms>ms`；开始记录 `glassWarmUpStarted`。
- **覆盖范围**：提示卡只触发 geometry + render 两个 shader；首页的 tab bar / segmented control / slider 等若使用别的 shader，仍可能有首次小卡。

**本轮验证（2026-12-20）**：

- `cd app && flutter test integration_test/gate_warmup_windows_test.dart -d windows`：通过 1 项，真实 Impeller + fake store/router。多轮输出 `glassWarmUpFinished: 4019ms / 4141ms / 5056ms`，`/gate → /login` 总 4589–5889ms；路由在预热完成后才切换。
- 真实应用冷启动（`integration_test/liquid_glass_windows_test.dart` 的“启动后立即点击导航按钮”）**尝试后失败**：本次定位为**工作树的低完整性（Low integrity）**，不是数据库损坏或 ACL 只读。`.agents` 工作树及 `build/` 产物带 Low mandatory label，从该目录启动的 `oasx.exe` 进程完整性级别为 4096（Low）；Windows 的强制完整性控制拒绝 Low 进程写 `%APPDATA%` 与 `%TEMP%`，于是 SQLite 报 `SqliteException(8): attempt to write a readonly database`、`shared_preferences.json` 报 `Access is denied (errno 5)`，连 `app-logs` 也写不出来。把同一 Debug 构建复制到 `D:\Project\OASX-run-debug` 后，`whoami` 探针的完整性级别为 Medium，启动进入 `/login` 正常。该失败与预热改动无关，但“带真实设置冷启动”仍未验证。
- 用户报告的 30 秒未复现；本次探针 4.0–5.1 秒。不同机器 / GPU 的编译差异很大，90 秒上限保留。

### 2026-12-21: 工作区 Low 完整性标签导致存储失败

- **现象**：从 `.agents/worktrees/.../app/build/windows/x64/runner` 启动 `oasx.exe`，根门显示 `/storage-error`；控制台同时出现 `SqliteException(8) ... attempt to write a readonly database`（`DELETE FROM "kv"`）和 `PathAccessException ... shared_preferences.json Access is denied (errno 5)`。
- **根因**：Windows 的强制完整性控制，不是数据库只读属性、ACL 或多实例锁。DSH 的工作区根 `D:\Project\OASX` 带可继承的 Low mandatory label（`(OI)(CI)(NW)`）；`.agents` 和 `build/` 都继承它，所以从该树启动的 `oasx.exe` 即使由普通 Medium shell 拉起，进程也以 Low 完整性启动。Low 进程不能写 Medium 的 `%APPDATA%` / `%TEMP%`，SQLite 因此以只读方式打开，`shared_preferences` 与 `app-logs` 写入被拒绝。
- **证据**：
  - `icacls D:\Project\OASX` 末尾为 `Mandatory Label\Low Mandatory Level:(OI)(CI)(NW)`；`icacls D:\Project\OASX\.agents` 为同一标签的继承项 `(I)(OI)(CI)(NW)`；`D:\Project\OASX-background` 没有该标签。
  - 把 `whoami.exe` 复制到 `.agents/.../runner/Debug` 执行 `whoami /groups`，显示 `Mandatory Label\Low Mandatory Level ... S-1-16-4096`；复制到 `D:\Project\OASX-background\...\runner\Debug` 显示 Medium（`S-1-16-8192`）。
  - 上述目录启动的进程完整性级别分别为 4096（Low）和 8192（Medium）；ACL 是 `neptine:(F)`，文件 `IsReadOnly=False`，普通 PowerShell 可写同一批文件，排除 ACL / 只读属性。
  - 关闭所有旧实例后仍复现，排除 SQLite 文件锁；复制构建到普通目录后不再复现。
- **可运行做法**：把整个 `runner/Debug`（或 `Release`）目录复制到普通路径再启动，例如：
  ```powershell
  robocopy app\build\windows\x64\runner\Debug D:\Project\OASX-run-debug /E
  D:\Project\OASX-run-debug\oasx.exe
  ```
  已在 `D:\Project\OASX-run-debug` 验证：Medium 完整性，日志出现 `startupDecided | path=/login`，不再进入 `/storage-error`。
- **不推荐**直接对工作区递归 `icacls /setintegritylevel Medium`：Low 标签是 DSH Windows 沙箱的写边界（Low 子进程靠它才能写工作区），改掉会破坏隔离，而且后续构建仍可能再被标回 Low；复制到普通目录或从非沙箱工作区构建是影响面最小的做法。

**Windows 真实设置冷启动未运行**。需要先在设置里选「最高」，冷启动后观察启动壳右下角提示与进入首页的时间；日志里的 `glassWarmUpFinished` 给出真实编译耗时。当时设备列表（2026-12-20 UTC+08）：

```text
$ flutter devices
Found 4 connected devices:
  SM G9900 (mobile) • 127.0.0.1:16384 • android-x64    • Android 15 (API 35)
  Windows (desktop) • windows         • windows-x64    • Microsoft Windows [Version 10.0.26300.10251]
  Chrome (web)      • chrome          • web-javascript • Google Chrome 159.0.8154.108
  Edge (web)        • edge            • web-javascript • Microsoft Edge 159.0.4402.55
```

## Automated coverage

- `cd app && flutter test test/platform/desktop_startup_test.dart`
- `cd app && flutter test test/ui/common/surfaces/liquid_surface_test.dart`
- `cd app && flutter test test/themes/appearance_state_test.dart`
- `cd app && flutter test integration_test/gate_warmup_windows_test.dart -d windows`
  (真实 Windows Impeller；验证 `/gate` 的 premium 预热在进入目标前完成)
- `cd app && flutter test integration_test/liquid_glass_windows_test.dart -d windows`
  (needs a real Windows Impeller engine; the startup-click case must run first, because compiling premium once warms the shaders for the whole process)

`flutter build windows --no-pub` succeeded. I launched the resulting `app/build/windows/x64/runner/Release/oasx.exe`, confirmed it rendered the opaque app screen, and clicked the bottom-left settings button. The settings navigation appeared immediately.

`cd app && flutter test` passed 390 tests. `cd app && dart run tool/check_store_boundary.dart`, `flutter test test/arch`, and `dart format --output=none --set-exit-if-changed ...` also passed. Targeted analysis reported no issues. Full `flutter analyze` reported nine pre-existing infos in other files.
