// ignore_for_file: depend_on_referenced_packages
import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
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
  // 驱动扩展只在显式要求时启用：profile 下重复注册 ext.flutter.exit 会直接抛
  // 异常，并且 --trace-startup 永远等不到首帧。需要时用
  // --dart-define=OASX_DRIVER=true 打开。
  if (const bool.fromEnvironment('OASX_DRIVER')) {
    enableFlutterDriverExtension();
  }
  final log = AppLog()..installErrorHandlers();
  log.record(AppEvent.startupStarted);
  await configureDesktopWindow();
  log.record(AppEvent.windowReady);
  // Windows 的首帧前不等待液态玻璃初始化：premium 着色器在 Windows 上首次编译
  // 需要数秒（flutter#193048），预热已改为平台策略（Windows auto，不强制预加载），
  // 这里再把它挪到首帧后，保证启动窗口不被挡。其余平台维持 runApp 前预热，
  // 移动端首帧可能直接带玻璃控件，不能推迟。
  final deferGlassWarmUp = defaultTargetPlatform == TargetPlatform.windows;
  if (!deferGlassWarmUp) {
    await initializeLiquidGlass();
    log.record(AppEvent.liquidGlassReady);
  }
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
  // 逐帧留图：只在这个开关下多包一层，平时渲染树与原来完全一致。
  if (frameTraceEnabled) {
    FrameTrace.install();
    app = RepaintBoundary(key: FrameTrace.boundaryKey, child: app);
  }
  runApp(app);
  WidgetsBinding.instance.addPostFrameCallback((_) {
    log.record(AppEvent.firstFrame);
    if (deferGlassWarmUp) {
      unawaited(
        initializeLiquidGlass().then((_) {
          log.record(AppEvent.liquidGlassReady);
        }),
      );
    }
  });
}
