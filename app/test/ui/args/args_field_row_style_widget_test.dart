import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/ui/args/common/args_field_label.dart';
import 'package:oasx/ui/args/common/args_layout.dart';
import 'package:oasx/ui/args/components/args_button.dart';
import 'package:oasx/ui/args/components/args_path_control.dart';

import 'args_fixture_view_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ArgsFixture fixture;

  setUpAll(() async {
    fixture = await loadArgsFixtureForTest();
  });

  testWidgets(
    'wide inputs share both edges and leave a gap after their labels',
    (tester) async {
      await pumpArgsFixtureView(
        tester,
        fixture: fixture,
        size: const Size(2000, 1400),
      );
      Finder field(String group, String name) => find.descendant(
        of: find.byKey(ValueKey(ArgsFieldKey(group, name))),
        matching: find.byType(TextField),
      );
      final inputs = [
        for (final name in ['input_int', 'input_str']) field('input', name),
        field('input_area', 'input_area'),
      ];
      final pathButtons = find.descendant(
        of: find.byType(ArgsPathControl),
        matching: find.byType(TextButton),
      );
      expect(pathButtons, findsNWidgets(2));
      final wideInput = tester.getRect(inputs.first);
      for (var i = 0; i < 2; i++) {
        expect(tester.getRect(pathButtons.at(i)).left, wideInput.left);
      }
      expect(wideInput.width, closeTo((kArgsGroupCardMaxWidth - 32) * 0.36, 1));
      final label = tester.getRect(find.byType(ArgsFieldLabel).first);
      expect(wideInput.left - label.right, 48);
      for (final input in inputs.skip(1)) {
        final rect = tester.getRect(input);
        expect(rect.left, wideInput.left);
        expect(rect.right, wideInput.right);
      }

      tester.view.physicalSize = const Size(750, 1400);
      await tester.pumpAndSettle();
      final reducedInput = tester.getRect(inputs.first);
      expect(reducedInput.width, lessThan(wideInput.width));
      for (final input in inputs.skip(1)) {
        final rect = tester.getRect(input);
        expect(rect.left, reducedInput.left);
        expect(rect.right, reducedInput.right);
      }
    },
  );

  testWidgets('button saves its boolean state without a switch', (
    tester,
  ) async {
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      size: const Size(1000, 8000),
    );

    final row = find.byKey(const ValueKey(ArgsFieldKey('button', 'button')));
    final readOnly = find.byKey(
      const ValueKey(ArgsFieldKey('button', 'button_readonly')),
    );
    Finder control(Finder parent, Type type) =>
        find.descendant(of: parent, matching: find.byType(type));
    expect(control(row, Switch), findsNothing);
    expect(
      tester
          .widget<OutlinedButton>(control(readOnly, OutlinedButton))
          .onPressed,
      isNull,
    );
    final input = tester.getRect(find.byType(TextField).first);
    final button = tester.getRect(control(row, ArgsButton));
    expect(button.left, input.left);
    expect(button.right, input.right);
    expect(
      tester.getSize(find.byType(Switch).first).width,
      lessThan(input.width),
    );

    final buttonFinder = control(row, OutlinedButton);
    final buttonMaterial = find.descendant(
      of: buttonFinder,
      matching: find.byType(Material),
    );
    expect(tester.getSize(buttonMaterial).height, 34);
    expect(tester.getSize(control(readOnly, OutlinedButton)), button.size);
    expect(tester.getSize(buttonFinder).height, 50);
    final buttonElement = tester.element(buttonFinder);
    final check = find.descendant(
      of: row,
      matching: find.byIcon(Icons.check_rounded),
    );
    expect(check, findsNothing);

    await tester.tap(buttonFinder);
    await tester.pumpAndSettle();
    expect(check, findsOneWidget);
    expect(tester.getSize(buttonFinder), button.size);
    expect(tester.element(buttonFinder), same(buttonElement));

    await tester.tap(buttonFinder);
    await tester.pumpAndSettle();
    expect(check, findsNothing);
  });

  testWidgets('argument text fields are unfilled and use only underlines', (
    tester,
  ) async {
    await pumpArgsFixtureView(tester, fixture: fixture);

    final fields = find.byType(TextField);
    final colors = Theme.of(tester.element(fields.first)).colorScheme;
    for (final field in tester.widgetList<TextField>(fields)) {
      final decoration = field.decoration!;
      expect(decoration.filled, isFalse);
      expect(
        decoration.enabledBorder,
        UnderlineInputBorder(
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
      );
      expect(decoration.focusedBorder, isA<UnderlineInputBorder>());
      expect(decoration.disabledBorder, isA<UnderlineInputBorder>());
    }
  });

  testWidgets('page, group, and field titles form a hierarchy', (tester) async {
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      size: const Size(750, 1400),
    );
    final row = find.byKey(const ValueKey(ArgsFieldKey('input', 'input_int')));
    final pageTitle = tester.widget<Text>(find.text('参数夹具'));
    final groupTitle = tester.widget<Text>(find.text('输入'));
    final fieldTitle = tester.widget<Text>(
      find.descendant(of: row, matching: find.text('整数输入')).first,
    );
    expect(pageTitle.style?.fontSize, greaterThan(groupTitle.style!.fontSize!));
    expect(
      groupTitle.style?.fontSize,
      greaterThan(fieldTitle.style!.fontSize!),
    );
    expect(pageTitle.style?.fontWeight, FontWeight.w600);
  });

  testWidgets('field icons are more subdued than group icons', (tester) async {
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      size: const Size(750, 1400),
    );
    final row = find.byKey(const ValueKey(ArgsFieldKey('input', 'input_int')));
    final fieldIcon = tester.widget<Icon>(
      find.descendant(of: row, matching: find.byIcon(Icons.numbers)),
    );
    final groupIcon = tester.widget<Icon>(
      find.byIcon(Icons.text_fields_rounded).first,
    );
    expect(fieldIcon.color?.a, lessThan(1));
    expect(groupIcon.color?.a, 1);
  });
}
