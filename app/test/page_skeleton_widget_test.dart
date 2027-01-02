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
import 'package:oasx/themes/submenu_icon_style.dart';
import 'package:oasx/themes/theme_library.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';
import 'package:oasx/ui/common/wallpaper/wallpaper_backdrop.dart';
import 'package:oasx/ui/common/wallpaper/wallpaper_providers.dart';
import 'package:oasx/ui/config/args_view.dart';
import 'package:oasx/ui/connection/login_page.dart';
import 'package:oasx/ui/home/home_view.dart';
import 'package:oasx/ui/onboarding/onboarding_page.dart';
import 'package:oasx/ui/settings/settings_widgets.dart';
import 'package:oasx/ui/skeleton/gate/gate.dart';
import 'package:oasx/ui/skeleton/router/app_router.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:oasx/ui/themes/backdrop.dart';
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
  bool freezeAnimations = true,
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
    freezeAnimations
        ? MediaQuery(
            data: MediaQueryData.fromView(tester.view)
                .copyWith(disableAnimations: true),
            child: app,
          )
        : app,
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
      await openApp(
        tester,
        const Size(1440, 900),
        initialPath: '/app/homeview',
      );
      final secondary = find.byKey(const ValueKey('secondary-menu'));
      final selectedButton = find.descendant(
        of: secondary,
        matching: find.widgetWithText(TextButton, '中控台'),
      );
      expect(selectedButton, findsOneWidget);
      expect(find.text('主页'), findsOneWidget);
      expect(find.text('中控台'), findsOneWidget);
      expect(tester.getSize(selectedButton).height, 32);
      final selectedText = tester.widget<Text>(
        find.descendant(of: selectedButton, matching: find.text('中控台')),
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
      initialPath: '/app/settings/appearanceview',
      wallpaperAccent: const Color(0xff4b67b4),
    );
    expect(find.byType(GlassTabBar), findsOneWidget);
    final accentTile = find.widgetWithText(SettingsTile, '配色').hitTestable();
    await tester.scrollUntilVisible(
      accentTile,
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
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
    expect(find.byType(GlassTabBar), findsOneWidget);
    expect(
      Theme.of(tester.element(accentTile)).colorScheme.primary,
      const Color(0xff4b67b4),
    );
  });

  testWidgets('modal dialog clears and restores the viewed session target', (
    tester,
  ) async {
    await openApp(tester, const Size(1200, 800));
    final appContext = tester.element(find.byType(OasxApp));
    final container = ProviderScope.containerOf(appContext);
    await container.read(notificationsProvider.future);
    container
        .read(navigationProvider.notifier)
        .open('/app/instances/oas1/argsview/daily');
    await tester.pumpAndSettle();
    expect(
      container.read(notificationsProvider).requireValue.viewedSessionId,
      'daily',
    );
    final pageContext = tester.element(find.byType(ArgsView));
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
      'daily',
    );
    ProviderScope.containerOf(tester.element(find.byType(OasxApp)))
        .read(navigationProvider.notifier)
        .open('/app/settings/generalview');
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
        initialPath: '/app/notificationtestview',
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
      for (final label in ['触发任务失败', '触发待审批', '触发任务完成', '触发提问']) {
        await tester.tap(find.text(label));
        await tester.pump();
      }
      expect(container.read(notificationsProvider).requireValue.unreadCount, 4);
      await tester.tap(find.text('任务已完成'));
      await tester.pumpAndSettle();
      expect(appRouter(tester).currentPath, '/app/instances/oas1/overview');
      expect(container.read(notificationsProvider).requireValue.unreadCount, 3);
      ProviderScope.containerOf(tester.element(find.byType(OasxApp)))
          .read(navigationProvider.notifier)
          .open('/app/notificationtestview');
      await tester.pumpAndSettle();
      await notifications.updatePreferences(
        (_) => const NoticePreferences(enabled: false),
      );
      await tester.tap(find.text('触发操作轻提示'));
      await tester.pumpAndSettle();
      expect(find.text('操作已保存'), findsOneWidget);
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
      await tester.tap(find.text('申请模态许可'));
      await tester.tap(find.text('申请模态许可'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('模态许可测试'), findsOneWidget);
      await tester.tap(find.text('关闭'));
      await tester.pumpAndSettle();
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
    const oas1 = '/app/instances/oas1/argsview/daily';
    const oas2 = '/app/instances/oas2/argsview/daily';
    await openApp(tester, const Size(1440, 900), initialPath: oas2);
    final router = appRouter(tester);
    expect(router.currentPath, oas2);
    expect(find.text('oas2 · 日常任务'), findsOneWidget);
    expect(find.text('OASX / OAS2 / 参数'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'draft for oas2');
    await tester.tap(find.text('oas1'));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/instances/oas1/overview');
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('secondary-menu')),
        matching: find.widgetWithText(TextButton, '日常'),
      ),
    );
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/instances/oas1/overview');
    final restartMenu = find.byKey(const ValueKey('submenu-label-restart'));
    expect(restartMenu, findsOneWidget);
    await tester.tap(restartMenu);
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/instances/oas1/argsview/restart');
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
      initialPath: '/app/settings/appearanceview',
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

  testWidgets('overview scheduler state survives leaving its instance view', (
    tester,
  ) async {
    await openApp(tester, const Size(1440, 900));
    final router = appRouter(tester);
    await tester.tap(find.byTooltip('停止'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('启动'), findsOneWidget);
    await tester.tap(find.text('oas2'));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/instances/oas2/overview');
    expect(find.byTooltip('停止'), findsOneWidget);
    await tester.tap(find.text('oas1'));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/instances/oas1/overview');
    expect(find.byTooltip('启动'), findsOneWidget);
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
