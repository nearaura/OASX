import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/cupertino.dart' show CupertinoPicker;
import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/ui/args/components/args_field_control.dart';
import 'package:oasx/ui/themes/app_theme.dart';

import 'args_fixture_view_test_support.dart';

void main() {
  late ArgsFixture fixture;

  setUpAll(() async {
    fixture = await loadArgsFixtureForTest();
  });

  Future<void> pumpControl(
    WidgetTester tester, {
    required String fieldName,
    required String value,
    required List<Object?> changes,
    bool enabled = true,
  }) async {
    final field = fixture.fields.firstWhere((field) => field.name == fieldName);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildLightTheme(),
          home: Scaffold(
            body: Center(
              child: buildArgsFieldControl(
                ArgsControlRequest(
                  field: field,
                  value: value,
                  enabled: enabled,
                  onChanged: changes.add,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'time value grows on hover and opens a modal without text input',
    (tester) async {
      final changes = <Object?>[];
      await pumpControl(
        tester,
        fieldName: 'time',
        value: '09:30:00',
        changes: changes,
      );
      final value = find.text('09:30:00');
      final button = find.widgetWithText(TextButton, '09:30:00');
      final scale = find.byType(AnimatedScale);
      final colors = Theme.of(tester.element(button)).colorScheme;
      expect(tester.widget<AnimatedScale>(scale).scale, 1);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: tester.getCenter(value));
      await tester.pumpAndSettle();
      expect(tester.widget<AnimatedScale>(scale).scale, greaterThan(1));
      expect(
        DefaultTextStyle.of(tester.element(value)).style.color,
        colors.primary,
      );
      await mouse.removePointer();
      await tester.pumpAndSettle();
      expect(tester.widget<AnimatedScale>(scale).scale, 1);

      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(EditableText), findsNothing);
      final wheels = tester.widgetList<CupertinoPicker>(
        find.byType(CupertinoPicker),
      );
      expect(wheels.map((wheel) => wheel.scrollController!.selectedItem), [
        9,
        30,
        0,
      ]);
      final minutes = find.byType(CupertinoPicker).at(1);
      await tester.tap(find.descendant(of: minutes, matching: find.text('31')));
      await tester.pumpAndSettle();
      expect(changes, isEmpty);
      await tester.tap(find.text('commonCancel'.tr()));
      await tester.pumpAndSettle();
      expect(changes, isEmpty);
      expect(value, findsOneWidget);
    },
  );

  testWidgets('use current time commits local time and closes the dialog', (
    tester,
  ) async {
    final changes = <Object?>[];
    await pumpControl(
      tester,
      fieldName: 'time',
      value: '09:30',
      changes: changes,
    );
    await tester.tap(find.text('09:30'));
    await tester.pumpAndSettle();
    final before = DateTime.now();
    await tester.tap(find.text('argsTimeUseNow'.tr()));
    final after = DateTime.now();
    await tester.pumpAndSettle();
    final parts = (changes.single as String).split(':');
    expect(parts.map((part) => part.length), [2, 2, 2]);
    int seconds(DateTime t) => t.hour * 3600 + t.minute * 60 + t.second;
    final actual =
        int.parse(parts[0]) * 3600 +
        int.parse(parts[1]) * 60 +
        int.parse(parts[2]);
    expect(
      (actual - seconds(before)) % 86400,
      lessThanOrEqualTo((seconds(after) - seconds(before)) % 86400),
    );
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets(
    'duration preserves sign and days and commits wheel changes on confirm',
    (tester) async {
      final changes = <Object?>[];
      await pumpControl(
        tester,
        fieldName: 'time_delta_negative',
        value: '-01 02:03:04',
        changes: changes,
      );
      await tester.tap(find.text('-01 02:03:04'));
      await tester.pumpAndSettle();
      expect(find.byType(EditableText), findsNothing);
      expect(find.text('argsTimeUseNow'.tr()), findsNothing);
      final wheels = tester.widgetList<CupertinoPicker>(
        find.byType(CupertinoPicker),
      );
      expect(wheels.map((wheel) => wheel.scrollController!.selectedItem), [
        1,
        1,
        2,
        3,
        4,
      ]);
      final days = find.byType(CupertinoPicker).at(1);
      expect(
        find.descendant(of: days, matching: find.text('-1')),
        findsNothing,
      );
      await tester.tap(find.descendant(of: days, matching: find.text('02')));
      await tester.pumpAndSettle();
      expect(changes, isEmpty);
      await tester.tap(find.text('commonConfirm'.tr()));
      await tester.pumpAndSettle();
      expect(changes, ['-02 02:03:04']);
      expect(find.byType(Dialog), findsNothing);
    },
  );

  testWidgets('date-time mouse wheels and drags update the valid days', (
    tester,
  ) async {
    final changes = <Object?>[];
    await pumpControl(
      tester,
      fieldName: 'date_time',
      value: '2024-01-31 09:30:00',
      changes: changes,
    );
    await tester.tap(find.text('2024-01-31 09:30:00'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(EditableText), findsNothing);
    final wheels = find.byType(CupertinoPicker);
    expect(wheels, findsNWidgets(6));
    int selected(int column) => tester
        .widget<CupertinoPicker>(wheels.at(column))
        .scrollController!
        .selectedItem;
    expect([selected(0), selected(1), selected(2)], [2023, 0, 30]);

    await tester.sendEventToBinding(
      PointerScrollEvent(
        position: tester.getCenter(wheels.at(1)),
        scrollDelta: const Offset(0, 33),
        kind: PointerDeviceKind.mouse,
      ),
    );
    await tester.pumpAndSettle();
    expect([selected(1), selected(2)], [1, 28]);

    final mouse = await tester.startGesture(
      tester.getCenter(wheels.at(0)),
      kind: PointerDeviceKind.mouse,
    );
    await mouse.moveBy(const Offset(0, -6));
    await tester.pump(const Duration(milliseconds: 100));
    await mouse.moveBy(const Offset(0, -27));
    await tester.pump(const Duration(milliseconds: 200));
    await mouse.up();
    await tester.pumpAndSettle();
    expect([selected(0), selected(2)], [2024, 27]);
    expect(changes, isEmpty);

    await tester.tap(find.text('commonConfirm'.tr()));
    await tester.pumpAndSettle();
    expect(changes, ['2025-02-28 09:30:00']);
  });

  testWidgets('current date-time replaces both date and clock immediately', (
    tester,
  ) async {
    final changes = <Object?>[];
    await pumpControl(
      tester,
      fieldName: 'date_time',
      value: '2099-12-31 23:59:59',
      changes: changes,
    );
    await tester.tap(find.text('2099-12-31 23:59:59'));
    await tester.pumpAndSettle();
    final years = tester.widget<CupertinoPicker>(
      find.byType(CupertinoPicker).first,
    );
    expect(years.scrollController!.selectedItem, 2098);
    final before = DateTime.now();
    await tester.tap(find.text('argsTimeUseNow'.tr()));
    final after = DateTime.now();
    await tester.pumpAndSettle();
    final value = changes.single as String;
    expect(value, matches(RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$')));
    final selected = DateTime.parse(value).millisecondsSinceEpoch ~/ 1000;
    expect(
      selected,
      inInclusiveRange(
        before.millisecondsSinceEpoch ~/ 1000,
        after.millisecondsSinceEpoch ~/ 1000,
      ),
    );
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('disabled time values do not open a picker', (tester) async {
    final changes = <Object?>[];
    await pumpControl(
      tester,
      fieldName: 'time',
      value: '09:30:00',
      changes: changes,
      enabled: false,
    );
    await tester.tap(find.text('09:30:00'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(changes, isEmpty);
  });
}
