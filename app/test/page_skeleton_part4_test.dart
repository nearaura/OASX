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

// 有界 settle：动画普遍 ≤ 400ms，无限 pumpAndSettle 会把单条测试拖到 2–3s。见 docs/architecture.md$2.6
Future<void> settle(
  WidgetTester tester, [
  Duration budget = const Duration(milliseconds: 600),
]) async {
  await tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    budget,
  );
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
      await settle(tester);
      var state = container.read(tasksInstancesProvider('oas1'));
      expect(state.currentScheme!.groups.map((group) => group.id), [
        'default_daily',
        'default_realm',
        'default_soul',
      ]);
      await tester.tap(
        find.byKey(const ValueKey('task-instance-switch-daily')),
      );
      await settle(tester);
      state = container.read(tasksInstancesProvider('oas1'));
      expect(state.instanceById('daily')!.enabled, isFalse);
      await tester.tap(find.byKey(const ValueKey('task-instance-more-daily')));
      await settle(tester);
      await tester.tap(find.text('重命名实例'));
      await settle(tester);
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
      await settle(tester);
      state = container.read(tasksInstancesProvider('oas1'));
      expect(state.instanceById('daily')!.instanceName, '改过的日常');
      await tester.tap(find.byKey(const ValueKey('task-instance-more-daily')));
      await settle(tester);
      final moveToSoul = find.descendant(
        of: find.byType(PopupMenuItem<String>),
        matching: find.text('御魂'),
      );
      expect(moveToSoul, findsOneWidget);
      await tester.tap(moveToSoul);
      await settle(tester);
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
    await settle(tester);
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
