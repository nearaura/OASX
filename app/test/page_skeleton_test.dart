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
import 'package:oasx/state/wallpaper/wallpaper_state.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/themes/legacy_preferences.dart';
import 'package:oasx/themes/page_transition_style.dart';
import 'package:oasx/themes/theme_library.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';
import 'package:oasx/ui/common/wallpaper/wallpaper_backdrop.dart';
import 'package:oasx/ui/common/wallpaper/wallpaper_providers.dart';
import 'package:oasx/ui/connection/login_page.dart';
import 'package:oasx/ui/home/home_view.dart';
import 'package:oasx/ui/onboarding/onboarding_page.dart';
import 'package:oasx/ui/settings/settings_widgets.dart';
import 'package:oasx/ui/skeleton/gate/gate.dart';
import 'package:oasx/ui/skeleton/router/app_router.dart';
import 'package:oasx/ui/themes/backdrop.dart';
import 'package:oasx/ui/themes/motion.dart';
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
  testWidgets('wide layout uses the global dusk theme without liquid glass', (
    tester,
  ) async {
    await openApp(tester, const Size(1200, 800));
    final context = tester.element(find.text('调度器'));
    expect(Theme.of(context).colorScheme.primary, const Color(0xff755d9f));
    expect(Theme.of(context).colorScheme.surface, const Color(0xfff5f2fc));
    expect(find.byType(LiquidSurface), findsNothing);
  });

  testWidgets('narrow menu carries its page background into the glass dialog', (
    tester,
  ) async {
    await openApp(
      tester,
      const Size(390, 844),
      initialPath: '/settings/appearanceview',
      wallpaperAccent: const Color(0xff4b67b4),
    );
    expect(find.byType(LiquidSurface), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).backgroundColor,
      Colors.transparent,
    );
    final accentTile = find.widgetWithText(SettingsTile, '配色');
    final pageContext = tester.element(accentTile);
    final source = LiquidGlassScope.of(pageContext);
    expect(source?.currentContext, isNotNull);
    await tester.tap(accentTile);
    await tester.pumpAndSettle();
    expect(find.text('壁纸取色'), findsOneWidget);
    final overlay = tester.widget<LiquidSurface>(
      find.byWidgetPredicate(
        (widget) => widget is LiquidSurface && widget.backgroundKey != null,
      ),
    );
    expect(overlay.backgroundKey, same(source));
    await tester.tap(
      find.descendant(of: find.byType(Dialog), matching: find.text('雾蓝')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(find.byType(LiquidSurface), findsOneWidget);
    expect(
      Theme.of(tester.element(accentTile)).colorScheme.primary,
      const Color(0xff4b67b4),
    );
  });

  testWidgets('modal dialog clears and restores the viewed session target', (
    tester,
  ) async {
    await openApp(tester, const Size(1200, 800));
    final pageContext = tester.element(find.text('调度器'));
    final container = ProviderScope.containerOf(pageContext);
    await container.read(notificationsProvider.future);
    container.read(navigationProvider.notifier).showDestination((
      path: '/instances/oas1/tasks/session-1',
      primaryMenuId: 'oas1',
      secondaryMenuId: 'session-1',
      title: '测试会话',
      instanceId: 'oas1',
      taskId: 'session-1',
    ));
    await tester.pumpAndSettle();
    expect(
      container.read(notificationsProvider).requireValue.viewedSessionId,
      'session-1',
    );

    final dialog = showDialog<void>(
      context: pageContext,
      builder: (context) => const AlertDialog(title: Text('测试弹窗')),
    );
    await tester.pumpAndSettle();
    expect(
      container.read(notificationsProvider).requireValue.viewedHostId,
      isNull,
    );
    expect(
      container.read(notificationsProvider).requireValue.viewedSessionId,
      isNull,
    );

    Navigator.of(pageContext, rootNavigator: true).pop();
    await tester.pumpAndSettle();
    await dialog;
    expect(
      container.read(notificationsProvider).requireValue.viewedSessionId,
      'session-1',
    );

    await appRouter(tester).navigatePath('/settingsview');
    await tester.pumpAndSettle();
    expect(
      container.read(notificationsProvider).requireValue.viewedHostId,
      isNull,
    );
    expect(
      container.read(notificationsProvider).requireValue.viewedSessionId,
      isNull,
    );
  });

  testWidgets(
    'notification test view exercises filtering and unread dispatch',
    (tester) async {
      await openApp(
        tester,
        const Size(1200, 800),
        initialPath: '/notificationtestview',
      );
      final pageContext = tester.element(find.text('触发任务完成'));
      final container = ProviderScope.containerOf(pageContext);
      await container.read(notificationsProvider.future);
      final notifications = container.read(notificationsProvider.notifier);
      await notifications.updatePreferences(
        (_) => const NoticePreferences(complete: false),
      );

      await tester.tap(find.text('触发任务完成'));
      await tester.pumpAndSettle();
      expect(find.text('任务已完成'), findsNothing);
      expect(container.read(notificationsProvider).requireValue.unreadCount, 0);

      await notifications.updatePreferences((_) => const NoticePreferences());
      await tester.tap(find.text('模拟正在查看目标会话'));
      await tester.pumpAndSettle();
      for (final label in ['触发任务完成', '触发任务失败', '触发待审批', '触发提问']) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }
      expect(container.read(notificationsProvider).requireValue.unreadCount, 0);

      await tester.tap(find.text('模拟正在查看目标会话'));
      await tester.pumpAndSettle();
      // 同屏最多渲染 3 条横幅；把要点击的那条放在前三条里。 见 docs/architecture.md
      for (final label in ['触发任务失败', '触发待审批', '触发任务完成', '触发提问']) {
        await tester.tap(find.text(label));
        await tester.pump();
      }
      expect(container.read(notificationsProvider).requireValue.unreadCount, 4);
      await tester.tap(find.text('任务已完成'));
      await tester.pumpAndSettle();
      expect(appRouter(tester).currentPath, '/instances/oas1/overview');
      expect(container.read(notificationsProvider).requireValue.unreadCount, 3);
      await appRouter(tester).navigatePath('/notificationtestview');
      await tester.pumpAndSettle();

      await notifications.updatePreferences(
        (_) => const NoticePreferences(enabled: false),
      );
      await tester.tap(find.text('触发操作轻提示'));
      await tester.pumpAndSettle();
      expect(find.text('操作已保存'), findsOneWidget);
      // 轻提示压在列表底部，等它收起，再把下面的条目滚进视口。 见 docs/architecture.md
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.drag(find.text('触发操作轻提示'), const Offset(0, -200));
      await tester.pumpAndSettle();
      await tester.tap(find.text('申请模态许可'));
      await tester.pumpAndSettle();
      expect(find.text('模态许可测试'), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text('模态许可测试'),
          matching: find.byType(LiquidSurface),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('关闭'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('申请模态许可'));
      await tester.pumpAndSettle();
      expect(find.text('模态许可测试'), findsOneWidget);
      await tester.tap(find.text('关闭'));
      await tester.pumpAndSettle();
      // 连点：同一帧内点两次，第二次申请应被忽略，不抛出未捕获异常。 见 docs/architecture.md
      await tester.tap(find.text('申请模态许可'));
      await tester.tap(find.text('申请模态许可'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('模态许可测试'), findsOneWidget);
      await tester.tap(find.text('关闭'));
      await tester.pumpAndSettle();
      // 通知测试页又多了预览行，窗口高度不足时要先滚到底部。 见 docs/architecture.md
      await tester.ensureVisible(find.text('全部已读'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('全部已读'));
      await tester.pumpAndSettle();
      expect(container.read(notificationsProvider).requireValue.unreadCount, 0);
    },
  );

  testWidgets('direct task links isolate and restore instance drafts', (
    tester,
  ) async {
    const oas1 = '/instances/oas1/argsview/daily';
    const oas2 = '/instances/oas2/argsview/daily';
    await openApp(tester, const Size(1440, 900), initialPath: oas2);
    final router = appRouter(tester);
    expect(router.currentPath, oas2);
    expect(find.text('oas2 · 日常任务'), findsOneWidget);
    expect(find.text('OASX / OAS2 / 参数'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'draft for oas2');
    await tester.tap(find.text('oas1'));
    await tester.pumpAndSettle();
    expect(router.currentPath, oas2);
    await tester.tap(find.text('任务'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('日常任务'));
    await tester.pumpAndSettle();
    expect(router.currentPath, oas1);
    expect(find.text('oas1 · 日常任务'), findsOneWidget);
    expect(find.text('draft for oas2'), findsNothing);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    final provider =
        app.routerConfig!.routeInformationProvider
            as AutoRouteInformationProvider;
    await provider.didPushRouteInformation(
      RouteInformation(uri: Uri.parse(oas2)),
    );
    await tester.pumpAndSettle();
    expect(router.currentPath, oas2);
    expect(find.text('draft for oas2'), findsOneWidget);
  });

  testWidgets('appearance explains when a saved theme is unavailable', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'appearance.theme_pack': 'missing-pack',
    });
    await openApp(
      tester,
      const Size(1200, 800),
      initialPath: '/settings/appearanceview',
    );
    final fallback = find.widgetWithText(SettingsTile, '默认玻璃');
    await tester.scrollUntilVisible(
      fallback,
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(tester.widget<SettingsTile>(fallback).selected, isTrue);
    expect(find.text('原主题已不可用，请重新选择或导入。'), findsOneWidget);
    await tester.ensureVisible(fallback);
    await tester.pumpAndSettle();
    await tester.tap(fallback);
    await tester.pumpAndSettle();
    expect(find.text('原主题已不可用，请重新选择或导入。'), findsNothing);
  });

  testWidgets('overview filter survives leaving its instance view', (
    tester,
  ) async {
    await openApp(tester, const Size(1440, 900));
    final router = appRouter(tester);
    final filter = find.byWidgetPredicate(
      (widget) => widget is IconButton && widget.tooltip == '只看等待中的任务',
    );
    await tester.tap(filter);
    await tester.pumpAndSettle();
    await tester.tap(find.text('oas2'));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/instances/oas1/overview');
    await tester.tap(find.text('总览'));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/instances/oas2/overview');
    expect(tester.widget<IconButton>(filter).isSelected, isFalse);
    await tester.tap(find.text('oas1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('总览'));
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(filter).isSelected, isTrue);
  });

  testWidgets('direct menu links use the home fallback on wide screens', (
    tester,
  ) async {
    await openApp(tester, const Size(1440, 900), initialPath: '/menu/settings');
    expect(appRouter(tester).currentPath, '/homeview');
  });
  testWidgets('narrow menu routes preserve the last destination', (
    tester,
  ) async {
    await openApp(tester, const Size(390, 844));
    final router = appRouter(tester);
    await router.navigatePath('/instances/oas1/argsview/daily');
    await tester.pumpAndSettle();
    final menu = find.widgetWithText(NavigationDestination, '菜单');
    await tester.tap(menu);
    await tester.pumpAndSettle();
    expect(router.currentPath, '/menu');
    expect(find.byType(BackButton), findsNothing);
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('primary-menu')),
        matching: find.text('设置'),
      ),
    );
    await tester.pumpAndSettle();
    expect(router.currentPath, '/menu/settings');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/menu');
    await tester.tap(find.widgetWithText(NavigationDestination, '主视图'));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/instances/oas1/argsview/daily');

    await router.navigatePath('/menu/settings');
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpAndSettle();
    expect(router.currentPath, '/instances/oas1/argsview/daily');
    expect(find.byType(NavigationBar), findsNothing);
  });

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
    await tester.tap(find.text('连接'));
    await tester.pumpAndSettle();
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

  testWidgets('resizing keeps the current destination and edited setting', (
    tester,
  ) async {
    await openApp(tester, const Size(1440, 900));
    await tester.tap(find.byTooltip('设置'));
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
    expect(find.byTooltip('打开菜单抽屉'), findsOneWidget);
    expect(find.text('OASX · 外观'), findsOneWidget);
    expect(find.text('深色'), findsOneWidget);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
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
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('independent page has no main navigation or back button', (
    tester,
  ) async {
    await openApp(
      tester,
      const Size(390, 844),
      initialScreen: EntryScreen.login,
    );
    expect(find.text('登录 OAS'), findsOneWidget);
    expect(appRouter(tester).currentPath, '/login');
    expect(find.byType(TextFormField), findsNWidgets(3));
    expect(find.byType(BackButton), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.text('首次配置'));
    await tester.pumpAndSettle();
    expect(find.text('首次配置'), findsOneWidget);
    expect(appRouter(tester).currentPath, '/onboarding');
    expect(appRouter(tester).stack, hasLength(2));
    await tester.tap(find.text('打开演示'));
    await tester.pumpAndSettle();
    expect(appRouter(tester).currentPath, '/homeview');
    expect(appRouter(tester).stack, hasLength(2));
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('closing configuration returns to the existing home skeleton', (
    tester,
  ) async {
    await openApp(tester, const Size(1440, 900));
    await tester.tap(find.byTooltip('停止'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('设置'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('连接'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('设置 OAS 地址'));
    await tester.pumpAndSettle();
    expect(find.text('首次配置'), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);

    await tester.tap(find.text('完成'));
    await tester.pumpAndSettle();
    expect(find.text('OASX · 连接'), findsOneWidget);
    await tester.tap(find.text('oas1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('总览'));
    await tester.pumpAndSettle();
    expect(find.text('已停止 · oas1'), findsOneWidget);
  });

  testWidgets('没有自定义壁纸时背景保持主题渐变', (tester) async {
    final renderer = _ControlledWallpaperRenderer();
    await openApp(
      tester,
      const Size(1200, 800),
      overrides: [wallpaperRendererProvider.overrideWithValue(renderer)],
    );

    expect(renderer.requests, isEmpty);
    expect(_wallpaperBackdrop(tester).picture, isNull);
  });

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
