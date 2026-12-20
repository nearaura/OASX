// ignore_for_file: depend_on_referenced_packages
import 'package:flutter/widgets.dart';
import 'package:flutter_driver/driver_extension.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart' show Theme;
import 'package:oasx/app.dart';
import 'package:oasx/dev/frame_trace.dart';
import 'package:oasx/logs/app_log.dart';
import 'package:oasx/platform/desktop/desktop_host.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/themes/legacy_preferences.dart';
import 'package:oasx/themes/theme_migration.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 驱动扩展只在显式要求时启用：profile 下重复注册 ext.flutter.exit 会直接抛 异常，并且 --trace-startup 永远等不到首帧。需要时用 --dart-define=OASX_DRIVER=true 打开。 见 docs/architecture.md
  if (const bool.fromEnvironment('OASX_DRIVER')) {
    enableFlutterDriverExtension();
  }
  final log = AppLog()..installErrorHandlers();
  log.record(AppEvent.startupStarted);
  await configureDesktopWindow();
  await initializeLiquidGlass();
  log.record(AppEvent.startupInitialized);
  Widget app = LiquidGlassWidgets.wrap(
    brightnessResolver: Theme.maybeBrightnessOf,
    child: ProviderScope(
      overrides: [
        appLogProvider.overrideWithValue(log),
        storageMigrationProvider.overrideWithValue((store) async {
          await migrateLegacyPreferences(store);
          await migrateThemeFolders();
        }),
      ],
      child: const OasxApp(),
    ),
  );
  // 逐帧留图：只在这个开关下多包一层，平时渲染树与原来完全一致。 见 docs/architecture.md
  if (frameTraceEnabled) {
    FrameTrace.install();
    app = RepaintBoundary(key: FrameTrace.boundaryKey, child: app);
  }
  runApp(app);
}
