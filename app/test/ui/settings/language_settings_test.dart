import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/l10n/translation_map.dart';
import 'package:oasx/logs/app_log.dart';
import 'package:oasx/logs/native_log_files.dart'
    if (dart.library.js_interop) 'package:oasx/logs/web_log_files.dart';
import 'package:oasx/state/locale_mode_state.dart';
import 'package:oasx/ui/settings/settings_view.dart';
import 'package:oasx/ui/settings/settings_widgets.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:oasx/ui/themes/app_theme.dart';

import '../../store/support/storage_test_support.dart';

class _NoLogFiles extends AppLogFiles {
  @override
  Future<LogFile?> read() async => null;
}

Future<ProviderContainer> _pumpSettings(
  WidgetTester tester, {
  required Locale locale,
}) async {
  L10nBinding.install(TranslationMap(), locale);
  addTearDown(
    () => L10nBinding.install(TranslationMap(), const Locale('zh', 'CN')),
  );
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(800, 2400);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final container = ProviderContainer(
    overrides: [
      ...storageOverrides(),
      appLogProvider.overrideWithValue(AppLog(files: _NoLogFiles())),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: buildLightTheme(),
        home: const Scaffold(body: SettingsView()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

SettingsTile _languageTile(WidgetTester tester) => tester.widget<SettingsTile>(
  find.ancestor(
    of: find.byIcon(AppIcons.translate),
    matching: find.byType(SettingsTile),
  ),
);

Future<void> _openLanguageMenu(WidgetTester tester) async {
  await tester.tap(
    find.ancestor(
      of: find.byIcon(AppIcons.translate),
      matching: find.byType(SettingsTile),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _menuItem(String label) =>
    find.descendant(of: find.byType(Dialog), matching: find.text(label));

void main() {
  testWidgets('英文界面下语言菜单的中文项仍显示中文名', (tester) async {
    await _pumpSettings(tester, locale: const Locale('en', 'US'));

    await _openLanguageMenu(tester);

    expect(_menuItem('Follow system'), findsOneWidget);
    expect(_menuItem('简体中文'), findsOneWidget);
    expect(_menuItem('English'), findsOneWidget);
    expect(_menuItem('Simplified Chinese'), findsNothing);
  });

  testWidgets('英文界面下当前语言为中文时摘要也显示中文名', (tester) async {
    final container = await _pumpSettings(
      tester,
      locale: const Locale('en', 'US'),
    );
    container.read(localeModeProvider.notifier).select(LocaleMode.chinese);
    await tester.pumpAndSettle();

    expect(_languageTile(tester).subtitle, '简体中文');
    expect(find.text('Simplified Chinese'), findsNothing);
  });

  testWidgets('中文界面下语言菜单仍显示中文名与 English', (tester) async {
    await _pumpSettings(tester, locale: const Locale('zh', 'CN'));

    await _openLanguageMenu(tester);

    expect(_menuItem('跟随系统'), findsOneWidget);
    expect(_menuItem('简体中文'), findsOneWidget);
    expect(_menuItem('English'), findsOneWidget);
  });
}
