import 'dart:async';
import 'dart:ui' as ui;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/app.dart';
import 'package:oasx/l10n/locale_provider.dart';
import 'package:oasx/notices/notice_preferences.dart';
import 'package:oasx/state/appearance_state.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/state/notifications/notifications_state.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/state/tasks/tasks_state.dart';
import 'package:oasx/state/wallpaper/wallpaper_state.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/themes/legacy_preferences.dart';
import 'package:oasx/themes/page_transition_style.dart';
import 'package:oasx/themes/submenu_icon_style.dart';
import 'package:oasx/themes/theme_library.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';
import 'package:oasx/ui/common/wallpaper/wallpaper_backdrop.dart';
import 'package:oasx/ui/common/wallpaper/wallpaper_providers.dart';
import 'package:oasx/ui/connection/login_page.dart';
import 'package:oasx/ui/home/home_view.dart';
import 'package:oasx/ui/onboarding/onboarding_page.dart';
import 'package:oasx/ui/settings/settings_widgets.dart';
import 'package:oasx/ui/skeleton/gate/gate.dart';
import 'package:oasx/ui/skeleton/router/app_router.dart';
import 'package:oasx/ui/tasks/task_config_view.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:oasx/ui/themes/backdrop.dart';
import 'package:oasx/ui/themes/motion.dart';
import 'package:oasx/ui/themes/semantic_colors.dart';
import 'package:oasx/ui/themes/wallpaper/wallpaper_render.dart';
import 'package:oasx/wallpaper/custom_wallpaper.dart';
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
      (initialScreen == EntryScreen.main ? '/instances/oas1/overview' : '/');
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
        // 这些测试只验页面骨架，OTA 缓存读取在 test/l10n 单独覆盖。 见 docs/architecture.md
        l10nReadyProvider.overrideWith((ref) async {}),
        storageMigrationProvider.overrideWithValue(migrateLegacyPreferences),
        userThemesProvider.overrideWith((ref) async => []),
        wallpaperAccentProvider.overrideWith((ref) async => wallpaperAccent),
        ...overrides,
      ],
      child: OasxApp(initialScreen: initialScreen),
    ),
  );
  await tester.pumpAndSettle();
}

