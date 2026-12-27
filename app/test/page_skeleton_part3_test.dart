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
