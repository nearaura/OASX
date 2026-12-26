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
  testWidgets('wide layout uses the global dusk theme without liquid glass', (
    tester,
  ) async {
    await openApp(tester, const Size(1200, 800));
    final context = tester.element(find.text('调度器'));
    expect(Theme.of(context).colorScheme.primary, const Color(0xff755d9f));
    expect(Theme.of(context).colorScheme.surface, const Color(0xfff5f2fc));
    expect(find.byType(LiquidSurface), findsNothing);
  });

  testWidgets(
    'secondary menu uses compact rows, icons, and selected text styling',
    (tester) async {
      await openApp(tester, const Size(1440, 900), initialPath: '/homeview');
      final secondary = find.byKey(const ValueKey('secondary-menu'));
      final selectedButton = find.descendant(
        of: secondary,
        matching: find.widgetWithText(TextButton, '主页'),
      );
      expect(selectedButton, findsOneWidget);
      expect(tester.getSize(selectedButton).height, 32);
      final selectedText = tester.widget<Text>(
        find.descendant(of: selectedButton, matching: find.text('主页')),
      );
      expect(selectedText.style?.fontWeight, FontWeight.w700);
      expect(selectedText.style?.fontSize, 14);
      expect(
        tester.widget<TextButton>(selectedButton).style?.backgroundColor,
        isNull,
      );

      final leafButton = find.descendant(
        of: secondary,
        matching: find.widgetWithText(TextButton, '工具'),
      );
      expect(tester.getSize(leafButton).height, 32);
      final leafText = tester.widget<Text>(
        find.descendant(of: leafButton, matching: find.text('工具')),
      );
      expect(leafText.style?.fontWeight, FontWeight.w400);
      expect(leafText.style?.fontSize, 14);
      expect(
        find.descendant(
          of: leafButton,
          matching: find.byIcon(
            AppIcons.resolve(AppIcons.tool, SubmenuIconStyle.semiBold),
          ),
        ),
        findsOneWidget,
      );

      final branchButton = find.descendant(
        of: secondary,
        matching: find.widgetWithText(TextButton, '组件'),
      );
      expect(tester.getSize(branchButton).height, 32);
      expect(
        find.descendant(
          of: branchButton,
          matching: find.byIcon(AppIcons.expand),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: branchButton, matching: find.byType(IconButton)),
        findsNothing,
      );
    },
  );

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
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('secondary-menu')),
        matching: find.widgetWithText(TextButton, '日常'),
      ),
    );
    await tester.pumpAndSettle();
    expect(router.currentPath, oas2);
    expect(find.text('重启'), findsOneWidget);
    await tester.tap(find.text('重启'));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/instances/oas1/argsview/restart');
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

  testWidgets(
    'primary menu keeps Material icons while submenu follows the icon style',
    (tester) async {
      await openApp(tester, const Size(1440, 900), initialPath: '/homeview');
      final primary = find.byKey(const ValueKey('primary-menu'));
      final primaryIcons = [
        find.descendant(of: primary, matching: find.byIcon(Icons.home_rounded)),
        find.descendant(of: primary, matching: find.byIcon(Icons.play_circle)),
        find.descendant(of: primary, matching: find.byIcon(Icons.settings)),
      ];
      expect(
        find.descendant(of: primary, matching: find.byIcon(Icons.home_rounded)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: primary, matching: find.byIcon(Icons.play_circle)),
        findsNWidgets(2),
      );
      expect(
        find.descendant(of: primary, matching: find.byIcon(Icons.settings)),
        findsOneWidget,
      );
      expect(tester.widget<Icon>(primaryIcons.first).color, isNull);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(OasxApp)),
      );
      await container
          .read(appearanceProvider.notifier)
          .selectSubmenuIconStyle(SubmenuIconStyle.filled);
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: primary, matching: find.byIcon(Icons.home_rounded)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: primary, matching: find.byIcon(Icons.play_circle)),
        findsNWidgets(2),
      );
      expect(
        find.descendant(of: primary, matching: find.byIcon(Icons.settings)),
        findsOneWidget,
      );
      final secondary = find.byKey(const ValueKey('secondary-menu'));
      final filledHome = AppIcons.resolve(
        AppIcons.home,
        SubmenuIconStyle.filled,
      );
      expect(
        find.descendant(of: primary, matching: find.byIcon(filledHome)),
        findsNothing,
      );
      expect(
        find.descendant(of: secondary, matching: find.byIcon(filledHome)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: secondary, matching: find.byIcon(AppIcons.home)),
        findsNothing,
      );
    },
  );

  testWidgets(
    'wide branch rows toggle without navigating and leaf rows navigate',
    (tester) async {
      await openApp(
        tester,
        const Size(1440, 900),
        initialPath: '/instances/oas1/overview',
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
      expect(router.currentPath, '/instances/oas1/overview');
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
      expect(router.currentPath, '/instances/oas1/overview');
      expect(
        find.descendant(of: secondary, matching: find.byKey(childKey)),
        findsNothing,
      );

      await tester.tap(tasksRow);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(childKey));
      await tester.pumpAndSettle();
      expect(router.currentPath, '/instances/oas1/argsview/restart');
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
      expect(router.currentPath, '/instances/oas1/argsview/restart');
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
      expect(router.currentPath, '/componentsubmenuview');
    },
  );

  testWidgets(
    'medium branch rows toggle and keep the drawer while leaf rows navigate',
    (tester) async {
      await openApp(
        tester,
        const Size(820, 900),
        initialPath: '/instances/oas1/overview',
      );
      final router = appRouter(tester);
      await tester.tap(find.byTooltip('打开菜单抽屉'));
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
      expect(router.currentPath, '/instances/oas1/overview');
      expect(scaffold.isDrawerOpen, isTrue);
      expect(
        find.descendant(of: secondary, matching: find.byKey(childKey)),
        findsOneWidget,
      );

      await tester.tap(tasksRow);
      await tester.pumpAndSettle();
      expect(router.currentPath, '/instances/oas1/overview');
      expect(scaffold.isDrawerOpen, isTrue);
      expect(
        find.descendant(of: secondary, matching: find.byKey(childKey)),
        findsNothing,
      );

      await tester.tap(tasksRow);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(childKey));
      await tester.pumpAndSettle();
      expect(router.currentPath, '/instances/oas1/argsview/restart');
      expect(scaffold.isDrawerOpen, isFalse);

      await tester.tap(find.byTooltip('打开菜单抽屉'));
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
    await openApp(tester, const Size(390, 844), initialPath: '/menu/oas1');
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
    expect(router.currentPath, '/menu/oas1');
    expect(
      find.descendant(of: secondary, matching: find.byKey(childKey)),
      findsOneWidget,
    );

    await tester.tap(tasksRow);
    await tester.pumpAndSettle();
    expect(router.currentPath, '/menu/oas1');
    expect(
      find.descendant(of: secondary, matching: find.byKey(childKey)),
      findsNothing,
    );

    await tester.tap(tasksRow);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(childKey));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/instances/oas1/argsview/restart');

    await tester.tap(find.widgetWithText(NavigationDestination, '菜单'));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/menu');
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('primary-menu')),
        matching: find.text('oas1'),
      ),
    );
    await tester.pumpAndSettle();
    expect(router.currentPath, '/menu/oas1');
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
    expect(router.currentPath, '/menu/oas1');
    expect(
      find.descendant(of: reentered, matching: find.byKey(childKey)),
      findsNothing,
    );

    await tester.tap(find.widgetWithText(NavigationDestination, '主视图'));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/instances/oas1/argsview/restart');
    await tester.tap(find.widgetWithText(NavigationDestination, '菜单'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('primary-menu')),
        matching: find.text('oas1'),
      ),
    );
    await tester.pumpAndSettle();
    expect(router.currentPath, '/menu/oas1');
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('secondary-menu')),
        matching: find.byKey(childKey),
      ),
      findsNothing,
    );
  });

  testWidgets('narrow leaf row with > enters the leaf', (tester) async {
    await openApp(tester, const Size(390, 844), initialPath: '/menu/home');
    final router = appRouter(tester);
    final toolsRow = find.widgetWithText(TextButton, '工具');
    expect(
      find.descendant(of: toolsRow, matching: find.byIcon(AppIcons.disclosure)),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('submenu-indicator-tools')));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/toolview');
  });

  testWidgets('branch expansion is stored per primary menu', (tester) async {
    await openApp(tester, const Size(1440, 900), initialPath: '/homeview');
    final router = appRouter(tester);
    final secondary = find.byKey(const ValueKey('secondary-menu'));
    await tester.tap(
      find.descendant(
        of: secondary,
        matching: find.widgetWithText(TextButton, '组件'),
      ),
    );
    await tester.pumpAndSettle();
    expect(router.currentPath, '/homeview');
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
    expect(router.currentPath, '/homeview');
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
        initialPath: '/instances/oas1/argsview/restart',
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
      expect(router.currentPath, '/instances/oas1/argsview/restart');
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
      expect(selectedText.style?.fontWeight, FontWeight.w700);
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

  testWidgets(
    'task definition card fixes device, overview, search, and config entry',
    (tester) async {
      await openApp(
        tester,
        const Size(1440, 900),
        initialPath: '/instances/oas1/overview',
      );
      final router = appRouter(tester);
      final secondary = find.byKey(const ValueKey('secondary-menu'));
      expect(
        find.descendant(
          of: secondary,
          matching: find.byKey(const ValueKey('task-device-header')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: secondary, matching: find.text('LDPlayer')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: secondary, matching: find.text('127.0.0.1:5555')),
        findsOneWidget,
      );
      final deviceIcon = find.descendant(
        of: secondary,
        matching: find.byKey(const ValueKey('task-device-icon')),
      );
      expect(deviceIcon, findsOneWidget);
      expect(
        (tester.widget<Image>(deviceIcon).image as AssetImage).assetName,
        'assets/icons/ldplayer.png',
      );
      expect(
        find.descendant(of: secondary, matching: find.text('连接设备')),
        findsNothing,
      );
      expect(
        find.descendant(of: secondary, matching: find.text('在线')),
        findsNothing,
      );
      expect(
        tester
            .widget<Semantics>(
              find.descendant(
                of: secondary,
                matching: find.byKey(const ValueKey('task-device-header')),
              ),
            )
            .properties
            .label,
        contains('在线'),
      );
      final statusDot = find.descendant(
        of: secondary,
        matching: find.byKey(const ValueKey('task-device-status')),
      );
      expect(tester.getSize(statusDot), const Size(6, 6));
      final searchField = tester.widget<TextField>(
        find.byKey(const ValueKey('task-definition-search')),
      );
      expect(searchField.decoration?.hintText, '搜索实例 / 分组');
      expect(searchField.style?.fontSize, 10);
      expect(searchField.decoration?.hintStyle?.fontSize, 10);
      expect(
        tester
            .getSize(find.byKey(const ValueKey('task-definition-search')))
            .height,
        28,
      );
      expect(
        tester
            .getSize(find.byKey(const ValueKey('task-definition-search')))
            .width,
        greaterThan(92),
      );
      final theme = Theme.of(
        tester.element(find.byKey(const ValueKey('task-definition-search'))),
      );
      final expectedControlFill = theme.colorScheme.onSurface.withValues(
        alpha: 0.06,
      );
      final expectedControlBorder = theme.colorScheme.onSurface.withValues(
        alpha: 0.14,
      );
      expect(searchField.decoration?.fillColor, expectedControlFill);
      expect(
        (searchField.decoration?.enabledBorder as OutlineInputBorder)
            .borderSide
            .color,
        expectedControlBorder,
      );
      final configButton = find.byKey(const ValueKey('task-config-entry'));
      expect(
        tester.getRect(configButton).right,
        closeTo(tester.getRect(secondary).right - 12, 1),
      );
      final configStyle = tester.widget<IconButton>(configButton).style!;
      expect(
        configStyle.backgroundColor?.resolve(const {}),
        expectedControlFill,
      );
      final configShape =
          configStyle.shape?.resolve(const {}) as RoundedRectangleBorder?;
      expect(configShape?.side.color, expectedControlBorder);
      expect(
        find.descendant(of: secondary, matching: find.byTooltip('任务配置')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: secondary,
          matching: find.byKey(const ValueKey('task-definition-overview')),
        ),
        findsOneWidget,
      );
      for (final label in ['日常', '御魂', '结界与探索', '未分组']) {
        expect(
          find.descendant(of: secondary, matching: find.text(label)),
          findsOneWidget,
          reason: label,
        );
      }
      expect(
        find.descendant(
          of: secondary,
          matching: find.byKey(const ValueKey('submenu-row-daily')),
        ),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('task-config-entry')), findsOneWidget);
      final dailyGroupRow = find.descendant(
        of: secondary,
        matching: find.widgetWithText(TextButton, '日常'),
      );
      await tester.tap(dailyGroupRow);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: secondary,
          matching: find.byKey(const ValueKey('submenu-row-daily_extra')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: secondary, matching: find.text('日常任务@extra')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: secondary, matching: find.text('日常任务@default')),
        findsNothing,
      );
      expect(
        find.descendant(of: secondary, matching: find.text('日常任务')),
        findsOneWidget,
      );
      await tester.tap(dailyGroupRow);
      await tester.pumpAndSettle();

      final search = find.byKey(const ValueKey('task-definition-search'));
      await tester.enterText(search, '重启');
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: secondary,
          matching: find.byKey(const ValueKey('submenu-row-restart')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: secondary, matching: find.text('御魂')),
        findsNothing,
      );
      expect(router.currentPath, '/instances/oas1/overview');

      await tester.tap(
        find.byKey(const ValueKey('task-definition-search-clear')),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: secondary,
          matching: find.byKey(const ValueKey('submenu-row-restart')),
        ),
        findsNothing,
      );

      await tester.enterText(search, '御魂');
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: secondary,
          matching: find.byKey(const ValueKey('submenu-row-patrol')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: secondary, matching: find.text('日常')),
        findsNothing,
      );
      expect(router.currentPath, '/instances/oas1/overview');

      await tester.tap(
        find.byKey(const ValueKey('task-definition-search-clear')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(search, '不存在');
      await tester.pumpAndSettle();
      expect(find.text('没有匹配的分组或任务'), findsOneWidget);
      expect(
        find.descendant(
          of: secondary,
          matching: find.byKey(const ValueKey('task-definition-overview')),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('task-config-entry')), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('task-definition-search-clear')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(search, '小猫咪');
      await tester.pumpAndSettle();
      final catRow = find.byKey(const ValueKey('submenu-row-cat'));
      expect(catRow, findsOneWidget);
      final catButton = tester.widget<TextButton>(catRow);
      expect(
        catButton.style?.foregroundColor?.resolve({}),
        OasxColors.of(tester.element(secondary)).textDisabled,
      );

      await tester.tap(
        find.byKey(const ValueKey('task-definition-search-clear')),
      );
      await tester.pumpAndSettle();
      await tester.tap(dailyGroupRow);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: secondary,
          matching: find.byKey(const ValueKey('submenu-row-restart')),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('task-config-entry')));
      await tester.pumpAndSettle();
      expect(router.currentPath, '/instances/oas1/taskconfigview');
      expect(find.byType(TaskConfigView), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      expect(find.byKey(const ValueKey('task-config-return')), findsOneWidget);
      expect(
        find.descendant(
          of: secondary,
          matching: find.byKey(const ValueKey('task-device-header')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: secondary,
          matching: find.byKey(const ValueKey('submenu-row-restart')),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('task-config-return')));
      await tester.pumpAndSettle();
      expect(router.currentPath, '/instances/oas1/overview');
      expect(find.byType(TaskConfigView), findsNothing);
      expect(
        find.descendant(
          of: secondary,
          matching: find.byKey(const ValueKey('submenu-row-restart')),
        ),
        findsOneWidget,
      );
      expect(find.text('调度器'), findsOneWidget);
      expect(find.text('日志'), findsOneWidget);
    },
  );

  testWidgets('task toolbar colors follow the dark theme surface text', (
    tester,
  ) async {
    await openApp(
      tester,
      const Size(1440, 900),
      initialPath: '/instances/oas1/overview',
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OasxApp)),
    );
    await container
        .read(settingsProvider.notifier)
        .setThemeMode(ThemeMode.dark);
    await tester.pumpAndSettle();

    final search = find.byKey(const ValueKey('task-definition-search'));
    final searchField = tester.widget<TextField>(search);
    final theme = Theme.of(tester.element(search));
    expect(theme.brightness, Brightness.dark);
    expect(
      searchField.decoration?.fillColor,
      theme.colorScheme.onSurface.withValues(alpha: 0.06),
    );
    expect(
      (searchField.decoration?.enabledBorder as OutlineInputBorder)
          .borderSide
          .color,
      theme.colorScheme.onSurface.withValues(alpha: 0.14),
    );

    final config = find.byKey(const ValueKey('task-config-entry'));
    final style = tester.widget<IconButton>(config).style!;
    expect(
      style.backgroundColor?.resolve(const {}),
      theme.colorScheme.onSurface.withValues(alpha: 0.06),
    );
    final shape = style.shape?.resolve(const {}) as RoundedRectangleBorder?;
    expect(
      shape?.side.color,
      theme.colorScheme.onSurface.withValues(alpha: 0.14),
    );
  });

  testWidgets('submenu right edge resizes between 180 and 200 dp', (
    tester,
  ) async {
    await openApp(tester, const Size(1440, 900));
    final resizer = find.byKey(const ValueKey('submenu-width-resizer'));
    final sidebar = find
        .ancestor(of: resizer, matching: find.byType(Stack))
        .first;
    final initialWidth = tester.getSize(sidebar).width;

    await tester.drag(resizer, const Offset(20, 0));
    await tester.pumpAndSettle();
    expect(tester.getSize(sidebar).width, initialWidth + 20);

    await tester.drag(resizer, const Offset(40, 0));
    await tester.pumpAndSettle();
    expect(tester.getSize(sidebar).width, initialWidth + 20);

    await tester.drag(resizer, const Offset(-40, 0));
    await tester.pumpAndSettle();
    expect(tester.getSize(sidebar).width, initialWidth);
  });

  testWidgets('offline task device keeps its icon and omits the online dot', (
    tester,
  ) async {
    await openApp(
      tester,
      const Size(1440, 900),
      initialPath: '/instances/oas2/overview',
    );
    final secondary = find.byKey(const ValueKey('secondary-menu'));
    expect(
      find.descendant(of: secondary, matching: find.text('Pixel 9')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: secondary, matching: find.text('192.168.1.24:5555')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<Semantics>(
            find.descendant(
              of: secondary,
              matching: find.byKey(const ValueKey('task-device-header')),
            ),
          )
          .properties
          .label,
      contains('离线'),
    );
    expect(
      find.descendant(
        of: secondary,
        matching: find.byIcon(AppIcons.disconnected),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: secondary,
        matching: find.byKey(const ValueKey('task-device-status')),
      ),
      findsNothing,
    );
  });

  testWidgets(
    'disabled selected task rows keep the theme color and selected weight',
    (tester) async {
      await openApp(
        tester,
        const Size(1440, 900),
        initialPath: '/instances/oas1/argsview/cat',
      );
      final secondary = find.byKey(const ValueKey('secondary-menu'));
      expect(
        find.descendant(of: secondary, matching: find.byType(Switch)),
        findsNothing,
      );
      expect(
        find.descendant(of: secondary, matching: find.text('运行中')),
        findsNothing,
      );
      await tester.enterText(
        find.byKey(const ValueKey('task-definition-search')),
        '小猫咪',
      );
      await tester.pumpAndSettle();
      final catRow = find.descendant(
        of: secondary,
        matching: find.byKey(const ValueKey('submenu-row-cat')),
      );
      final button = tester.widget<TextButton>(catRow);
      expect(
        button.style?.foregroundColor?.resolve({}),
        OasxColors.of(tester.element(secondary)).textDisabled,
      );
      final label = tester.widget<Text>(
        find.descendant(of: catRow, matching: find.text('小猫咪')),
      );
      expect(label.style?.fontWeight, FontWeight.w700);
    },
  );

  testWidgets('same-template instances open their stable ids', (tester) async {
    await openApp(
      tester,
      const Size(1440, 900),
      initialPath: '/instances/oas1/overview',
    );
    final router = appRouter(tester);
    final secondary = find.byKey(const ValueKey('secondary-menu'));
    await tester.tap(
      find.descendant(
        of: secondary,
        matching: find.widgetWithText(TextButton, '御魂'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: secondary,
        matching: find.byKey(const ValueKey('submenu-row-patrol_xx1')),
      ),
    );
    await tester.pumpAndSettle();
    expect(router.currentPath, '/instances/oas1/argsview/patrol_xx1');
    await tester.tap(
      find.descendant(
        of: secondary,
        matching: find.byKey(const ValueKey('submenu-row-patrol_xx2')),
      ),
    );
    await tester.pumpAndSettle();
    expect(router.currentPath, '/instances/oas1/argsview/patrol_xx2');
  });

  testWidgets('task config dialogs create scheme, group, and instance', (
    tester,
  ) async {
    await openApp(
      tester,
      const Size(1440, 900),
      initialPath: '/instances/oas1/taskconfigview',
    );
    final router = appRouter(tester);
    final page = find.byType(TaskConfigView);
    final container = ProviderScope.containerOf(tester.element(page));
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('secondary-menu')),
        matching: find.byKey(const ValueKey('task-device-header')),
      ),
      findsOneWidget,
    );
    final schemeSelector = find.byKey(const ValueKey('task-scheme-selector'));
    final tree = find.byKey(const ValueKey('task-config-tree'));
    expect(find.descendant(of: tree, matching: schemeSelector), findsNothing);
    expect(
      tester.getTopLeft(schemeSelector).dy,
      lessThan(tester.getTopLeft(tree).dy),
    );
    expect(find.descendant(of: tree, matching: find.text('常用')), findsNothing);
    expect(
      find.descendant(of: tree, matching: find.text('日常')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('task-scheme-add')));
    await tester.pumpAndSettle();
    final schemeDialog = find.byType(Dialog);
    expect(
      find.descendant(of: schemeDialog, matching: find.text('添加显示方案')),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const ValueKey('task-scheme-name')),
      '联动方案',
    );
    await tester.pump();
    await tester.tap(
      find.descendant(
        of: schemeDialog,
        matching: find.widgetWithText(FilledButton, '创建'),
      ),
    );
    await tester.pumpAndSettle();
    var state = container.read(tasksInstancesProvider('oas1'));
    expect(state.schemes, hasLength(4));
    expect(state.currentScheme?.name, '联动方案');
    expect(state.currentScheme?.groups, isEmpty);

    await tester.tap(find.byKey(const ValueKey('task-add-group')));
    await tester.pumpAndSettle();
    final groupDialog = find.byType(Dialog);
    expect(
      find.descendant(of: groupDialog, matching: find.text('添加分组')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('task-name-input')), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: groupDialog,
        matching: find.widgetWithText(FilledButton, '创建'),
      ),
    );
    await tester.pumpAndSettle();
    state = container.read(tasksInstancesProvider('oas1'));
    expect(state.currentScheme?.groups, hasLength(1));
    expect(state.currentScheme!.groups.first.name, '新分组');

    await tester.tap(find.byKey(const ValueKey('task-add-instance')));
    await tester.pumpAndSettle();
    final instanceDialog = find.byType(Dialog);
    expect(
      find.descendant(of: instanceDialog, matching: find.text('添加任务实例')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('task-instance-name-input')),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(
        of: instanceDialog,
        matching: find.widgetWithText(FilledButton, '创建'),
      ),
    );
    await tester.pumpAndSettle();
    state = container.read(tasksInstancesProvider('oas1'));
    expect(state.instances, hasLength(16));
    final created = state.instances.firstWhere(
      (instance) => instance.id.startsWith('task_'),
    );
    expect(created.enabled, isFalse);
    expect(state.groupIdForTask(state.currentScheme!, created.id), isNull);
    expect(router.currentPath, '/instances/oas1/taskconfigview');
    expect(find.byType(TaskConfigView), findsOneWidget);
  });

  testWidgets(
    'default scheme deletion reaches the backend and reports rejection',
    (tester) async {
      await openApp(
        tester,
        const Size(1440, 900),
        initialPath: '/instances/oas1/taskconfigview',
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(TaskConfigView)),
      );
      await tester.tap(find.byKey(const ValueKey('task-scheme-more')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('删除方案'));
      await tester.pumpAndSettle();
      expect(find.text('删除显示方案「默认方案」？'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.widgetWithText(FilledButton, '删除'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('默认显示方案不能删除'), findsOneWidget);
      final state = container.read(tasksInstancesProvider('oas1'));
      expect(state.schemes, hasLength(3));
      expect(state.schemeById('default'), isNotNull);
      expect(state.currentSchemeId, 'default');
      await tester.pump(const Duration(seconds: 2));
    },
  );

  testWidgets(
    'task config group order and instance row controls update state',
    (tester) async {
      await openApp(
        tester,
        const Size(1440, 900),
        initialPath: '/instances/oas1/taskconfigview',
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(TaskConfigView)),
      );
      await tester.tap(
        find.byKey(const ValueKey('task-group-up-default_realm')),
      );
      await tester.pumpAndSettle();
      var state = container.read(tasksInstancesProvider('oas1'));
      expect(state.currentScheme!.groups.map((group) => group.id), [
        'default_daily',
        'default_realm',
        'default_soul',
      ]);

      await tester.tap(
        find.byKey(const ValueKey('task-instance-switch-daily')),
      );
      await tester.pumpAndSettle();
      state = container.read(tasksInstancesProvider('oas1'));
      expect(state.instanceById('daily')!.enabled, isFalse);

      await tester.tap(find.byKey(const ValueKey('task-instance-more-daily')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('重命名实例'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('task-instance-name-daily')),
        'extra',
      );
      await tester.pump();
      expect(find.text('同一模板下已存在该实例名'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('task-instance-name-daily')),
        '改过的日常',
      );
      await tester.pump();
      expect(find.text('同一模板下已存在该实例名'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('task-instance-save-daily')));
      await tester.pumpAndSettle();
      state = container.read(tasksInstancesProvider('oas1'));
      expect(state.instanceById('daily')!.instanceName, '改过的日常');

      await tester.tap(find.byKey(const ValueKey('task-instance-more-daily')));
      await tester.pumpAndSettle();
      final moveToSoul = find.descendant(
        of: find.byType(PopupMenuItem<String>),
        matching: find.text('御魂'),
      );
      expect(moveToSoul, findsOneWidget);
      await tester.tap(moveToSoul);
      await tester.pumpAndSettle();
      state = container.read(tasksInstancesProvider('oas1'));
      expect(
        state.groupIdForTask(state.currentScheme!, 'daily'),
        'default_soul',
      );
    },
  );

  testWidgets('deleting a running task instance warns before removal', (
    tester,
  ) async {
    await openApp(
      tester,
      const Size(1440, 900),
      initialPath: '/instances/oas1/taskconfigview',
    );
    await tester.tap(find.byKey(const ValueKey('task-instance-more-restart')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('删除实例'));
    await tester.pumpAndSettle();
    expect(find.text('删除任务实例「重启」？'), findsOneWidget);
    expect(find.text('该实例正在运行。'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.widgetWithText(TextButton, '取消'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(find.text('删除任务实例「重启」？'), findsNothing);
  });

  testWidgets('default instance deletion reaches the backend and is rejected', (
    tester,
  ) async {
    await openApp(
      tester,
      const Size(1440, 900),
      initialPath: '/instances/oas1/taskconfigview',
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(TaskConfigView)),
    );
    await tester.tap(find.byKey(const ValueKey('task-instance-more-daily')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('删除实例'));
    await tester.pumpAndSettle();
    expect(find.text('删除任务实例「日常任务」？'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.widgetWithText(FilledButton, '删除'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('默认任务实例不能删除'), findsOneWidget);
    final state = container.read(tasksInstancesProvider('oas1'));
    expect(state.instanceById('daily'), isNotNull);
    expect(
      state.currentScheme!.groups
          .firstWhere((group) => group.id == 'default_daily')
          .taskIds,
      contains('daily'),
    );
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('task config edit opens the existing instance settings', (
    tester,
  ) async {
    await openApp(
      tester,
      const Size(1440, 900),
      initialPath: '/instances/oas1/taskconfigview',
    );
    final router = appRouter(tester);
    await tester.tap(find.byKey(const ValueKey('task-instance-more-daily')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('编辑调度与参数'));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/instances/oas1/argsview/daily');
    expect(find.text('oas1 · 日常任务'), findsOneWidget);
  });

  testWidgets('task config page fits the narrow layout', (tester) async {
    await openApp(
      tester,
      const Size(390, 844),
      initialPath: '/instances/oas1/taskconfigview',
    );
    expect(find.byType(TaskConfigView), findsOneWidget);
    expect(find.byKey(const ValueKey('task-config-return')), findsOneWidget);
    expect(find.byKey(const ValueKey('task-scheme-selector')), findsOneWidget);
  });

  test('task config route metadata names the page', () {
    expect(TaskConfigView.path, 'instances/:instanceId/taskconfigview');
    final meta = TaskConfigView.routeMeta[MainDestination.metaKey]!;
    expect(meta.id, 'taskconfig');
    expect(meta.label, 'taskConfigTitle');
    expect(meta.title, 'taskConfigTitle');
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
