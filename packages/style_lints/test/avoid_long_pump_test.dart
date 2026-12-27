@TestOn('vm')
library;

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:style_lints/src/avoid_long_pump.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidLongPumpTest);
  });
}

@reflectiveTest
class AvoidLongPumpTest extends AnalysisRuleTest {
  @override
  String get testFileName => 'test/fake_test.dart';

  @override
  void setUp() {
    rule = AvoidLongPumpRule();
    super.setUp();
  }

  String _source(String call) =>
      '''
class WidgetTester {
  Future<void> pump([Object? duration]) async {}
  Future<void> pumpAndSettle() async {}
}

void test(WidgetTester tester) async {
  await $call;
}
''';

  Future<void> _expectLint(String call) async {
    final source = _source(call);
    await assertDiagnostics(source, [
      lint(
        source.indexOf(call),
        call.length,
        messageContainsAll: const ['ensureVisible', 'scrollUntilVisible'],
      ),
    ]);
  }

  Future<void> test_seconds_pump_reported() =>
      _expectLint('tester.pump(const Duration(seconds: 5))');

  Future<void> test_two_seconds_pump_reported() =>
      _expectLint('tester.pump(const Duration(seconds: 2))');

  Future<void> test_minutes_pump_reported() =>
      _expectLint('tester.pump(const Duration(minutes: 1))');

  Future<void> test_over_one_second_milliseconds_pump_reported() =>
      _expectLint('tester.pump(const Duration(milliseconds: 1500))');

  Future<void> test_short_pump_allowed() async {
    const source = '''
class WidgetTester {
  Future<void> pump([Object? duration]) async {}
  Future<void> pumpAndSettle() async {}
}

void test(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
}
''';
    await assertNoDiagnostics(source);
  }
}
