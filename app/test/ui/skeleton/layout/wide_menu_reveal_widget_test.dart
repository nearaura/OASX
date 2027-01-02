import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/app.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/ui/common/component/sidebar_reveal.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../page_skeleton_part1_widget_test.dart' show openApp;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('侧栏展开按 10 组封顶错峰淡入，收起后移除', (tester) async {
    final visible = ValueNotifier(true);
    addTearDown(visible.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              ValueListenableBuilder<bool>(
                valueListenable: visible,
                builder: (context, value, _) => SidebarReveal(
                  visible: value,
                  width: 120,
                  child: SizedBox(
                    width: 120,
                    height: 200,
                    child: Column(
                      children: [
                        for (var i = 0; i < 12; i++)
                          MenuRevealGroup(
                            key: ValueKey('group-$i'),
                            index: i,
                            child: const SizedBox(height: 10, width: 120),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const Expanded(child: SizedBox.expand()),
            ],
          ),
        ),
      ),
    );

    double opacityOf(int i) => tester
        .widget<Opacity>(
          find.descendant(
            of: find.byKey(ValueKey('group-$i')),
            matching: find.byType(Opacity),
          ),
        )
        .opacity;
    double width() => tester.getSize(find.byType(SidebarReveal)).width;

    expect(width(), 120);
    expect(opacityOf(0), 1);
    expect(opacityOf(9), 1);

    visible.value = false;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(opacityOf(0), 1);
    expect(opacityOf(9), lessThan(1));
    expect(width(), lessThan(120));
    expect(width(), greaterThan(0));

    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('group-0')), findsNothing);

    visible.value = true;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(opacityOf(0), greaterThan(0));
    expect(opacityOf(9), 0);
    expect(opacityOf(11), 0);
    expect(width(), lessThan(120));

    await tester.pumpAndSettle();
    expect(opacityOf(0), 1);
    expect(opacityOf(9), 1);
    expect(opacityOf(11), 1);
    expect(width(), 120);
  });

  testWidgets('切换布局时旧的向右错峰离场，新的从左错峰进入', (tester) async {
    final placement = ValueNotifier('left');
    addTearDown(placement.dispose);
    Widget layer(String prefix, double width) => SizedBox(
      width: width,
      height: 200,
      child: Column(
        children: [
          for (var i = 0; i < 10; i++)
            MenuRevealGroup(
              key: ValueKey('$prefix-group-$i'),
              index: i,
              child: SizedBox(height: 10, width: width),
            ),
        ],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder<String>(
            valueListenable: placement,
            builder: (context, value, _) => SidebarReveal(
              visible: true,
              width: value == 'left' ? 120 : 100,
              replayTrigger: value,
              child: layer(
                value == 'left' ? 'old' : 'new',
                value == 'left' ? 120 : 100,
              ),
            ),
          ),
        ),
      ),
    );
    double opacityOf(String key) => tester
        .widget<Opacity>(
          find.descendant(
            of: find.byKey(ValueKey(key)),
            matching: find.byType(Opacity),
          ),
        )
        .opacity;
    double dxOf(String key) => tester
        .widget<Transform>(
          find
              .descendant(
                of: find.byKey(ValueKey(key)),
                matching: find.byType(Transform),
              )
              .first,
        )
        .transform
        .getTranslation()
        .x;

    placement.value = 'top';
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byKey(const ValueKey('old-group-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('new-group-0')), findsOneWidget);
    expect(opacityOf('new-group-0'), greaterThan(0));
    expect(opacityOf('new-group-9'), 0);
    expect(opacityOf('old-group-9'), lessThan(1));
    expect(dxOf('new-group-0'), lessThan(0));
    expect(dxOf('old-group-9'), greaterThan(0));
    expect(
      find.ancestor(
        of: find.byKey(const ValueKey('old-group-0')),
        matching: find.byWidgetPredicate(
          (widget) => widget is IgnorePointer && widget.ignoring,
        ),
      ),
      findsWidgets,
    );

    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('old-group-0')), findsNothing);
    expect(opacityOf('new-group-9'), 1);
    expect(tester.getSize(find.byType(SidebarReveal)).width, 100);
  });

  testWidgets('切换一级菜单时新子菜单错峰进入', (tester) async {
    await openApp(tester, const Size(1440, 900), freezeAnimations: false);
    await tester.tap(find.byKey(const ValueKey('primary-menu-settings')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final secondary = find.byKey(const ValueKey('secondary-menu'));
    final opacities = tester
        .widgetList<Opacity>(
          find.descendant(of: secondary, matching: find.byType(Opacity)),
        )
        .map((opacity) => opacity.opacity);
    expect(opacities, contains(lessThan(1)));
    await tester.pumpAndSettle();
    expect(
      tester
          .widgetList<Opacity>(
            find.descendant(of: secondary, matching: find.byType(Opacity)),
          )
          .every((opacity) => opacity.opacity == 1),
      isTrue,
    );
  });

  testWidgets('顶部横排点击 Logo 收起和展开时子菜单错峰过渡', (tester) async {
    await openApp(
      tester,
      const Size(1440, 900),
      freezeAnimations: false,
      wideMenuPlacement: null,
    );
    final toggle = find.byKey(const ValueKey('wide-menu-toggle'));
    final secondary = find.byKey(const ValueKey('secondary-menu'));
    final fullWidth = tester.getSize(find.byType(SidebarReveal)).width;

    await tester.tap(toggle);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(secondary, findsOneWidget);
    expect(
      tester.getSize(find.byType(SidebarReveal)).width,
      lessThan(fullWidth),
    );
    expect(
      tester
          .widgetList<Opacity>(
            find.descendant(of: secondary, matching: find.byType(Opacity)),
          )
          .map((opacity) => opacity.opacity),
      contains(lessThan(1)),
    );
    await tester.pumpAndSettle();
    expect(secondary, findsNothing);

    await tester.tap(toggle);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(secondary, findsOneWidget);
    expect(
      tester.getSize(find.byType(SidebarReveal)).width,
      lessThan(fullWidth),
    );
    expect(
      tester
          .widgetList<Opacity>(
            find.descendant(of: secondary, matching: find.byType(Opacity)),
          )
          .map((opacity) => opacity.opacity),
      contains(lessThan(1)),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(SidebarReveal)).width, fullWidth);
  });

  testWidgets('顶部与左侧布局互切时旧子菜单右移、新子菜单左进', (tester) async {
    await openApp(tester, const Size(1440, 900), freezeAnimations: false);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OasxApp)),
    );
    final secondary = find.byKey(const ValueKey('secondary-menu'));
    expect(secondary, findsOneWidget);

    await container
        .read(settingsProvider.notifier)
        .setWideMenuPlacement(WideMenuPlacement.top);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(secondary, findsNWidgets(2));
    expect(
      tester
          .widgetList<Opacity>(find.byType(Opacity))
          .map((opacity) => opacity.opacity),
      contains(lessThan(1)),
    );
    await tester.pumpAndSettle();
    expect(secondary, findsOneWidget);
  });

  testWidgets('减少动画时侧栏展开收起直接到位', (tester) async {
    final visible = ValueNotifier(true);
    addTearDown(visible.dispose);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(
          body: ValueListenableBuilder<bool>(
            valueListenable: visible,
            builder: (context, value, _) => SidebarReveal(
              visible: value,
              width: 120,
              child: const SizedBox(
                width: 120,
                child: MenuRevealGroup(index: 3, child: Text('菜单项')),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('菜单项'), findsOneWidget);
    expect(find.byType(Opacity), findsNothing);

    visible.value = false;
    await tester.pumpAndSettle();
    expect(find.text('菜单项'), findsNothing);

    visible.value = true;
    await tester.pumpAndSettle();
    expect(find.text('菜单项'), findsOneWidget);
    expect(find.byType(Opacity), findsNothing);
  });
}