AppRouter appRouter(WidgetTester tester) {
  final context = tester.element(find.byType(OasxApp));
  return ProviderScope.containerOf(context).read(appRouterProvider);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final entry in EntryScreen.values) {
    testWidgets('自定义透明壁纸开启模糊时，${_entryName(entry)}入口等图烘好再铺背景', (tester) async {
      final renderer = _ControlledWallpaperRenderer();
      const wallpaper = CustomWallpaper(
        path: 'wallpaper/a.png',
        width: 1200,
        height: 800,
        blur: 0.5,
      );
      await openApp(
        tester,
        const Size(1200, 800),
        initialScreen: entry,
        initialPath: '/',
        overrides: [
          customWallpaperProvider.overrideWith(
            () => _FixedWallpaper(wallpaper),
          ),
          wallpaperRendererProvider.overrideWithValue(renderer),
        ],
      );
      expect(switch (entry) {
        EntryScreen.main => find.byType(HomeView),
        EntryScreen.onboarding => find.byType(OnboardingPage),
        EntryScreen.login => find.byType(LoginPage),
      }, findsOneWidget);
      expect(renderer.requests, isNotEmpty);
      expect(renderer.requests.last.$1.blur, wallpaper.blur);
      expect(renderer.requests.last.$1.on, isTrue);
      expect(_wallpaperBackdrop(tester).picture, isNull);
      final image = await tester.runAsync(
        () => createTestImage(width: 4, height: 4),
      );
      for (final completer in renderer.completers) {
        if (!completer.isCompleted) completer.complete(image!.clone());
      }
      image?.dispose();
      await tester.pumpAndSettle();
      expect(_wallpaperBackdrop(tester).picture?.image, isNotNull);
    });
  }
  testWidgets('appearance page lets the user pick a page transition style', (
    tester,
  ) async {
    await openApp(
      tester,
      const Size(1440, 900),
      initialPath: '/settings/appearanceview',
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
    await openApp(tester, const Size(1440, 900));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OasxApp)),
    );
    await container
        .read(settingsProvider.notifier)
        .setPageTransitionStyle(PageTransitionStyle.flip);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('设置'));
    await tester.pumpAndSettle();
    expect(find.text('调度器'), findsOneWidget);
    await tester.tap(find.text('外观'));
    await tester.pump();
    await tester.pump(AppMotion.page * 0.33);
    expect(find.text('调度器'), findsOneWidget);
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
    expect(find.text('调度器'), findsNothing);
    expect(appRouter(tester).currentPath, '/settings/appearanceview');
    final nested = AutoRouter.of(tester.element(find.text('外观模式')));
    final routes = nested.stack.map((page) => page.routeData.name).toList();
    expect(routes, contains('AppearanceRoute'));
    expect(routes, isNot(contains('MenuRoute')));
  });

  testWidgets('menu replacement moving up reverses the flip direction', (
    tester,
  ) async {
    await openApp(tester, const Size(1440, 900));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OasxApp)),
    );
    await container
        .read(settingsProvider.notifier)
        .setPageTransitionStyle(PageTransitionStyle.flip);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('设置'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('外观'));
    await tester.pumpAndSettle();
    expect(appRouter(tester).currentPath, '/settings/appearanceview');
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
    expect(appRouter(tester).currentPath, '/settingsview');
    expect(find.text('语言'), findsOneWidget);
  });

  testWidgets('layout selection depends on aspect ratio alone', (tester) async {
    await openApp(tester, const Size(1440, 900));
    expect(find.byTooltip('收起菜单'), findsOneWidget);
    tester.view.physicalSize = const Size(720, 450);
    await tester.pumpAndSettle();
    expect(find.byTooltip('收起菜单'), findsOneWidget);
    tester.view.physicalSize = const Size(500, 500);
    await tester.pumpAndSettle();
    expect(find.byTooltip('打开菜单抽屉'), findsOneWidget);
    tester.view.physicalSize = const Size(720, 1000);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('wide primary menu switches submenu and keeps the destination', (
    tester,
  ) async {
    await openApp(
      tester,
      const Size(1440, 900),
      initialPath: '/instances/oas1/argsview/daily',
    );
    final router = appRouter(tester);
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('primary-menu')),
        matching: find.text('oas2'),
      ),
    );
    await tester.pumpAndSettle();
    expect(router.currentPath, '/instances/oas1/argsview/daily');
    final secondary = find.byKey(const ValueKey('secondary-menu'));
    expect(
      find.descendant(of: secondary, matching: find.text('总览')),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('设置'));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/instances/oas1/argsview/daily');
    expect(
      find.descendant(of: secondary, matching: find.text('外观')),
      findsOneWidget,
    );
  });

  testWidgets('wide menu toggle keeps the current destination', (tester) async {
    await openApp(tester, const Size(1440, 900));
    await tester.tap(find.byTooltip('设置'));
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
    await tester.tap(find.byTooltip('打开菜单抽屉'));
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
    expect(appRouter(tester).currentPath, '/instances/oas1/overview');
    expect(
      tester.state<ScaffoldState>(find.byType(Scaffold)).isDrawerOpen,
      true,
    );
    await tester.tap(find.text('连接'));
    await tester.pumpAndSettle();
    expect(appRouter(tester).currentPath, '/settings/connectionview');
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
      initialPath: '/settings/appearanceview',
    );
    await tester.tap(find.byTooltip('打开菜单抽屉'));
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
    final menu = find.widgetWithText(NavigationDestination, '菜单');
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('外观'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(NavigationBar, '主视图'), findsOneWidget);
    expect(find.text('OASX · 外观'), findsOneWidget);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('primary-menu')), findsOneWidget);
    expect(find.byKey(const ValueKey('secondary-menu')), findsNothing);
  });
}

String _entryName(EntryScreen entry) => switch (entry) {
  EntryScreen.main => '主页面',
  EntryScreen.onboarding => '首次配置',
  EntryScreen.login => '登录',
};

AppBackdrop _wallpaperBackdrop(WidgetTester tester) =>
    tester.widget<AppBackdrop>(
      find
          .descendant(
            of: find.byType(WallpaperBackdrop),
            matching: find.byType(AppBackdrop),
          )
          .first,
    );

class _FixedWallpaper extends CustomWallpaperController {
  _FixedWallpaper(this.wallpaper);

  final CustomWallpaper wallpaper;

  @override
  Future<CustomWallpaper?> build() async => wallpaper;
}

class _ControlledWallpaperRenderer extends WallpaperRenderer {
  _ControlledWallpaperRenderer()
    : super((path) async => throw StateError('test renderer does not read'));

  final requests = <(CustomWallpaper, WallpaperFrame)>[];
  final completers = <Completer<ui.Image?>>[];

  @override
  Future<ui.Image?> bake(
    CustomWallpaper wallpaper,
    WallpaperFrame frame, {
    double? density,
  }) {
    requests.add((wallpaper, frame));
    final completer = Completer<ui.Image?>();
    completers.add(completer);
    return completer.future;
  }
}
