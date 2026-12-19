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

## Automated coverage

- `cd app && flutter test test/platform/desktop_startup_test.dart`
- `cd app && flutter test test/ui/common/surfaces/liquid_surface_test.dart`
- `cd app && flutter test test/themes/appearance_state_test.dart`
- `cd app && flutter test integration_test/liquid_glass_windows_test.dart -d windows`
  (needs a real Windows Impeller engine; the startup-click case must run first, because compiling premium once warms the shaders for the whole process)

`flutter build windows --no-pub` succeeded. I launched the resulting `app/build/windows/x64/runner/Release/oasx.exe`, confirmed it rendered the opaque app screen, and clicked the bottom-left settings button. The settings navigation appeared immediately.

`cd app && flutter test` passed 390 tests. `cd app && dart run tool/check_store_boundary.dart`, `flutter test test/arch`, and `dart format --output=none --set-exit-if-changed ...` also passed. Targeted analysis reported no issues. Full `flutter analyze` reported nine pre-existing infos in other files.
