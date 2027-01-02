import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/args/args/args_cron_expression.dart';

void main() {
  test('maps only schedules expressible by the four basic forms', () {
    final basic = {
      '30 * * * *': ArgsCronRepeat.hourly,
      '0 8 * * *': ArgsCronRepeat.daily,
      '0 8 * * 1-5': ArgsCronRepeat.weekly,
      '0 8 * * 7': ArgsCronRepeat.weekly,
      '0 8 31 * *': ArgsCronRepeat.monthly,
    };
    for (final item in basic.entries) {
      expect(ArgsCronExpression.tryParse(item.key)?.basicRepeat, item.value);
    }
    for (final expression in ['0 8 1 Jan *', '0 8 1-7 * MON', '*/5 * * * *']) {
      final plan = ArgsCronExpression.tryParse(expression);
      expect(plan, isNotNull);
      expect(plan!.basicRepeat, isNull, reason: expression);
    }
  });

  test('parses OAS ranges, lists, steps, and month and weekday names', () {
    final plan = ArgsCronExpression.tryParse('*/25 8-12/2 1,15 JAN,MAR FRI-7')!;
    expect(plan.fields, [
      [0, 25, 50],
      [8, 10, 12],
      [1, 15],
      [1, 3],
      [0, 5, 6],
    ]);
  });

  test('rejects invalid values, ranges and steps', () {
    for (final expression in [
      '60 8 * * *',
      '0 24 * * *',
      '0 8 0 * *',
      '0 8 * 13 *',
      '0 8 * * 8',
      '*/0 * * * *',
      '5-2 * * * *',
      '0,,1 * * * *',
      '0 8 L * *',
      '0 8 * * MON#1',
      '0 8 * * 1/',
      '0 8 * * 1/2/3',
    ]) {
      expect(
        ArgsCronExpression.tryParse(expression),
        isNull,
        reason: expression,
      );
    }
  });
}
