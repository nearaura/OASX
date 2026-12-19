# Windows startup responsiveness

Date: 2026-12-18. Platform: Windows 11. Flutter 3.50.1 / Dart 3.14.0.

Windows renders liquid glass at standard quality, so startup uses the library's automatic shader warm-up policy and skips unused premium shaders. The window uses an opaque mist background and is shown by the native runner on Flutter's first frame, after startup initialization has completed.

Automated regression coverage:

- `cd app && flutter test test/platform/desktop_startup_test.dart`
- `cd app && flutter test test/ui/common/surfaces/liquid_surface_test.dart`

`flutter build windows --no-pub` succeeded. I launched the resulting `app/build/windows/x64/runner/Release/oasx.exe`, confirmed it rendered the opaque app screen, and clicked the bottom-left settings button. The settings navigation appeared immediately.

`cd app && flutter test` passed 390 tests. `cd app && dart run tool/check_store_boundary.dart`, `flutter test test/arch`, and `dart format --output=none --set-exit-if-changed lib/platform/desktop/desktop_host.dart lib/ui/common/surfaces/liquid_surface.dart test/platform/desktop_startup_test.dart test/ui/common/surfaces/liquid_surface_test.dart` also passed. Targeted analysis reported no issues. Full `flutter analyze` reported nine pre-existing infos in other files.
