import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/l10n/base_messages.dart';
import 'package:oasx/state/common/modal_overlay_state.dart';
import 'package:oasx/state/notifications/notifications_state.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/state/update/app_update_state.dart';
import 'package:oasx/ui/skeleton/app_update_host.dart';
import 'package:oasx/ui/themes/app_theme.dart';
import 'package:oasx/ui/update/app_update_sheet.dart';
import 'package:oasx/update/app_version.dart';
import 'package:oasx/update/update_preferences.dart';

import '../../support/settings_test_support.dart';
import '../../support/update_test_support.dart';
import '../../support/update_ui_test_support.dart';

final _zh = baseMessages[const Locale('zh', 'CN')]!;
final _currentVersion = AppVersion.tryParse('1.1.0+1')!;

// 与 AppUpdateHost.initState 的自动检查延迟保持一致。
const _autoCheckDelay = Duration(seconds: 2);

class _FakeNotifications extends NotificationsController {
  _FakeNotifications(this.initial);

  final NotificationsState initial;

  @override
  Future<NotificationsState> build() async => initial;
}

class _AlwaysOverlay extends ModalOverlay {
  @override
  bool build() => true;
}

AppUpdateState _state() => AppUpdateState(
  currentVersion: _currentVersion,
  checkable: true,
  target: testTarget,
  preferences: const AppUpdatePreferences(),
);

Future<TestAppUpdateController> _pumpHost(
  WidgetTester tester, {
  bool menuOpen = false,
  bool overlay = false,
  bool textField = false,
  bool autoCheckAvailable = true,
}) async {
  tester.view.physicalSize = const Size(1000, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final controller = TestAppUpdateController(
    _state(),
    autoCheckAvailable: autoCheckAvailable,
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appUpdateProvider.overrideWith(() => controller),
        settingsProvider.overrideWith(TestSettingsController.new),
        notificationsProvider.overrideWith(
          () => _FakeNotifications(const NotificationsState()),
        ),
        if (overlay) modalOverlayProvider.overrideWith(_AlwaysOverlay.new),
      ],
      child: MaterialApp(
        theme: buildLightTheme(),
        home: AppUpdateHost(
          menuOpen: menuOpen,
          child: Scaffold(
            body: Center(
              child: textField ? const TextField() : const Text('page'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return controller;
}

Future<void> _waitForAutoCheck(WidgetTester tester) async {
  await tester.pump(_autoCheckDelay);
  await tester.pump();
}

void main() {
  testWidgets('页面安静时自动检查后打开更新面板', (tester) async {
    final controller = await _pumpHost(tester);
    await _waitForAutoCheck(tester);
    expect(controller.autoCheckCalls, 1);
    expect(find.byType(AppUpdateSheet), findsOneWidget);
    await tester.pumpAndSettle();
    await tester.tap(find.text(_zh['updateLater']!));
    await tester.pumpAndSettle();
    expect(find.byType(AppUpdateSheet), findsNothing);
  });

  testWidgets('菜单打开时自动检查仍执行但面板不弹出', (tester) async {
    final controller = await _pumpHost(tester, menuOpen: true);
    await _waitForAutoCheck(tester);
    expect(controller.autoCheckCalls, 1);
    expect(find.byType(AppUpdateSheet), findsNothing);
  });

  testWidgets('已有模态浮层时面板不弹出', (tester) async {
    final controller = await _pumpHost(tester, overlay: true);
    await _waitForAutoCheck(tester);
    expect(controller.autoCheckCalls, 1);
    expect(find.byType(AppUpdateSheet), findsNothing);
  });

  testWidgets('输入框聚焦时面板不弹出', (tester) async {
    final controller = await _pumpHost(tester, textField: true);
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await _waitForAutoCheck(tester);
    expect(controller.autoCheckCalls, 1);
    expect(find.byType(AppUpdateSheet), findsNothing);
  });

  testWidgets('没有自动检查结果时不打开面板', (tester) async {
    final controller = await _pumpHost(tester, autoCheckAvailable: false);
    await _waitForAutoCheck(tester);
    expect(controller.autoCheckCalls, 1);
    expect(find.byType(AppUpdateSheet), findsNothing);
  });
}
