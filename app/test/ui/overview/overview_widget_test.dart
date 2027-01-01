import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/app.dart';
import 'package:oasx/l10n/locale_provider.dart';
import 'package:oasx/state/appearance_state.dart';
import 'package:oasx/state/overview/overview_details_state.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/themes/legacy_preferences.dart';
import 'package:oasx/themes/theme_library.dart';
import 'package:oasx/ui/skeleton/gate/gate.dart';
import 'package:oasx/ui/skeleton/router/app_router.dart';
import 'package:oasx/ui/themes/app_icons.dart';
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
    expect(find.byKey(const ValueKey('overview-scheduler')), findsOneWidget);
    expect(running, findsOneWidget);
    expect(merged, findsOneWidget);
    expect(
      find.descendant(of: running, matching: find.text('重启')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: running, matching: find.byIcon(AppIcons.reorder)),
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
      find.descendant(of: merged, matching: find.byIcon(AppIcons.reorder)),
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
    expect(find.byKey(const ValueKey('overview-scheduler')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('overview-running-tasks')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('overview-merged-tasks')), findsOneWidget);
    final tasksScrollable = find
        .descendant(
          of: find.byKey(const ValueKey('overview-tasks')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('overview-preview')),
      400,
      scrollable: tasksScrollable,
    );
    expect(find.byKey(const ValueKey('overview-preview')), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byKey(const ValueKey('overview-preview')),
        matching: find.byKey(const ValueKey('overview-tasks')),
      ),
      findsOneWidget,
    );
    final previewSize = tester.getSize(
      find.byKey(const ValueKey('overview-preview')),
    );
    expect(previewSize.width / previewSize.height, closeTo(16 / 9, .01));
    await tester.tap(find.byKey(const ValueKey('overview-region-pic')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('overview-preview')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('overview-region-pic')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('overview-preview')),
      400,
      scrollable: tasksScrollable,
    );
    expect(find.byKey(const ValueKey('overview-preview')), findsOneWidget);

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
