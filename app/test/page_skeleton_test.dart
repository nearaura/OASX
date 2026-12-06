import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/skeleton/router/app_router.dart';
import 'package:oasx/app.dart';
import 'package:oasx/ui/skeleton/root_gate.dart';

Future<void> openApp(
  WidgetTester tester,
  Size size, {
  EntryScreen initialScreen = EntryScreen.main,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      child: OasxApp(initialScreen: initialScreen, showOverviewDemo: true),
    ),
  );
  await tester.pumpAndSettle();
}

AppRouter appRouter(WidgetTester tester) {
  final context = tester.element(find.byType(OasxApp));
  return ProviderScope.containerOf(context).read(appRouterProvider);
}

void main() {
  testWidgets('narrow menu routes preserve the last destination', (
    tester,
  ) async {
    await openApp(tester, const Size(390, 844));
    final router = appRouter(tester);
    router.navigatePath('/argsview');
    await tester.pumpAndSettle();
    final menu = find.widgetWithText(NavigationDestination, '菜单');
    await tester.tap(menu);
    await tester.pumpAndSettle();
    expect(router.currentPath, '/menu');
    expect(find.byType(BackButton), findsNothing);
    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/menu/settings');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/menu');
    await tester.tap(find.widgetWithText(NavigationDestination, '主视图'));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/argsview');

    router.navigatePath('/menu/settings');
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpAndSettle();
    expect(router.currentPath, '/argsview');
    expect(find.byType(NavigationBar), findsNothing);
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
    await tester.tap(find.text('设置'));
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
    expect(find.byKey(const ValueKey('primary-menu')), findsOneWidget);
    expect(find.byKey(const ValueKey('secondary-menu')), findsOneWidget);
    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('连接'));
    await tester.pumpAndSettle();
    expect(find.text('OASX · 连接'), findsOneWidget);
    expect(
      tester.state<ScaffoldState>(find.byType(Scaffold)).isDrawerOpen,
      false,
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
    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('外观'));
    await tester.pumpAndSettle();
    final setting = find.byType(SwitchListTile);
    await tester.tap(setting);
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(820, 900);
    await tester.pumpAndSettle();
    expect(find.byTooltip('打开菜单抽屉'), findsOneWidget);
    expect(find.text('OASX · 外观'), findsOneWidget);
    expect(tester.widget<SwitchListTile>(setting).value, isFalse);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      0,
    );
    expect(find.text('OASX · 外观'), findsOneWidget);
    expect(tester.widget<SwitchListTile>(setting).value, isFalse);
  });

  testWidgets('resizing the setup page keeps the address draft', (
    tester,
  ) async {
    await openApp(
      tester,
      const Size(1440, 900),
      initialScreen: EntryScreen.setup,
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
      initialScreen: EntryScreen.disconnected,
    );
    expect(find.text('无法连接 OAS'), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.text('更换主机'));
    await tester.pumpAndSettle();
    expect(find.text('首次配置'), findsOneWidget);
    expect(appRouter(tester).currentPath, '/setup');
    await tester.tap(find.text('打开演示'));
    await tester.pumpAndSettle();
    expect(appRouter(tester).currentPath, '/overview');
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('closing configuration returns to the existing home skeleton', (
    tester,
  ) async {
    await openApp(tester, const Size(1440, 900));
    await tester.tap(find.text('停止'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('设置'));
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
    await tester.tap(find.text('总览'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('当前运行'));
    await tester.pumpAndSettle();
    expect(find.text('已停止 · 演示实例'), findsOneWidget);
  });
}
