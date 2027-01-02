import 'package:flutter/cupertino.dart' show CupertinoPicker;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/args/args/args_cron_expression.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/ui/args/components/args_cron_control.dart';
import 'package:oasx/ui/themes/app_theme.dart';

import 'args_fixture_view_test_support.dart';

void main() {
  late ArgsFieldSchema field;
  setUpAll(() async {
    final fixture = await loadArgsFixtureForTest();
    field = fixture.fields.firstWhere((field) => field.name == 'cron');
  });

  Future<void> open(
    WidgetTester tester,
    String value,
    List<Object?> changes,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildLightTheme(),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 260,
                child: ArgsCronControl(
                  field: field,
                  value: value,
                  enabled: true,
                  onChanged: changes.add,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(TextButton));
    await tester.pumpAndSettle();
  }

  Finder chip(String text) => find.widgetWithText(ChoiceChip, text);

  testWidgets(
    'preset changes the first summary immediately but only confirm writes',
    (tester) async {
      final changes = <Object?>[];
      await open(tester, '0 8 * * *', changes);
      expect(find.byType(ChoiceChip), findsNWidgets(3));
      expect(find.byType(TextField), findsNothing);
      await tester.tap(chip('每周'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilterChip, '三'));
      await tester.tap(find.widgetWithText(FilterChip, '五'));
      await tester.pumpAndSettle();
      final summary = find.text('每周一、三、五 08:00 运行');
      expect(summary, findsOneWidget);
      expect(
        tester.getTopLeft(summary).dy,
        lessThan(tester.getTopLeft(chip('每周')).dy),
      );
      expect(changes, isEmpty);
      await tester.tap(find.widgetWithText(FilledButton, '确认'));
      await tester.pumpAndSettle();
      expect(changes, ['0 8 * * 1,3,5']);
    },
  );

  testWidgets(
    'monthly uses a date wheel, warns about skipped months, and cancels',
    (tester) async {
      final changes = <Object?>[];
      await open(tester, '30 9 31 * *', changes);
      expect(chip('每月'), findsNothing);
      expect(find.textContaining('没有所选日期的月份会跳过'), findsOneWidget);
      expect(find.byType(CupertinoPicker), findsNWidgets(3));
      await tester.tap(find.byType(DropdownButton<ArgsCronRepeat>));
      await tester.pumpAndSettle();
      expect(find.text('每年'), findsNothing);
      await tester.tap(find.text('每小时').last);
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoPicker), findsOneWidget);
      expect(find.text('每小时第 30 分钟运行'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, '取消'));
      await tester.pumpAndSettle();
      expect(changes, isEmpty);
      expect(find.textContaining('每月 31 日 09:30 运行'), findsOneWidget);
    },
  );

  testWidgets(
    'advanced annual schedule stays intact and cannot submit invalid fields',
    (tester) async {
      final changes = <Object?>[];
      const source = '0 8 1 JAN *';
      await open(tester, source, changes);
      final text = find.byType(TextField);
      expect(tester.widget<TextField>(text).controller!.text, source);
      await tester.tap(find.widgetWithText(TextButton, '基础设置'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, '编辑 Cron'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(text).controller!.text, source);
      await tester.enterText(text, '70 8 1 JAN *');
      await tester.pumpAndSettle();
      final confirm = find.widgetWithText(FilledButton, '确认');
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      await tester.enterText(text, '0 8 1-7 * MON');
      await tester.pumpAndSettle();
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(changes, ['0 8 1-7 * MON']);
    },
  );
}
