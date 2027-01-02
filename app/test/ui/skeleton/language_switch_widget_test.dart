import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/app.dart';
import 'package:oasx/l10n/connection_probe.dart';
import 'package:oasx/l10n/locale_provider.dart';
import 'package:oasx/state/appearance_state.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/themes/legacy_preferences.dart';
import 'package:oasx/themes/theme_library.dart';
import 'package:oasx/ui/common/layout/app_title_bar.dart';
import 'package:oasx/ui/skeleton/gate/gate.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../store/support/storage_test_support.dart';

Future<ProviderContainer> _pumpApp(WidgetTester tester) async {
  final dispatcher = tester.binding.platformDispatcher;
  dispatcher.localeTestValue = const Locale('zh', 'CN');
  addTearDown(dispatcher.clearLocaleTestValue);
  dispatcher.defaultRouteNameTestValue = '/app/settings/generalview';
  addTearDown(dispatcher.clearDefaultRouteNameTestValue);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1200, 800);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...storageOverrides(),
        l10nReadyProvider.overrideWith((ref) async {}),
        oasConnectionProbeProvider.overrideWithValue(
          FakeConnectionProbe(reachable: false),
        ),
        storageMigrationProvider.overrideWithValue(migrateLegacyPreferences),
        userThemesProvider.overrideWith((ref) async => []),
        wallpaperAccentProvider.overrideWith((ref) async => null),
      ],
      child: const OasxApp(initialScreen: EntryScreen.main),
    ),
  );
  await tester.pumpAndSettle();
  final container = ProviderScope.containerOf(
    tester.element(find.byType(OasxApp)),
  );
  // 门闩在测试里短路，这里显式构建控制器以注册语言偏好监听。 见 docs/openspec/changes/dynamic-l10n/design.md
  container.read(localeControllerProvider);
  await container
      .read(settingsProvider.notifier)
      .setWideMenuPlacement(WideMenuPlacement.left);
  await tester.pumpAndSettle();
  return container;
}

Finder _menuLabel(String label, {required String menuKey}) => find.descendant(
  of: find.byKey(ValueKey(menuKey)),
  matching: find.text(label),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('切换语言后主菜单、子菜单和标题栏同步更新', (tester) async {
    await _pumpApp(tester);

    expect(_menuLabel('主页', menuKey: 'primary-menu'), findsOneWidget);
    expect(_menuLabel('常规', menuKey: 'secondary-menu'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppTitleBar),
        matching: find.textContaining('设置'),
      ),
      findsWidgets,
    );

    await tester.tap(find.byIcon(AppIcons.translate));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(_menuLabel('Home', menuKey: 'primary-menu'), findsOneWidget);
    expect(_menuLabel('General', menuKey: 'secondary-menu'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppTitleBar),
        matching: find.textContaining('Settings'),
      ),
      findsWidgets,
    );
    expect(_menuLabel('主页', menuKey: 'primary-menu'), findsNothing);
    expect(_menuLabel('常规', menuKey: 'secondary-menu'), findsNothing);
  });
}
