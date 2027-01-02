import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/args/args/args_fixture_loader.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/ui/args/args_fixture_demo.dart';
import 'package:oasx/ui/args/components/args_option.dart';
import 'package:oasx/ui/args/groups/args_group_card.dart';
import 'package:oasx/ui/args/groups/args_group_outline.dart';
import 'package:oasx/ui/themes/app_theme.dart';

import 'args_fixture_view_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ArgsFixture fixture;
  late ArgsFixture demo;
  setUpAll(() async {
    fixture = await loadBundledArgsFixture();
    demo = await loadArgsFixtureDemo();
  });

  testWidgets('demo shows a full multiline sample and mixed member icons', (
    tester,
  ) async {
    await pumpArgsFixtureView(
      tester,
      fixture: demo,
      size: const Size(1200, 1300),
    );

    Finder row(String group, String field) =>
        find.byKey(ValueKey(ArgsFieldKey(group, field)));
    Finder inside(Finder parent, Finder child) =>
        find.descendant(of: parent, matching: child);

    final multiline = inside(
      row('input_area', 'input_area'),
      find.byType(TextField),
    );
    final input = tester.widget<TextField>(multiline);
    expect(input.controller!.text.split('\n'), hasLength(9));
    expect(input.maxLines, isNull);
    expect(tester.getSize(multiline).height, greaterThan(150));

    await tester.tap(find.byKey(const ValueKey('argsGroupOutline:option')));
    await tester.pumpAndSettle();
    final single = inside(
      row('option', 'option'),
      find.byType(ArgsOptionControl),
    );
    expect(
      inside(single, find.byIcon(Icons.local_fire_department_rounded)),
      findsOneWidget,
    );
    await tester.tap(inside(single, find.byType(TextButton)));
    await tester.pumpAndSettle();
    final auto = find.widgetWithText(MenuItemButton, '自动');
    expect(inside(auto, find.text('\u{2B50}')), findsOneWidget);
    expect(find.widgetWithText(MenuItemButton, '中优先级'), findsNothing);
    final low = tester.widget<MenuItemButton>(
      find.widgetWithText(MenuItemButton, '低优先级'),
    );
    expect(low.leadingIcon, isNull);
    await tester.tap(auto);
    await tester.pumpAndSettle();
    expect(inside(single, find.text('\u{2B50}')), findsOneWidget);

    final multi = row('options', 'options');
    final first = inside(multi, find.widgetWithText(FilterChip, '第一项'));
    expect(tester.widget<FilterChip>(first).selected, isTrue);
    expect(tester.widget<FilterChip>(first).showCheckmark, isFalse);
    expect(inside(first, find.text('\u{2728}')), findsOneWidget);
    expect(
      inside(multi, find.byIcon(Icons.local_fire_department_rounded)),
      findsOneWidget,
    );
    expect(inside(multi, find.text('第三项')), findsNothing);

    await tester.ensureVisible(first);
    await tester.pumpAndSettle();
    Color? chipFill() =>
        (tester.widget<Ink>(inside(first, find.byType(Ink))).decoration!
                as ShapeDecoration)
            .color;
    final selectedFill = chipFill();
    await tester.tap(first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final intermediateFill = chipFill();
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(first).selected, isFalse);
    expect(intermediateFill, isNot(anyOf(selectedFill, chipFill())));
    expect(inside(first, find.text('\u{2728}')), findsOneWidget);
  });

  testWidgets(
    'group cards stop at 800 inside the main list and shrink on narrow screens',
    (tester) async {
      await pumpArgsFixtureView(
        tester,
        fixture: fixture,
        size: const Size(1500, 1100),
      );
      final card = find.byType(ArgsGroupCard).first;
      final list = find.byKey(const ValueKey('argsTaskMainList'));
      expect(tester.getSize(card).width, 800);
      expect(tester.getRect(card).center.dx, tester.getRect(list).center.dx);
      expect(tester.getRect(find.text('参数夹具')).left, tester.getRect(card).left);
      expect(tester.getSize(find.byType(ArgsGroupOutline)).width, 220);

      tester.view.physicalSize = const Size(450, 1000);
      await tester.pumpAndSettle();
      expect(tester.getSize(card).width, 418);
      expect(find.byType(ArgsGroupOutline), findsNothing);
    },
  );

  testWidgets(
    'dark menu keeps unknown icons text-only and Escape does not write back',
    (tester) async {
      final field = ArgsFieldSchema.fromJson(
        group: 'example',
        name: 'choice',
        raw: {
          'type': 'Option',
          'oneOf': [
            {'const': 1, 'title': 'A', 'icon': ':missing:'},
            {'const': 2, 'title': 'B', 'icon': 'fire'},
          ],
        },
        requiredFields: const {},
        definitions: const {},
      );
      final values = <Object?>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: buildDarkTheme(),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 280,
                child: ArgsOptionControl(
                  field: field,
                  value: 1,
                  onChanged: values.add,
                  enabled: true,
                ),
              ),
            ),
          ),
        ),
      );
      final trigger = find.widgetWithText(TextButton, 'A');
      final triggerRect = tester.getRect(trigger);
      await tester.tap(trigger);
      await tester.pumpAndSettle();
      final selected = tester.widget<MenuItemButton>(
        find.widgetWithText(MenuItemButton, 'A'),
      );
      expect(selected.leadingIcon, isNull);
      expect(selected.style!.backgroundColor!.resolve({}), isNotNull);
      final other = find.widgetWithText(MenuItemButton, 'B');
      expect(
        tester.widget<MenuItemButton>(other).style!.backgroundColor,
        isNull,
      );
      expect(tester.getRect(other).left - triggerRect.left, closeTo(5, 0.1));
      expect(triggerRect.right - tester.getRect(other).right, closeTo(5, 0.1));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(other, findsNothing);
      expect(values, isEmpty);
      await tester.tap(trigger);
      await tester.pumpAndSettle();
      await tester.tap(other);
      await tester.pumpAndSettle();
      expect(values, [2]);
    },
  );
}
