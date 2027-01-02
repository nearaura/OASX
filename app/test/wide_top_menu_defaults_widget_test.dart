import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/app.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/state/skeleton/share_state.dart';
import 'package:oasx/ui/common/layout/app_title_bar.dart';
import 'package:oasx/ui/overview/overview_view.dart';
import 'package:oasx/ui/settings/settings_view.dart';
import 'package:oasx/ui/skeleton/layout/appbar/wide_appbar.dart';
import 'package:oasx/ui/submenu/task_definition_menu.dart';
import 'package:oasx/ui/submenu/tree_view.dart';
import 'package:oasx/ui/themes/motion.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'page_skeleton_part1_widget_test.dart' show appRouter, openApp;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('宽屏默认一级菜单位于顶部', (tester) async {
    await openApp(tester, const Size(1440, 900), wideMenuPlacement: null);
    expect(find.byKey(const ValueKey('wide-top-navigation')), findsOneWidget);
    expect(find.byKey(const ValueKey('wide-top-settings')), findsOneWidget);
    expect(find.byKey(const ValueKey('primary-menu')), findsNothing);
  });

  for (final placement in WideMenuPlacement.values) {
    testWidgets(
      'wide ${placement.name} menu selects its default page in one state update',
      (tester) async {
        await openApp(tester, const Size(1440, 900), freezeAnimations: false);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(OasxApp)),
        );
        await container
            .read(settingsProvider.notifier)
            .setWideMenuPlacement(placement);
        await tester.pumpAndSettle();

        final isTop = placement == WideMenuPlacement.top;
        final router = appRouter(tester);
        final titleBar = tester.widget<AppTitleBar>(find.byType(AppTitleBar));
        final appBar = tester.element(find.byType(WideAppBar));
        final initialPath = router.currentPath;
        expect(router.resolveTarget('settings/generalview'), isNull);
        expect(router.resolveTarget('//example.com/settings'), isNull);
        final appBarWidget = appBar.widget;
        final shellScaffold = find.ancestor(
          of: find.byType(WideAppBar),
          matching: find.byType(Scaffold),
        );
        final scaffold = tester.widget<Scaffold>(shellScaffold);
        final mainArea = AutoRouter.of(
          tester.element(find.byType(OverviewView)),
        );
        final initialDepth = mainArea.stack.length;
        final changes = <(String?, String)>[];
        final rootSizes = <int>[];
        final subscription = container.listen(navigationProvider, (_, next) {
          changes.add((next.active?.path, router.currentPath));
        });
        addTearDown(subscription.close);
        void recordRoot() => rootSizes.add(router.stack.length);
        router.navigationHistory.addListener(recordRoot);
        addTearDown(() => router.navigationHistory.removeListener(recordRoot));

        await tester.tap(
          isTop
              ? find.bySemanticsIdentifier('wide-top-settings')
              : find.byKey(const ValueKey('primary-menu-settings')),
        );
        await tester.pump();
        await tester.pump(AppMotion.page * 0.25);
        expect(find.byType(OverviewView), findsOneWidget);
        expect(router.stack, hasLength(1));
        expect(tester.widget(find.byType(WideAppBar)), same(appBarWidget));
        await tester.pumpAndSettle();
        expect(find.byType(SettingsView), findsOneWidget);
        expect(router.currentPath, '/app/settings/generalview');
        expect(mainArea.stack, hasLength(initialDepth));
        expect(container.read(shareStateProvider).selectedGroupId, 'settings');
        expect(container.read(shareStateProvider).selectedSubMenuId, 'general');
        expect(
          tester.widget<TreeView>(find.byType(TreeView)).selectedId,
          'general',
        );
        expect(changes, [('/app/settings/generalview', initialPath)]);
        expect(tester.widget<Scaffold>(shellScaffold), same(scaffold));

        await tester.tap(
          find.byKey(const ValueKey('submenu-label-connection')),
        );
        await tester.pumpAndSettle();
        expect(router.currentPath, '/app/settings/connectionview');
        expect(tester.widget<Scaffold>(shellScaffold), same(scaffold));
        expect(tester.element(find.byType(WideAppBar)), same(appBar));
        expect(tester.widget(find.byType(WideAppBar)), same(appBarWidget));

        await tester.tap(
          isTop
              ? find.bySemanticsIdentifier('wide-top-oas2')
              : find.descendant(
                  of: find.byKey(const ValueKey('primary-menu')),
                  matching: find.text('oas2'),
                ),
        );
        await tester.pump();
        await tester.pumpAndSettle();
        expect(find.byType(OverviewView), findsOneWidget);
        expect(router.currentPath, '/app/instances/oas2/overview');
        expect(mainArea.stack, hasLength(initialDepth));
        expect(container.read(shareStateProvider).selectedGroupId, 'oas2');
        expect(
          container.read(shareStateProvider).selectedSubMenuId,
          'overview',
        );
        expect(
          tester
              .widget<TaskDefinitionMenu>(find.byType(TaskDefinitionMenu))
              .selectedId,
          'overview',
        );
        expect(changes, [
          ('/app/settings/generalview', initialPath),
          ('/app/settings/connectionview', '/app/settings/generalview'),
          ('/app/instances/oas2/overview', '/app/settings/connectionview'),
        ]);
        expect(
          tester.widget<AppTitleBar>(find.byType(AppTitleBar)),
          same(titleBar),
        );
        expect(tester.widget<Scaffold>(shellScaffold), same(scaffold));
        expect(rootSizes, isNotEmpty);
        expect(rootSizes, everyElement(1));
        expect(tester.element(find.byType(WideAppBar)), same(appBar));
        expect(tester.widget(find.byType(WideAppBar)), same(appBarWidget));
      },
    );
  }
}
