import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/app.dart';
import 'package:oasx/l10n/locale_provider.dart';
import 'package:oasx/state/appearance_state.dart';
import 'package:oasx/state/instance_state.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/themes/legacy_preferences.dart';
import 'package:oasx/themes/page_transition_style.dart';
import 'package:oasx/themes/theme_library.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';
import 'package:oasx/ui/settings/settings_widgets.dart';
import 'package:oasx/ui/skeleton/gate/gate.dart';
import 'package:oasx/ui/skeleton/router/app_router.dart';
import 'package:oasx/ui/themes/motion.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'store/support/storage_test_support.dart';

Future<void> openApp(
  WidgetTester tester,
  Size size, {
  EntryScreen initialScreen = EntryScreen.main,
  String? initialPath,
  Color? wallpaperAccent,
  List<Override> overrides = const [],
  bool freezeAnimations = true,
  WideMenuPlacement? wideMenuPlacement = WideMenuPlacement.left,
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
      if (!freezeAnimations)
        instanceOverviewProvider.overrideWithBuild(
          (_, _) => const OverviewState(running: false),
        ),
      ...overrides,
    ],
    child: OasxApp(initialScreen: initialScreen),
  );
  await tester.pumpWidget(
    freezeAnimations
        ? MediaQuery(
            data: MediaQueryData.fromView(tester.view)
                .copyWith(disableAnimations: true),
            child: app,
          )
        : app,
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  if (wideMenuPlacement != null) {
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OasxApp)),
    );
    await container
        .read(settingsProvider.notifier)
        .setWideMenuPlacement(wideMenuPlacement);
    await tester.pumpAndSettle();
  }
}

