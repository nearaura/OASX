import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oas_platform/oas_platform.dart';
import 'package:oasx/logs/app_log.dart';
import 'package:oasx/logs/native_log_files.dart'
    if (dart.library.js_interop) 'package:oasx/logs/web_log_files.dart';
import 'package:oasx/ui/settings/autostart_state.dart';
import 'package:oasx/ui/settings/settings_view.dart';
import 'package:oasx/ui/settings/settings_widgets.dart';
import 'package:oasx/ui/themes/app_theme.dart';

import '../../store/support/storage_test_support.dart';

final class _FakeAutostart implements AutostartClient {
  _FakeAutostart({
    this.support = AutostartSupport.supported,
    this.enabled = false,
    this.failWrites = false,
  });

  final AutostartSupport support;
  bool enabled;
  bool failWrites;

  @override
  Future<AutostartStatus> read() async =>
      AutostartStatus(support: support, enabled: enabled);

  @override
  Future<AutostartStatus> setEnabled(bool value) async {
    if (failWrites) throw const AutostartError('fixture');
    enabled = value;
    return AutostartStatus(support: support, enabled: enabled);
  }
}

class _NoLogFiles extends AppLogFiles {
  @override
  Future<LogFile?> read() async => null;
}

Future<void> _pumpSettings(WidgetTester tester, _FakeAutostart fake) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.windows;
  addTearDown(() => debugDefaultTargetPlatformOverride = null);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(800, 2400);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...storageOverrides(),
        appLogProvider.overrideWithValue(AppLog(files: _NoLogFiles())),
        autostartClientProvider.overrideWithValue(fake),
      ],
      child: MaterialApp(
        theme: buildLightTheme(),
        home: const Scaffold(body: SettingsView()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

SettingsSwitchTile _autostartTile(WidgetTester tester) =>
    tester.widget<SettingsSwitchTile>(
      find.ancestor(
        of: find.text('开机时自动启动 OASX'),
        matching: find.byType(SettingsSwitchTile),
      ),
    );

void main() {
  testWidgets('打开开关后写入系统并显示已启用', (tester) async {
    final fake = _FakeAutostart();

    await _pumpSettings(tester, fake);
    expect(_autostartTile(tester).value, isFalse);

    await tester.tap(find.text('开机时自动启动 OASX'));
    await tester.pumpAndSettle();

    expect(fake.enabled, isTrue);
    expect(_autostartTile(tester).value, isTrue);
  });

  testWidgets('关闭开关后系统启动项被移除', (tester) async {
    final fake = _FakeAutostart(enabled: true);

    await _pumpSettings(tester, fake);
    expect(_autostartTile(tester).value, isTrue);

    await tester.tap(find.text('开机时自动启动 OASX'));
    await tester.pumpAndSettle();

    expect(fake.enabled, isFalse);
    expect(_autostartTile(tester).value, isFalse);
  });

  testWidgets('写入失败时提示并保持原状态', (tester) async {
    final fake = _FakeAutostart(failWrites: true);

    await _pumpSettings(tester, fake);
    await tester.tap(find.text('开机时自动启动 OASX'));
    await tester.pumpAndSettle();

    expect(find.text('设置开机启动失败，请重试'), findsOneWidget);
    expect(fake.enabled, isFalse);
    expect(_autostartTile(tester).value, isFalse);
  });

  testWidgets('Store 打包版本不能操作开关', (tester) async {
    await _pumpSettings(
      tester,
      _FakeAutostart(support: AutostartSupport.packaged),
    );

    expect(find.text('Microsoft Store 安装版本暂不支持在应用内设置开机启动。'), findsOneWidget);
    expect(_autostartTile(tester).onChanged, isNull);
  });

  testWidgets('不支持的平台不显示这一项', (tester) async {
    await _pumpSettings(
      tester,
      _FakeAutostart(support: AutostartSupport.unsupportedPlatform),
    );

    expect(find.text('开机时自动启动 OASX'), findsNothing);
  });
}
