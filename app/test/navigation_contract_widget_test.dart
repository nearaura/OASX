import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/app.dart';
import 'package:oasx/notices/notice.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/state/notifications/notifications_state.dart';
import 'package:oasx/ui/skeleton/gate/gate.dart';
import 'package:oasx/ui/skeleton/router/app_router.dart';
import 'package:oasx/ui/skeleton/router/app_router.gr.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'page_skeleton_part1_widget_test.dart' show appRouter, openApp;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('navigation contract: narrow menu stays in a single root', (
    tester,
  ) async {
    await openApp(tester, const Size(390, 844), initialPath: '/app/menu');
    final router = appRouter(tester);
    final state = _container(tester);
    final observed = _watchRoot(router);
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('primary-menu')),
        matching: find.text('设置'),
      ),
    );
    await tester.pump();
    expect(state.read(navigationProvider).history, [
      '/app/menu',
      '/app/menu/settings',
    ]);
    await tester.pumpAndSettle();
    expect(_stack(router), ['/app/menu', '/app/menu/settings']);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(state.read(navigationProvider).history, ['/app/menu']);
    expect(_stack(router), ['/app/menu']);
    expect(observed, everyElement(1));
  });

  testWidgets('unknown narrow menu section shows the first-level menu', (
    tester,
  ) async {
    await openApp(
      tester,
      const Size(390, 844),
      initialPath: '/app/menu/missing',
    );
    final router = appRouter(tester);
    expect(router.currentPath, '/app/menu/missing');
    final settings = find.descendant(
      of: find.byKey(const ValueKey('primary-menu')),
      matching: find.text('设置'),
    );
    await tester.tap(settings);
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/menu/settings');
    expect(router.stack, hasLength(1));
  });

  testWidgets(
    'navigation contract: notification push, deduplication and browser history',
    (tester) async {
      await openApp(
        tester,
        const Size(1440, 900),
        initialPath: '/app/homeview',
      );
      final router = appRouter(tester);
      final container = _container(tester);
      final observed = _watchRoot(router);
      const about = '/app/settings/aboutview';
      const home = '/app/homeview';
      router.openNotice('/app/missing');
      router.openNotice(about);
      router.openNotice(about);
      expect(container.read(navigationProvider).history, [home, about]);
      await tester.pumpAndSettle();
      expect(_stack(router), [home, about]);
      await _platformRoutes(tester)
          .didPushRouteInformation(RouteInformation(uri: Uri.parse(home)));
      await tester.pumpAndSettle();
      expect(container.read(navigationProvider).history, [home]);
      expect(_stack(router), [home]);
      await _platformRoutes(tester)
          .didPushRouteInformation(RouteInformation(uri: Uri.parse(about)));
      await tester.pumpAndSettle();
      expect(container.read(navigationProvider).history, [home, about]);
      expect(_stack(router), [home, about]);
      expect(observed, everyElement(1));
    },
  );

  testWidgets(
    'navigation contract: hierarchy page shows absolute paths before names',
    (tester) async {
      await openApp(
        tester,
        const Size(1440, 900),
        initialPath: '/app/homeview',
      );
      await tester.tap(find.text('路由层级'));
      await tester.pumpAndSettle();
      final router = appRouter(tester);
      expect(router.currentPath, '/app/routetreeview');
      final text = tester
          .widgetList<SelectableText>(find.byType(SelectableText))
          .map((widget) => widget.data ?? '')
          .join('\n');
      expect(text, contains('/app/menu/:section  SubmenuRoute'));
      expect(text, contains('根栈 (1)\n/app  SkeletonRoute'));
      expect(
        text,
        contains('MainArea 子栈 (1)\n/app/routetreeview  RouteTreeRoute'),
      );
    },
  );

  testWidgets('navigation contract: settings flow swaps one root and returns', (
    tester,
  ) async {
    await openApp(
      tester,
      const Size(1440, 900),
      initialPath: '/app/settings/connectionview',
      freezeAnimations: false,
    );
    final router = appRouter(tester);
    final observed = _watchRoot(router);
    await tester.tap(find.text('设置 OAS 地址'));
    await tester.pump();
    expect(router.stack, hasLength(1));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/onboarding');
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/settings/connectionview');
    expect(_stack(router), ['/app/settings/connectionview']);
    expect(observed, everyElement(1));
  });

  testWidgets(
    'navigation contract: invalid cold notice keeps default startup',
    (tester) async {
      await openApp(
        tester,
        const Size(1440, 900),
        initialPath: '/',
        overrides: [
          notificationsProvider.overrideWith(
            () => _ColdNotice(const NoticeRoute(hostId: 'removed-instance')),
          ),
        ],
      );
      final router = appRouter(tester);
      expect(router.currentPath, '/app/homeview');
      expect(router.stack, hasLength(1));
      expect(_stack(router), ['/app/homeview']);
    },
  );

  for (final (screen, destination) in [
    (EntryScreen.main, '/app/settings/aboutview'),
    (EntryScreen.login, '/login'),
    (EntryScreen.onboarding, '/onboarding'),
  ]) {
    testWidgets('navigation contract: cold notice respects $screen', (
      tester,
    ) async {
      await openApp(
        tester,
        const Size(1440, 900),
        initialScreen: screen,
        initialPath: '/',
        overrides: [
          notificationsProvider.overrideWith(
            () => _ColdNotice(const NoticeRoute.oasxAbout()),
          ),
        ],
      );
      final router = appRouter(tester);
      expect(router.currentPath, destination);
      expect(router.stack, hasLength(1));
      expect(
        _container(tester).read(navigationProvider).request?.path,
        destination,
      );
      if (screen == EntryScreen.main) expect(_stack(router), [destination]);
    });
  }
}

class _ColdNotice extends NotificationsController {
  _ColdNotice(this.route);
  final NoticeRoute route;

  @override
  Future<NotificationsState> build() async =>
      NotificationsState(pendingRoute: route);
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(OasxApp)));

List<String> _stack(AppRouter router) => router
    .innerRouterOf<StackRouter>(SkeletonRoute.name)!
    .stackData
    .map((page) => '/app/${page.route.stringMatch.replaceAll(r'\', '/')}')
    .toList();

List<int> _watchRoot(AppRouter router) {
  final observed = [router.stack.length];
  void record() => observed.add(router.stack.length);
  router.navigationHistory.addListener(record);
  addTearDown(() => router.navigationHistory.removeListener(record));
  return observed;
}

AutoRouteInformationProvider _platformRoutes(WidgetTester tester) =>
    tester
            .widget<MaterialApp>(find.byType(MaterialApp))
            .routerConfig!
            .routeInformationProvider!
        as AutoRouteInformationProvider;