AppRouter appRouter(WidgetTester tester) {
  final context = tester.element(find.byType(OasxApp));
  return ProviderScope.containerOf(context).read(appRouterProvider);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('appearance page lets the user pick a page transition style', (
    tester,
  ) async {
    await openApp(
      tester,
      const Size(1440, 900),
      initialPath: '/app/settings/appearanceview',
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OasxApp)),
    );
    expect(
      container.read(settingsProvider).pageTransitionStyle,
      PageTransitionStyle.fadeThrough,
    );
    await tester.tap(find.text('页面切换动画'));
    await tester.pumpAndSettle();
    for (final label in ['无', '翻转', '淡入淡出', '共享轴']) {
      expect(
        find.descendant(of: find.byType(Dialog), matching: find.text(label)),
        findsOneWidget,
      );
    }
    expect(
      find.descendant(of: find.byType(Dialog), matching: find.text('默认')),
      findsNothing,
    );
    expect(find.text('翻页'), findsNothing);
    expect(find.text('立方体'), findsNothing);
    await tester.tap(find.text('共享轴'));
    await tester.pumpAndSettle();
    expect(
      container.read(settingsProvider).pageTransitionStyle,
      PageTransitionStyle.sharedAxis,
    );
    expect(find.widgetWithText(SettingsTile, '页面切换动画'), findsOneWidget);
    await tester.tap(find.text('页面切换动画'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(Dialog), matching: find.text('无')),
    );
    await tester.pumpAndSettle();
    expect(
      container.read(settingsProvider).pageTransitionStyle,
      PageTransitionStyle.none,
    );
  });

  testWidgets('menu replacement keeps the old page during the flip', (
    tester,
  ) async {
    await openApp(tester, const Size(1440, 900), freezeAnimations: false);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OasxApp)),
    );
    await container
        .read(settingsProvider.notifier)
        .setPageTransitionStyle(PageTransitionStyle.flip);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('primary-menu-settings')));
    await tester.pumpAndSettle();
    expect(find.text('语言'), findsOneWidget);
    await tester.tap(find.text('外观'));
    await tester.pump();
    await tester.pump(AppMotion.page * 0.33);
    expect(find.text('语言'), findsOneWidget);
    expect(find.text('外观模式'), findsOneWidget);
    final verticalTransforms = tester
        .widgetList<Transform>(find.byType(Transform))
        .where((widget) {
          final matrix = widget.transform;
          return matrix.entry(3, 2).abs() > 0.0001 &&
              matrix.entry(2, 1).abs() > 0.0001;
        });
    expect(verticalTransforms, isNotEmpty);
    await tester.pumpAndSettle();
    expect(find.text('语言'), findsNothing);
    expect(appRouter(tester).currentPath, '/app/settings/appearanceview');
    final nested = AutoRouter.of(tester.element(find.text('外观模式')));
    final routes = nested.stack.map((page) => page.routeData.name).toList();
    expect(routes, contains('AppearanceRoute'));
    expect(routes, isNot(contains('MenuRoute')));
  });

  testWidgets('menu replacement moving up reverses the flip direction', (
    tester,
  ) async {
    await openApp(tester, const Size(1440, 900), freezeAnimations: false);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OasxApp)),
    );
    await container
        .read(settingsProvider.notifier)
        .setPageTransitionStyle(PageTransitionStyle.flip);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('primary-menu-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('外观'));
    await tester.pumpAndSettle();
    expect(appRouter(tester).currentPath, '/app/settings/appearanceview');
    await tester.tap(find.text('常规'));
    await tester.pump();
    await tester.pump(AppMotion.page * 0.33);
    expect(find.text('外观模式'), findsOneWidget);
    final reverse = tester.widgetList<Transform>(find.byType(Transform)).where((
      widget,
    ) {
      final matrix = widget.transform;
      return matrix.entry(3, 2).abs() > 0.0001 && matrix.entry(2, 1) < -0.0001;
    });
    expect(reverse, isNotEmpty);
    await tester.pumpAndSettle();
    expect(appRouter(tester).currentPath, '/app/settings/generalview');
    expect(find.text('语言'), findsOneWidget);
  });

  testWidgets('layout selection depends on aspect ratio alone', (tester) async {
    await openApp(tester, const Size(1440, 900), freezeAnimations: false);
    expect(find.byTooltip('收起菜单'), findsOneWidget);
    tester.view.physicalSize = const Size(720, 450);
    await tester.pumpAndSettle();
    expect(find.byTooltip('收起菜单'), findsOneWidget);
    tester.view.physicalSize = const Size(500, 500);
    await tester.pumpAndSettle();
    expect(find.byTooltip('展开菜单'), findsOneWidget);
    tester.view.physicalSize = const Size(720, 1000);
    await tester.pumpAndSettle();
    expect(find.byType(GlassTabBar), findsOneWidget);
  });

  testWidgets(
    'wide primary menu switches submenu and opens the default destination',
    (tester) async {
      await openApp(
        tester,
        const Size(1440, 900),
        initialPath: '/app/instances/oas1/argsview/daily',
      );
      final router = appRouter(tester);
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('primary-menu')),
          matching: find.text('oas2'),
        ),
      );
      await tester.pumpAndSettle();
      expect(router.currentPath, '/app/instances/oas2/overview');
      final secondary = find.byKey(const ValueKey('secondary-menu'));
      expect(
        find.descendant(of: secondary, matching: find.text('总览')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('primary-menu-settings')));
      await tester.pumpAndSettle();
      expect(router.currentPath, '/app/settings/generalview');
      expect(
        find.descendant(of: secondary, matching: find.text('外观')),
        findsOneWidget,
      );
    },
  );

  testWidgets('wide menu toggle keeps the current destination', (tester) async {
    await openApp(tester, const Size(1440, 900));
    await tester.tap(find.byKey(const ValueKey('primary-menu-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('外观'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('收起菜单'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('primary-menu')), findsNothing);
    expect(find.byKey(const ValueKey('secondary-menu')), findsNothing);
    expect(find.text('OASX · 外观'), findsOneWidget);
  });

  testWidgets('medium drawer shows both menus and closes on selection', (
    tester,
  ) async {
    await openApp(tester, const Size(820, 900));
    await tester.tap(find.byTooltip('展开菜单'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Drawer>(find.byType(Drawer)).backgroundColor,
      Colors.transparent,
    );
    expect(find.byType(LiquidSurface), findsOneWidget);
    expect(find.byKey(const ValueKey('primary-menu')), findsOneWidget);
    expect(find.byKey(const ValueKey('secondary-menu')), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('primary-menu')),
        matching: find.text('设置'),
      ),
    );
    await tester.pumpAndSettle();
    expect(appRouter(tester).currentPath, '/app/instances/oas1/overview');
    expect(
      tester.state<ScaffoldState>(find.byType(Scaffold)).isDrawerOpen,
      true,
    );
    await tester.tap(find.text('连接'));
    await tester.pumpAndSettle();
    expect(appRouter(tester).currentPath, '/app/settings/connectionview');
    expect(find.text('OASX · 连接'), findsOneWidget);
    expect(
      tester.state<ScaffoldState>(find.byType(Scaffold)).isDrawerOpen,
      false,
    );
  });

  testWidgets('medium primary menu marks the selected group without a fill', (
    tester,
  ) async {
    await openApp(
      tester,
      const Size(820, 900),
      initialPath: '/app/settings/appearanceview',
    );
    await tester.tap(find.byTooltip('展开菜单'));
    await tester.pumpAndSettle();
    final settings = find.descendant(
      of: find.byKey(const ValueKey('primary-menu')),
      matching: find.text('设置'),
    );
    final tile = find.ancestor(of: settings, matching: find.byType(ListTile));
    final widget = tester.widget<ListTile>(tile);
    expect(widget.selected, isTrue);
    expect(widget.selectedTileColor, Colors.transparent);
    expect(
      widget.selectedColor,
      Theme.of(tester.element(settings)).colorScheme.primary,
    );
  });

  testWidgets('narrow menu resets to the first level after a selection', (
    tester,
  ) async {
    await openApp(tester, const Size(390, 844));
    final menu = find.bySemanticsIdentifier('narrow-tab-menu');
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('外观'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsIdentifier('narrow-tab-main'), findsOneWidget);
    expect(find.text('OASX · 外观'), findsOneWidget);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('primary-menu')), findsOneWidget);
    expect(find.byKey(const ValueKey('secondary-menu')), findsNothing);
  });
}
