import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/app.dart';
import 'package:oasx/l10n/locale_provider.dart';
import 'package:oasx/state/appearance_state.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/themes/legacy_preferences.dart';
import 'package:oasx/themes/theme_library.dart';
import 'package:oasx/ui/settings/settings_widgets.dart';
import 'package:oasx/ui/skeleton/gate/gate.dart';
import 'package:oasx/ui/skeleton/router/app_router.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'store/support/storage_test_support.dart';

Future<void> openApp(
  WidgetTester tester,
  Size size, {
  EntryScreen initialScreen = EntryScreen.main,
  String? initialPath,
  Color? wallpaperAccent,
  List<Override> overrides = const [],
}) async {
  final dispatcher = tester.binding.platformDispatcher;
  dispatcher.localeTestValue = const Locale('zh', 'CN');
  addTearDown(dispatcher.clearLocaleTestValue);
  final path =
      initialPath ??
      (initialScreen == EntryScreen.main
          ? '/app/instances/oas1/overview'
          : '/');
  dispatcher.defaultRouteNameTestValue = path;
  addTearDown(dispatcher.clearDefaultRouteNameTestValue);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final app = ProviderScope(
    overrides: [
      ...storageOverrides(),
      // 这些测试只验页面骨架，OTA 缓存读取在 test/l10n 单独覆盖。 见 docs/architecture.md
      l10nReadyProvider.overrideWith((ref) async {}),
      storageMigrationProvider.overrideWithValue(migrateLegacyPreferences),
      userThemesProvider.overrideWith((ref) async => []),
      wallpaperAccentProvider.overrideWith((ref) async => wallpaperAccent),
      ...overrides,
    ],
    child: OasxApp(initialScreen: initialScreen),
  );
  await tester.pumpWidget(
    Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: app,
      ),
    ),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  final container = ProviderScope.containerOf(
    tester.element(find.byType(OasxApp)),
  );
  await container
      .read(settingsProvider.notifier)
      .setWideMenuPlacement(WideMenuPlacement.left);
  await tester.pumpAndSettle();
}

