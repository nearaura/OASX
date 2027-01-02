import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/args/args/args_fixture_loader.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/ui/args/components/args_path_control.dart';
import 'package:oasx/ui/themes/app_theme.dart';

void main() {
  const current = 'config/settings.json';
  const chosen = 'sample/notes.txt';
  late ArgsFixture fixture;
  setUpAll(() async => fixture = await loadBundledArgsFixture());

  Future<void> pumpPath(
    WidgetTester tester, {
    required ArgsPathPicker? picker,
    required ValueChanged<Object?> onChanged,
    String input = 'file',
    String? value = current,
    bool enabled = true,
  }) async {
    final field = fixture.fields.firstWhere(
      (field) => field.name == 'input_$input',
    );
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildLightTheme(),
          home: Scaffold(
            body: Center(
              child: ArgsPathControl(
                field: field,
                value: value,
                onChanged: onChanged,
                enabled: enabled,
                pickPath: picker,
              ),
            ),
          ),
        ),
      ),
    );
  }

  for (final input in ['file', 'path']) {
    testWidgets(
      '$input path text highlights and opens the matching native picker',
      (tester) async {
        final requests = <bool>[];
        final changes = <Object?>[];
        String? nextPath;
        await pumpPath(
          tester,
          input: input,
          onChanged: changes.add,
          picker: ({required directory}) async {
            requests.add(directory);
            return nextPath;
          },
        );

        final button = find.widgetWithText(TextButton, current);
        final path = find.text(current);
        expect(find.byType(TextField), findsNothing);
        expect(find.byType(IconButton), findsNothing);
        final originalSize = tester.getSize(button);
        final colors = Theme.of(tester.element(path)).colorScheme;
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: tester.getCenter(path));
        await tester.pumpAndSettle();
        expect(
          tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
          1.07,
        );
        expect(
          DefaultTextStyle.of(tester.element(path)).style.color,
          colors.primary,
        );
        expect(tester.getSize(button), originalSize);
        await mouse.removePointer();
        await tester.pumpAndSettle();
        expect(
          tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
          1,
        );

        await tester.tap(path);
        await tester.pumpAndSettle();
        expect(requests, [input == 'path']);
        expect(changes, isEmpty);
        expect(path, findsOneWidget);

        nextPath = chosen;
        await tester.tap(path);
        await tester.pumpAndSettle();
        expect(requests, [input == 'path', input == 'path']);
        expect(changes, [chosen]);
      },
    );
  }

  testWidgets('read-only path cannot open a picker or grow on hover', (
    tester,
  ) async {
    await pumpPath(
      tester,
      enabled: false,
      onChanged: (_) => fail('Read-only path changed'),
      picker: ({required directory}) async => fail('Read-only picker opened'),
    );
    final button = find.widgetWithText(TextButton, current);
    expect(tester.widget<TextButton>(button).onPressed, isNull);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: tester.getCenter(button));
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
    await mouse.removePointer();
  });

  testWidgets(
    'manual fallback preserves the row style and only saves on confirm',
    (tester) async {
      final changes = <Object?>[];
      await pumpPath(tester, onChanged: changes.add, picker: null);
      final path = find.text(current);
      final input = find.byType(TextField);
      expect(input, findsNothing);
      await tester.tap(path);
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      expect(tester.widget<TextField>(input).controller!.text, current);
      await tester.enterText(input, 'typed/path');
      await tester.tap(find.widgetWithText(TextButton, 'commonCancel'.tr()));
      await tester.pumpAndSettle();
      expect(changes, isEmpty);
      expect(input, findsNothing);

      await tester.tap(path);
      await tester.pumpAndSettle();
      await tester.enterText(input, chosen);
      await tester.tap(find.widgetWithText(FilledButton, 'commonConfirm'.tr()));
      await tester.pumpAndSettle();
      expect(changes, [chosen]);
    },
  );

  testWidgets(
    'unavailable picker explains the failure and lets an empty path recover',
    (tester) async {
      final changes = <Object?>[];
      await pumpPath(
        tester,
        input: 'path',
        value: null,
        onChanged: changes.add,
        picker: ({required directory}) async =>
            throw UnsupportedError('no local path'),
      );
      await tester.tap(
        find.widgetWithText(TextButton, 'argsBrowseDirectory'.tr()),
      );
      await tester.pumpAndSettle();
      expect(find.text('argsPathPickerUnavailable'.tr()), findsOneWidget);
      final input = find.byType(TextField);
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
      await tester.enterText(input, chosen);
      await tester.tap(find.widgetWithText(FilledButton, 'commonConfirm'.tr()));
      await tester.pumpAndSettle();
      expect(changes, [chosen]);
    },
  );
}
