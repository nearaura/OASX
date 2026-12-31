// Windows 集成测试：在真实窗口和 Impeller runner 中跑宽屏菜单与窄屏底栏。运行：cd app && flutter test integration_test/sidebar_appbar_windows_test.dart -d windows。 见 docs/openspec/changes/style-sidebar-appbar/design.md
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/app.dart';
import 'package:oasx/l10n/locale_provider.dart';
import 'package:oasx/state/appearance_state.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/themes/legacy_preferences.dart';
import 'package:oasx/themes/theme_library.dart';
import 'package:oasx/ui/common/layout/app_title_bar.dart';
import 'package:oasx/ui/settings/settings_widgets.dart';
import 'package:oasx/ui/skeleton/gate/gate.dart';
import 'package:oasx/ui/skeleton/layout/glass_capsule.dart';
import 'package:oasx/ui/skeleton/router/app_router.dart';

import '../test/store/support/storage_test_support.dart';

Future<void> _pumpApp(
  WidgetTester tester,
  Size size, {
  String path = '/app/instances/oas1/overview',
}) async {
  final dispatcher = tester.binding.platformDispatcher;
  dispatcher.localeTestValue = const Locale('zh', 'CN');
  addTearDown(dispatcher.clearLocaleTestValue);
  dispatcher.defaultRouteNameTestValue = path;
  addTearDown(dispatcher.clearDefaultRouteNameTestValue);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...storageOverrides(),
        l10nReadyProvider.overrideWith((ref) async {}),
        storageMigrationProvider.overrideWithValue(migrateLegacyPreferences),
        userThemesProvider.overrideWith((ref) async => []),
        wallpaperAccentProvider.overrideWith((ref) async => null),
      ],
      child: const OasxApp(initialScreen: EntryScreen.main),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('真实 Windows 窗口里的宽屏布局切换和顶部导航', (tester) async {
    expect(Platform.isWindows, isTrue, reason: '该用例只能在 Windows 上运行');
    await _pumpApp(
      tester,
      const Size(1440, 900),
      path: '/app/settings/appearanceview',
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OasxApp)),
    );
    expect(find.byType(GlassTabBar), findsNothing);
    expect(find.byKey(const ValueKey('primary-menu')), findsOneWidget);
    expect(find.byKey(const ValueKey('window-drag-area')), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
    expect(find.byType(AppTitleBar), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('window-drag-area')));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byKey(const ValueKey('window-drag-area')));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(SettingsTile, '宽屏菜单布局'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('顶部横排'));
    await tester.pumpAndSettle();
    expect(
      container.read(settingsProvider).wideMenuPlacement,
      WideMenuPlacement.top,
    );
    expect(find.byType(AppBar), findsNothing);
    expect(find.byType(AppTitleBar), findsOneWidget);
    expect(find.byTooltip('收起菜单'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppTitleBar),
        matching: find.textContaining('OASX'),
      ),
      findsNothing,
    );
    final bar = find.byKey(const ValueKey('wide-top-navigation'));
    expect(bar, findsOneWidget);
    expect(find.byKey(const ValueKey('secondary-menu')), findsOneWidget);
    final appBarRect = tester.getRect(find.byType(AppTitleBar));
    final barRect = tester.getRect(bar);
    expect(barRect.left, greaterThan(appBarRect.left + 40));
    expect(barRect.top, greaterThanOrEqualTo(appBarRect.top));
    expect(barRect.bottom, lessThanOrEqualTo(appBarRect.bottom));
    expect(barRect.width, lessThan(appBarRect.width * 0.5));
    await tester.tap(find.bySemanticsIdentifier('wide-top-settings'));
    await tester.pumpAndSettle();
    expect(container.read(navigationProvider).browsingGroupId, 'settings');
    expect(find.byType(GlassTabBar), findsOneWidget);
    expect(find.byType(AdaptiveGlass), findsWidgets);
  });

  testWidgets('真实 Windows 窗口里的顶部胶囊仍是单行横向滚动容器', (tester) async {
    expect(Platform.isWindows, isTrue, reason: '该用例只能在 Windows 上运行');
    await _pumpApp(tester, const Size(1440, 900));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OasxApp)),
    );
    await container
        .read(settingsProvider.notifier)
        .setWideMenuPlacement(WideMenuPlacement.top);
    await tester.pumpAndSettle();
    final scroll = find.byKey(const ValueKey('wide-top-scroll'));
    final bar = find.byKey(const ValueKey('wide-top-navigation'));
    expect(scroll, findsOneWidget);
    expect(bar, findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
    expect(find.byType(AppTitleBar), findsOneWidget);
    expect(tester.getSize(bar).height, lessThanOrEqualTo(50));
    expect(tester.getSize(bar).height, OasxGlassCapsule.topCapsuleHeight);
    final glass = find.byType(AdaptiveGlass);
    expect(glass, findsWidgets);
    expect(
      tester.getSize(glass.first).width,
      lessThan(tester.getSize(scroll).width),
    );
    final state = tester.state<ScrollableState>(
      find.descendant(of: scroll, matching: find.byType(Scrollable)),
    );
    expect(state.position.axis, Axis.horizontal);
  });

  testWidgets('真实 Windows 窗口里的窄屏四 tab 和空 tab 不导航', (tester) async {
    expect(Platform.isWindows, isTrue, reason: '该用例只能在 Windows 上运行');
    await _pumpApp(tester, const Size(390, 844));
    final bar = tester.widget<GlassTabBar>(
      find.byKey(const ValueKey('narrow-navigation')),
    );
    expect(bar.tabs, hasLength(4));
    expect(bar.tabs[0].semanticLabel, '主视图');
    expect(bar.tabs[1].semanticLabel, isNull);
    expect(bar.tabs[2].semanticLabel, isNull);
    final router = ProviderScope.containerOf(
      tester.element(find.byType(OasxApp)),
    ).read(appRouterProvider);
    final rect = tester.getRect(
      find.byKey(const ValueKey('narrow-navigation')),
    );
    await tester.tapAt(Offset(8 + rect.width * 0.375, rect.center.dy));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/instances/oas1/overview');
    expect(
      tester.widget<GlassTabBar>(find.byType(GlassTabBar)).selectedIndex,
      1,
    );
    await tester.tap(find.bySemanticsIdentifier('narrow-tab-main'));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/instances/oas1/overview');
    await tester.tap(find.bySemanticsIdentifier('narrow-tab-menu'));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/menu');
  });
}