AppRouter appRouter(WidgetTester tester) {
  final context = tester.element(find.byType(OasxApp));
  return ProviderScope.containerOf(context).read(appRouterProvider);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets(
    'wide branch rows toggle without navigating and leaf rows navigate',
    (tester) async {
      await openApp(
        tester,
        const Size(1440, 900),
        initialPath: '/app/instances/oas1/overview',
      );
      final router = appRouter(tester);
      final secondary = find.byKey(const ValueKey('secondary-menu'));
      const childKey = ValueKey('submenu-row-restart');
      final tasksRow = find.descendant(
        of: secondary,
        matching: find.widgetWithText(TextButton, '日常'),
      );
      await tester.tap(tasksRow);
      await tester.pumpAndSettle();
      expect(router.currentPath, '/app/instances/oas1/overview');
      expect(
        find.descendant(of: secondary, matching: find.byKey(childKey)),
        findsOneWidget,
      );
      final taskIndicator = find.byKey(
        const ValueKey('submenu-indicator-default_daily'),
      );
      expect(
        find.descendant(of: tasksRow, matching: taskIndicator),
        findsOneWidget,
      );
      await tester.tap(taskIndicator);
      await tester.pumpAndSettle();
      expect(router.currentPath, '/app/instances/oas1/overview');
      expect(
        find.descendant(of: secondary, matching: find.byKey(childKey)),
        findsNothing,
      );
      await tester.tap(tasksRow);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(childKey));
      await tester.pumpAndSettle();
      expect(router.currentPath, '/app/instances/oas1/argsview/restart');
      expect(
        find.descendant(of: secondary, matching: find.byKey(childKey)),
        findsOneWidget,
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('primary-menu')),
          matching: find.text('主页'),
        ),
      );
      await tester.pumpAndSettle();
      expect(router.currentPath, '/app/homeview');
      final componentsRow = find.descendant(
        of: find.byKey(const ValueKey('secondary-menu')),
        matching: find.widgetWithText(TextButton, '组件'),
      );
      await tester.tap(componentsRow);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('secondary-menu')),
          matching: find.byKey(const ValueKey('submenu-row-component_submenu')),
        ),
      );
      await tester.pumpAndSettle();
      expect(router.currentPath, '/app/componentsubmenuview');
    },
  );

  testWidgets(
    'medium branch rows toggle and keep the drawer while leaf rows navigate',
    (tester) async {
      await openApp(
        tester,
        const Size(820, 900),
        initialPath: '/app/instances/oas1/overview',
      );
      final router = appRouter(tester);
      await tester.tap(find.byTooltip('展开菜单'));
      await tester.pumpAndSettle();
      var scaffold = tester.state<ScaffoldState>(find.byType(Scaffold));
      expect(scaffold.isDrawerOpen, isTrue);
      final secondary = find.byKey(const ValueKey('secondary-menu'));
      const childKey = ValueKey('submenu-row-restart');
      final tasksRow = find.descendant(
        of: secondary,
        matching: find.widgetWithText(TextButton, '日常'),
      );
      await tester.tap(tasksRow);
      await tester.pumpAndSettle();
      expect(router.currentPath, '/app/instances/oas1/overview');
      expect(scaffold.isDrawerOpen, isTrue);
      expect(
        find.descendant(of: secondary, matching: find.byKey(childKey)),
        findsOneWidget,
      );
      await tester.tap(tasksRow);
      await tester.pumpAndSettle();
      expect(router.currentPath, '/app/instances/oas1/overview');
      expect(scaffold.isDrawerOpen, isTrue);
      expect(
        find.descendant(of: secondary, matching: find.byKey(childKey)),
        findsNothing,
      );
      await tester.tap(tasksRow);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(childKey));
      await tester.pumpAndSettle();
      expect(router.currentPath, '/app/instances/oas1/argsview/restart');
      expect(scaffold.isDrawerOpen, isFalse);
      await tester.tap(find.byTooltip('展开菜单'));
      await tester.pumpAndSettle();
      scaffold = tester.state<ScaffoldState>(find.byType(Scaffold));
      expect(scaffold.isDrawerOpen, isTrue);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('secondary-menu')),
          matching: find.byKey(childKey),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('narrow branch rows toggle and leaf rows enter', (tester) async {
    await openApp(tester, const Size(390, 844), initialPath: '/app/menu/oas1');
    final router = appRouter(tester);
    final secondary = find.byKey(const ValueKey('secondary-menu'));
    const childKey = ValueKey('submenu-row-restart');
    expect(
      find.descendant(of: secondary, matching: find.byKey(childKey)),
      findsNothing,
    );
    final tasksRow = find.descendant(
      of: secondary,
      matching: find.widgetWithText(TextButton, '日常'),
    );
    expect(
      find.descendant(of: tasksRow, matching: find.byIcon(AppIcons.disclosure)),
      findsNothing,
    );
    expect(
      find.descendant(of: tasksRow, matching: find.byIcon(AppIcons.expand)),
      findsOneWidget,
    );
    final overviewRow = find.descendant(
      of: secondary,
      matching: find.widgetWithText(TextButton, '总览'),
    );
    expect(
      find.descendant(
        of: overviewRow,
        matching: find.byIcon(AppIcons.disclosure),
      ),
      findsOneWidget,
    );
    await tester.tap(tasksRow);
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/menu/oas1');
    expect(
      find.descendant(of: secondary, matching: find.byKey(childKey)),
      findsOneWidget,
    );
    await tester.tap(tasksRow);
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/menu/oas1');
    expect(
      find.descendant(of: secondary, matching: find.byKey(childKey)),
      findsNothing,
    );
    await tester.tap(tasksRow);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(childKey));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/instances/oas1/argsview/restart');
    await tester.tap(find.bySemanticsIdentifier('narrow-tab-menu'));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/menu');
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('primary-menu')),
        matching: find.text('oas1'),
      ),
    );
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/menu/oas1');
    final reentered = find.byKey(const ValueKey('secondary-menu'));
    final child = find.descendant(
      of: reentered,
      matching: find.byKey(childKey),
    );
    expect(child, findsOneWidget);
    final childText = tester.widget<Text>(
      find.descendant(of: child, matching: find.byType(Text)).first,
    );
    expect(childText.style?.fontWeight, FontWeight.w700);
    await tester.tap(
      find.descendant(
        of: reentered,
        matching: find.widgetWithText(TextButton, '日常'),
      ),
    );
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/menu/oas1');
    expect(
      find.descendant(of: reentered, matching: find.byKey(childKey)),
      findsNothing,
    );
    await tester.tap(find.bySemanticsIdentifier('narrow-tab-main'));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/instances/oas1/argsview/restart');
    await tester.tap(find.bySemanticsIdentifier('narrow-tab-menu'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('primary-menu')),
        matching: find.text('oas1'),
      ),
    );
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/menu/oas1');
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('secondary-menu')),
        matching: find.byKey(childKey),
      ),
      findsNothing,
    );
  });

  testWidgets('narrow leaf row with > enters the leaf', (tester) async {
    await openApp(tester, const Size(390, 844), initialPath: '/app/menu/home');
    final router = appRouter(tester);
    final toolsRow = find.widgetWithText(TextButton, '工具');
    expect(
      find.descendant(of: toolsRow, matching: find.byIcon(AppIcons.disclosure)),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('submenu-indicator-tools')));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/toolview');
  });

  testWidgets('branch expansion is stored per primary menu', (tester) async {
    await openApp(tester, const Size(1440, 900), initialPath: '/app/homeview');
    final router = appRouter(tester);
    final secondary = find.byKey(const ValueKey('secondary-menu'));
    await tester.tap(
      find.descendant(
        of: secondary,
        matching: find.widgetWithText(TextButton, '组件'),
      ),
    );
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/homeview');
    expect(
      find.descendant(of: secondary, matching: find.text('基础组件')),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('primary-menu')),
        matching: find.text('oas1'),
      ),
    );
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/instances/oas1/overview');
    final oasSecondary = find.byKey(const ValueKey('secondary-menu'));
    expect(
      find.descendant(of: oasSecondary, matching: find.text('总览')),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(
        of: oasSecondary,
        matching: find.widgetWithText(TextButton, '日常'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('submenu-row-restart')), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('primary-menu')),
        matching: find.text('主页'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('secondary-menu')),
        matching: find.text('基础组件'),
      ),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('primary-menu')),
        matching: find.text('oas1'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('submenu-row-restart')), findsOneWidget);
  });

  testWidgets(
    'selected child does not auto-expand and manual collapse persists',
    (tester) async {
      await openApp(
        tester,
        const Size(1440, 900),
        initialPath: '/app/instances/oas1/argsview/restart',
      );
      final router = appRouter(tester);
      final secondary = find.byKey(const ValueKey('secondary-menu'));
      const childKey = ValueKey('submenu-row-restart');
      final tasksRow = find.descendant(
        of: secondary,
        matching: find.widgetWithText(TextButton, '日常'),
      );
      expect(
        find.descendant(of: secondary, matching: find.byKey(childKey)),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('submenu-indicator-default_daily')),
          matching: find.byIcon(AppIcons.expand),
        ),
        findsOneWidget,
      );
      await tester.tap(tasksRow);
      await tester.pumpAndSettle();
      final child = find.descendant(
        of: secondary,
        matching: find.byKey(childKey),
      );
      expect(child, findsOneWidget);
      final childText = tester.widget<Text>(
        find.descendant(of: child, matching: find.byType(Text)).first,
      );
      expect(childText.style?.fontWeight, FontWeight.w700);
      await tester.tap(tasksRow);
      await tester.pumpAndSettle();
      expect(router.currentPath, '/app/instances/oas1/argsview/restart');
      expect(
        find.descendant(of: secondary, matching: find.byKey(childKey)),
        findsNothing,
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('primary-menu')),
          matching: find.text('主页'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('primary-menu')),
          matching: find.text('oas1'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('secondary-menu')),
          matching: find.byKey(childKey),
        ),
        findsNothing,
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('secondary-menu')),
          matching: find.widgetWithText(TextButton, '日常'),
        ),
      );
      await tester.pumpAndSettle();
      final selected = find.descendant(
        of: find.byKey(const ValueKey('secondary-menu')),
        matching: find.byKey(childKey),
      );
      expect(selected, findsOneWidget);
      final selectedText = tester.widget<Text>(
        find.descendant(of: selected, matching: find.byType(Text)).first,
      );
      expect(router.currentPath, '/app/instances/oas1/overview');
      expect(selectedText.style?.fontWeight, FontWeight.w400);
      await tester.tap(selected);
      await tester.pumpAndSettle();
      expect(router.currentPath, '/app/instances/oas1/argsview/restart');
      expect(
        tester
            .widget<Text>(
              find.descendant(of: selected, matching: find.byType(Text)).first,
            )
            .style
            ?.fontWeight,
        FontWeight.w700,
      );
    },
  );

  testWidgets('swiping changes the selected panel dot', (tester) async {
    await openApp(tester, const Size(390, 844));
    await tester.drag(
      find.byKey(const ValueKey('overview-panels')),
      const Offset(-320, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('实时画面'), findsOneWidget);
    final dot = find.ancestor(
      of: find.byTooltip('面板 2 / 3'),
      matching: find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.selected == true,
      ),
    );
    expect(dot, findsOneWidget);
    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(dot, findsOneWidget);
  });

  testWidgets('overview right panel follows the selected preset', (
    tester,
  ) async {
    await openApp(
      tester,
      const Size(1440, 900),
      initialPath: '/app/instances/oas1/overview',
    );
    expect(find.byKey(const ValueKey('overview-solana')), findsNothing);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OasxApp)),
    );
    await container
        .read(settingsProvider.notifier)
        .setOverviewStyle(OverviewStyle.solana);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('overview-solana')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('overview-solana-metrics')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('overview-solana-resources')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('overview-solana-goals')), findsOneWidget);
    expect(find.byKey(const ValueKey('overview-solana-logs')), findsOneWidget);
  });

  testWidgets('resizing keeps the current destination and edited setting', (
    tester,
  ) async {
    await openApp(tester, const Size(1440, 900));
    await tester.tap(find.byKey(const ValueKey('primary-menu-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('外观'));
    await tester.pumpAndSettle();
    final setting = find.widgetWithText(SettingsTile, '外观模式');
    await tester.tap(setting);
    await tester.pumpAndSettle();
    await tester.tap(find.text('深色'));
    await tester.pumpAndSettle();
    expect(find.text('深色'), findsOneWidget);
    tester.view.physicalSize = const Size(820, 900);
    await tester.pumpAndSettle();
    expect(find.byTooltip('展开菜单'), findsOneWidget);
    expect(find.text('OASX · 外观'), findsOneWidget);
    expect(find.text('深色'), findsOneWidget);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(
      tester.widget<GlassTabBar>(find.byType(GlassTabBar)).selectedIndex,
      0,
    );
    expect(find.text('OASX · 外观'), findsOneWidget);
    expect(find.text('深色'), findsOneWidget);
  });

  testWidgets('resizing the onboarding page keeps the address draft', (
    tester,
  ) async {
    await openApp(
      tester,
      const Size(1440, 900),
      initialScreen: EntryScreen.onboarding,
    );
    const address = 'https://oas.example.test';
    await tester.enterText(find.byType(TextField), address);
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(find.text('首次配置'), findsOneWidget);
    expect(find.text(address), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
    expect(find.byType(GlassTabBar), findsNothing);
  });
}
