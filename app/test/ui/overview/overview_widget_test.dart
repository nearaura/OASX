import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/app.dart';
import 'package:oasx/l10n/locale_provider.dart';
import 'package:oasx/state/appearance_state.dart';
import 'package:oasx/state/overview/overview_details_state.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/state/tasks/tasks_state.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/themes/legacy_preferences.dart';
import 'package:oasx/themes/theme_library.dart';
import 'package:oasx/ui/skeleton/gate/gate.dart';
import 'package:oasx/ui/skeleton/router/app_router.dart';
import 'package:oasx/ui/themes/semantic_colors.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../store/support/storage_test_support.dart';

Future<void> openOverview(
  WidgetTester tester, {
  String instanceId = 'oas1',
  Size size = const Size(1440, 900),
}) async {
  final dispatcher = tester.binding.platformDispatcher;
  dispatcher.localeTestValue = const Locale('zh', 'CN');
  addTearDown(dispatcher.clearLocaleTestValue);
  dispatcher.defaultRouteNameTestValue = '/app/instances/$instanceId/overview';
  addTearDown(dispatcher.clearDefaultRouteNameTestValue);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final app = ProviderScope(
    overrides: [
      ...storageOverrides(),
      l10nReadyProvider.overrideWith((ref) async {}),
      storageMigrationProvider.overrideWithValue(migrateLegacyPreferences),
      userThemesProvider.overrideWith((ref) async => []),
      wallpaperAccentProvider.overrideWith((ref) async => null),
    ],
    child: const OasxApp(initialScreen: EntryScreen.main),
  );
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData.fromView(tester.view)
          .copyWith(disableAnimations: true),
      child: app,
    ),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  ProviderScope.containerOf(tester.element(find.byType(OasxApp)))
      .read(localeControllerProvider.notifier)
      .setLocale(const Locale('zh', 'CN'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('shared scheduler merges queued and waiting task sections', (
    tester,
  ) async {
    await openOverview(tester);
    final running = find.byKey(const ValueKey('overview-running-tasks'));
    final merged = find.byKey(const ValueKey('overview-merged-tasks'));
    final tasks = find.byKey(const ValueKey('overview-tasks'));
    expect(find.byKey(const ValueKey('overview-scheduler')), findsOneWidget);
    expect(running, findsOneWidget);
    expect(merged, findsOneWidget);
    expect(
      find.descendant(of: tasks, matching: find.byType(Scrollable)),
      findsOneWidget,
    );
    expect(
      tester.getRect(merged).bottom,
      closeTo(tester.getRect(tasks).bottom, .01),
    );
    expect(
      find.descendant(of: running, matching: find.text('重启')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: running,
        matching: find.byIcon(Icons.swap_vert_rounded),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: running,
        matching: find.widgetWithText(TextButton, '设置'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: merged, matching: find.text('队列中')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: merged, matching: find.text('等待中')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: merged, matching: find.text('悬赏封印')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: merged,
        matching: find.byIcon(Icons.swap_vert_rounded),
      ),
      findsWidgets,
    );
    expect(
      find.descendant(
        of: merged,
        matching: find.widgetWithText(TextButton, '设置'),
      ),
      findsWidgets,
    );
    expect(find.byTooltip('只看等待中的任务'), findsNothing);
    expect(find.byKey(const ValueKey('overview-preview')), findsNothing);
    await tester.tap(find.byTooltip('清空日志'));
    await tester.pumpAndSettle();
    expect(find.text('暂无日志'), findsOneWidget);
    final router = ProviderScope.containerOf(
      tester.element(find.byType(OasxApp)),
    ).read(appRouterProvider);
    await tester.tap(
      find.descendant(
        of: running,
        matching: find.widgetWithText(TextButton, '设置'),
      ),
    );
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/instances/oas1/argsview/restart');
  });

  testWidgets('task row controls use muted theme colors and compact spacing', (
    tester,
  ) async {
    await openOverview(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OasxApp)),
    );
    final merged = find.byKey(const ValueKey('overview-merged-tasks'));
    final running = find.byKey(const ValueKey('overview-running-tasks'));
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      await container.read(settingsProvider.notifier).setThemeMode(mode);
      await tester.pumpAndSettle();
      final colors = OasxColors.of(tester.element(merged));
      final reorder = find
          .descendant(
            of: merged,
            matching: find.byIcon(Icons.swap_vert_rounded),
          )
          .first;
      expect(tester.widget<Icon>(reorder).color, colors.textTertiary);

      final settingsText = find
          .descendant(of: merged, matching: find.text('设置'))
          .first;
      final settingsButton = find.ancestor(
        of: settingsText,
        matching: find.byType(TextButton),
      );
      expect(
        tester
            .widget<TextButton>(settingsButton)
            .style
            ?.foregroundColor
            ?.resolve({}),
        colors.textTertiary,
      );
      expect(
        DefaultTextStyle.of(tester.element(settingsText)).style.color,
        colors.textTertiary,
      );
      expect(
        tester.widget<Text>(settingsText).style?.color,
        colors.textTertiary,
      );

      final runningSettings = find
          .descendant(
            of: running,
            matching: find.widgetWithText(TextButton, '设置'),
          )
          .first;
      expect(
        tester
            .widget<TextButton>(runningSettings)
            .style
            ?.foregroundColor
            ?.resolve({}),
        colors.textTertiary,
      );
      expect(
        tester
            .widget<Text>(
              find.descendant(of: runningSettings, matching: find.text('设置')),
            )
            .style
            ?.color,
        colors.textTertiary,
      );

      expect(
        tester.getRect(settingsText).left - tester.getRect(reorder).right,
        closeTo(6, 0.5),
      );
    }
  });

  testWidgets('long task queue scrolls only inside the merged card', (
    tester,
  ) async {
    await openOverview(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OasxApp)),
    );
    final taskState = container.read(tasksInstancesProvider('oas1').notifier);
    for (var i = 0; i < 20; i++) {
      final created = taskState.duplicateInstance('daily_extra');
      expect(created.ok, isTrue);
      final enabled = taskState.setInstanceEnabled(created.createdId!, true);
      expect(enabled.ok, isTrue);
    }
    await tester.pumpAndSettle();

    final scheduler = find.byKey(const ValueKey('overview-scheduler'));
    final running = find.byKey(const ValueKey('overview-running-tasks'));
    final merged = find.byKey(const ValueKey('overview-merged-tasks'));
    final tasksPanel = find.byKey(const ValueKey('overview-tasks'));
    final mergedScrollable = find.descendant(
      of: merged,
      matching: find.byType(Scrollable),
    );
    expect(mergedScrollable, findsOneWidget);
    expect(
      find.descendant(of: tasksPanel, matching: find.byType(Scrollable)),
      findsOneWidget,
    );
    final position = tester.state<ScrollableState>(mergedScrollable).position;
    expect(position.maxScrollExtent, greaterThan(0));
    final schedulerRect = tester.getRect(scheduler);
    final runningRect = tester.getRect(running);
    final mergedRect = tester.getRect(merged);
    expect(mergedRect.bottom, closeTo(tester.getRect(tasksPanel).bottom, .01));

    await tester.dragFrom(
      tester.getTopLeft(mergedScrollable) + const Offset(20, 20),
      const Offset(0, -320),
    );
    await tester.pumpAndSettle();
    expect(position.pixels, greaterThan(0));
    expect(tester.getRect(scheduler), schedulerRect);
    expect(tester.getRect(running), runningRect);
    expect(tester.getRect(merged), mergedRect);
  });

  testWidgets('scheduler uses the original OASX indicator and power control', (
    tester,
  ) async {
    await openOverview(tester);
    final scheduler = find.byKey(const ValueKey('overview-scheduler'));

    expect(find.byTooltip('运行中 · oas1'), findsOneWidget);
    expect(find.byTooltip('停止'), findsOneWidget);
    final runningIndicator = tester.widget<SpinKitChasingDots>(
      find.byType(SpinKitChasingDots),
    );
    expect(runningIndicator.color, Colors.green);
    expect(runningIndicator.size, 22);
    expect(
      tester
          .widget<TickerMode>(
            find.byWidgetPredicate(
              (widget) =>
                  widget is TickerMode && widget.child is SpinKitChasingDots,
            ),
          )
          .enabled,
      isFalse,
    );
    expect(
      tester
          .widget<IconButton>(
            find.descendant(of: scheduler, matching: find.byType(IconButton)),
          )
          .isSelected,
      isTrue,
    );
    expect(
      find.descendant(
        of: scheduler,
        matching: find.byIcon(Icons.power_settings_new_rounded),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('停止'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('已停止 · oas1'), findsOneWidget);
    expect(find.byTooltip('启动'), findsOneWidget);
    expect(find.byType(SpinKitChasingDots), findsNothing);
    final stoppedIndicator = tester.widget<Icon>(
      find.descendant(
        of: scheduler,
        matching: find.byIcon(Icons.donut_large_rounded),
      ),
    );
    expect(stoppedIndicator.size, 26);
    expect(stoppedIndicator.color, Colors.grey);
    expect(
      tester
          .widget<IconButton>(
            find.descendant(of: scheduler, matching: find.byType(IconButton)),
          )
          .isSelected,
      isFalse,
    );

    await tester.tap(find.byTooltip('启动'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('运行中 · oas1'), findsOneWidget);
    expect(find.byTooltip('停止'), findsOneWidget);
    expect(find.byType(SpinKitChasingDots), findsOneWidget);
  });

  testWidgets('overview uses Material rounded icons', (tester) async {
    await openOverview(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OasxApp)),
    );
    await container
        .read(settingsProvider.notifier)
        .setOverviewStyle(OverviewStyle.solana);
    await tester.pumpAndSettle();
    const regionIcons = {
      OverviewRegion.pic: Icons.image_rounded,
      OverviewRegion.currentTask: Icons.assignment_rounded,
      OverviewRegion.gameResources: Icons.inventory_2_rounded,
      OverviewRegion.goals: Icons.flag_rounded,
      OverviewRegion.logs: Icons.article_rounded,
    };
    for (final entry in regionIcons.entries) {
      expect(
        find.descendant(
          of: find.byKey(ValueKey('overview-region-${entry.key.name}')),
          matching: find.byIcon(entry.value),
        ),
        findsOneWidget,
      );
    }
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('overview-preview')),
        matching: find.byIcon(Icons.image_rounded),
      ),
      findsOneWidget,
    );
    final follow = find.byTooltip('自动滚动');
    expect(
      find.descendant(
        of: follow,
        matching: find.byIcon(Icons.flash_on_rounded),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byTooltip('复制日志'),
        matching: find.byIcon(Icons.content_copy_rounded),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byTooltip('清空日志'),
        matching: find.byIcon(Icons.delete_outline_rounded),
      ),
      findsOneWidget,
    );
    await tester.tap(follow);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: follow,
        matching: find.byIcon(Icons.flash_off_rounded),
      ),
      findsOneWidget,
    );
    await tester.tap(follow);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: follow,
        matching: find.byIcon(Icons.flash_on_rounded),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Solana log fills the remaining height when it is last', (
    tester,
  ) async {
    await openOverview(tester, size: const Size(1600, 1200));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OasxApp)),
    );
    await container
        .read(settingsProvider.notifier)
        .setOverviewStyle(OverviewStyle.solana);
    await tester.pumpAndSettle();
    final dashboard = find.byKey(const ValueKey('overview-solana-dashboard'));
    final logs = find.byKey(const ValueKey('overview-solana-logs'));
    expect(dashboard, findsOneWidget);
    expect(logs, findsOneWidget);
    expect(tester.getRect(logs).height, greaterThanOrEqualTo(260));
    expect(
      tester.getRect(logs).bottom,
      closeTo(tester.getRect(dashboard).bottom, 0.5),
    );
    expect(
      find.descendant(of: logs, matching: find.byType(Scrollable)),
      findsOneWidget,
    );

    container
        .read(settingsProvider.notifier)
        .moveOverviewRegion(OverviewRegion.logs, OverviewRegion.currentTask);
    await tester.pumpAndSettle();
    expect(tester.getRect(logs).height, closeTo(260, 0.5));
  });

  testWidgets('Solana organizer reorders, hides, and keeps region icons', (
    tester,
  ) async {
    await openOverview(tester);
    final semantics = tester.ensureSemantics();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OasxApp)),
    );
    await container
        .read(settingsProvider.notifier)
        .setOverviewStyle(OverviewStyle.solana);
    await tester.pumpAndSettle();
    final currentTaskNode = tester.getSemantics(
      find.bySemanticsLabel('当前任务 · 已显示'),
    );
    expect(
      currentTaskNode.getSemanticsData().customSemanticsActionIds?.map(
        (id) => CustomSemanticsAction.getAction(id)?.label,
      ),
      containsAll(<String>['上移', '下移']),
    );
    semantics.dispose();
    final tasksPanel = find.byKey(const ValueKey('overview-tasks'));
    final merged = find.byKey(const ValueKey('overview-merged-tasks'));
    final preview = find.byKey(const ValueKey('overview-preview'));
    expect(find.byKey(const ValueKey('overview-scheduler')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('overview-running-tasks')),
      findsOneWidget,
    );
    expect(merged, findsOneWidget);
    expect(
      find.descendant(of: merged, matching: find.byType(Scrollable)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: tasksPanel, matching: find.byType(Scrollable)),
      findsOneWidget,
    );
    expect(preview, findsOneWidget);
    expect(
      find.ancestor(
        of: preview,
        matching: find.byKey(const ValueKey('overview-task-list')),
      ),
      findsNothing,
    );
    expect(
      tester.getRect(preview).bottom,
      closeTo(tester.getRect(tasksPanel).bottom, .01),
    );
    expect(
      tester.getRect(preview).top - tester.getRect(merged).bottom,
      closeTo(10, .01),
    );
    final previewSize = tester.getSize(preview);
    expect(previewSize.width / previewSize.height, closeTo(16 / 9, .01));
    await tester.tap(find.byKey(const ValueKey('overview-region-pic')));
    await tester.pumpAndSettle();
    expect(preview, findsNothing);
    expect(
      tester.getRect(merged).bottom,
      closeTo(tester.getRect(tasksPanel).bottom, .01),
    );
    await tester.tap(find.byKey(const ValueKey('overview-region-pic')));
    await tester.pumpAndSettle();
    expect(preview, findsOneWidget);
    expect(
      tester.getRect(preview).bottom,
      closeTo(tester.getRect(tasksPanel).bottom, .01),
    );

    final logsCenter = tester.getCenter(
      find.byKey(const ValueKey('overview-region-logs')),
    );
    final picCenter = tester.getCenter(
      find.byKey(const ValueKey('overview-region-pic')),
    );
    await tester.drag(
      find.byKey(const ValueKey('overview-region-logs')),
      picCenter - logsCenter,
    );
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).overviewOrder, [
      OverviewRegion.logs,
      OverviewRegion.pic,
      OverviewRegion.currentTask,
      OverviewRegion.gameResources,
      OverviewRegion.goals,
    ]);
    expect(find.byKey(const ValueKey('overview-preview')), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byKey(const ValueKey('overview-preview')),
        matching: find.byKey(const ValueKey('overview-solana-dashboard')),
      ),
      findsOneWidget,
    );
    expect(find.ancestor(of: preview, matching: tasksPanel), findsNothing);
    expect(
      tester.getRect(merged).bottom,
      closeTo(tester.getRect(tasksPanel).bottom, .01),
    );
    await container
        .read(settingsProvider.notifier)
        .setOverviewStyle(OverviewStyle.oasx);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('overview-region-pic')), findsNothing);
    expect(find.byKey(const ValueKey('overview-preview')), findsNothing);
    await container
        .read(settingsProvider.notifier)
        .setOverviewStyle(OverviewStyle.solana);
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).overviewOrder, [
      OverviewRegion.logs,
      OverviewRegion.pic,
      OverviewRegion.currentTask,
      OverviewRegion.gameResources,
      OverviewRegion.goals,
    ]);
    expect(find.byKey(const ValueKey('overview-preview')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('overview-region-pic')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('overview-preview')), findsNothing);
    final hiddenIcon = tester.widget<Icon>(
      find.descendant(
        of: find.byKey(const ValueKey('overview-region-pic')),
        matching: find.byType(Icon),
      ),
    );
    expect(
      hiddenIcon.color,
      OasxColors.of(
        tester.element(find.byKey(const ValueKey('overview-region-pic'))),
      ).textTertiary,
    );

    for (final region in [
      OverviewRegion.currentTask,
      OverviewRegion.gameResources,
      OverviewRegion.goals,
      OverviewRegion.logs,
    ]) {
      await tester.tap(find.byKey(ValueKey('overview-region-${region.name}')));
      await tester.pumpAndSettle();
    }
    expect(find.byKey(const ValueKey('overview-solana-empty')), findsOneWidget);
    for (final region in OverviewRegion.values) {
      expect(
        find.byKey(ValueKey('overview-region-${region.name}')),
        findsOneWidget,
      );
    }
    await tester.tap(find.byKey(const ValueKey('overview-region-logs')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('清空日志'));
    await tester.pumpAndSettle();
    expect(find.text('暂无日志'), findsOneWidget);
  });

  testWidgets('overview labels follow language changes', (tester) async {
    await openOverview(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OasxApp)),
    );
    expect(find.text('调度器'), findsOneWidget);
    container
        .read(localeControllerProvider.notifier)
        .setLocale(const Locale('en', 'US'));
    await tester.pumpAndSettle();
    expect(find.text('Scheduler'), findsOneWidget);
    expect(find.text('Queued'), findsOneWidget);
    expect(find.text('Waiting'), findsOneWidget);
    await container
        .read(settingsProvider.notifier)
        .setOverviewStyle(OverviewStyle.solana);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Device preview · Shown'), findsOneWidget);
    expect(find.byTooltip('Current task · Shown'), findsOneWidget);
  });

  testWidgets('overview details update through the instance provider', (
    tester,
  ) async {
    await openOverview(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OasxApp)),
    );
    await container
        .read(settingsProvider.notifier)
        .setOverviewStyle(OverviewStyle.solana);
    await tester.pumpAndSettle();
    final goals = container.read(overviewDetailsProvider('oas1')).goals;
    container
        .read(overviewDetailsProvider('oas1').notifier)
        .setData(OverviewDetailsData(goals: goals.take(2).toList()));
    await tester.pump();
    expect(find.text('新式神养成'), findsOneWidget);
    expect(find.text('御魂小分队@abc'), findsOneWidget);
    expect(find.text('御魂收集'), findsNothing);
    container
        .read(overviewDetailsProvider('oas1').notifier)
        .setData(
          const OverviewDetailsData(
            metrics: [
              OverviewMetricData(
                value: '99',
                labelKey: 'overviewMetricRuntime',
                tone: OverviewTone.primary,
                progress: .5,
              ),
            ],
          ),
        );
    await tester.pump();
    expect(find.text('99'), findsOneWidget);
    expect(find.text('暂无游戏资源'), findsOneWidget);
    expect(find.text('暂无 Goal'), findsOneWidget);
    expect(container.read(overviewDetailsProvider('oas2')).metrics, isNotEmpty);
    expect(
      container.read(overviewDetailsProvider('oas2')).metrics.first.value,
      '00:12:35 / 00:35:00',
    );
  });
}
