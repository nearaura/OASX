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
import 'package:oasx/platform/update/host_update_platform.dart';
import 'package:oasx/state/notifications/update_notice_port.dart';
import 'package:oasx/state/update/app_update_state.dart';
import 'package:oasx/state/update/update_notice_state.dart';
import 'package:oasx/state/update/update_sheet_presenter.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/themes/legacy_preferences.dart';
import 'package:oasx/themes/theme_migration.dart';
import 'package:oasx/ui/common/component/third_party_licenses.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';
import 'package:oasx/ui/update/app_update_sheet.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 第三方声明登记一次即可：`showLicensePage` 靠它列出迁入代码与字体。 见 docs/openspec/changes/component-system/design.md
  registerThirdPartyLicenses();
  // 驱动扩展只在显式要求时启用：profile 下重复注册 ext.flutter.exit 会直接抛 异常，并且 --trace-startup 永远等不到首帧。需要时用 --dart-define=OASX_DRIVER=true 打开。 见 docs/architecture.md
  if (const bool.fromEnvironment('OASX_DRIVER')) {
    enableFlutterDriverExtension();
  }
  final log = AppLog()..installErrorHandlers();
  log.record(AppEvent.startupStarted);
  await configureDesktopWindow();
  log.record(AppEvent.windowReady);
  // Windows 首帧前不等待液态玻璃初始化：premium 着色器首次编译需数秒，预热已改为平台策略并挪到首帧后；其余平台仍在 runApp 前预热。 见 docs/openspec/changes/theme/code-structure.md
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
        appUpdatePlatformProvider.overrideWith(
          (ref) => createHostUpdatePlatform(),
        ),
        updateNoticePortProvider.overrideWith(
          (ref) => NotificationUpdateNoticePort(ref),
        ),
        appUpdateSheetPresenterProvider.overrideWithValue(showAppUpdateSheet),
      ],
      child: const OasxApp(),
    ),
  );
  // 逐帧留图：只在这个开关下多包一层，平时渲染树与原来完全一致。 见 docs/architecture.md
  if (frameTraceEnabled) {
    FrameTrace.install();
    app = RepaintBoundary(key: FrameTrace.boundaryKey, child: app);
  }
  runApp(app); // ignore: riverpod_lint/missing_provider_scope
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
