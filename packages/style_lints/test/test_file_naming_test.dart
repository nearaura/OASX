@TestOn('vm')
library;

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:style_lints/src/test_file_naming.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(TestFileNamingTest);
  });
}

@reflectiveTest
class TestFileNamingTest extends AnalysisRuleTest {
  String? _filePath;

  @override
  String get testFileName => _filePath ?? 'test/fake_test.dart';

  @override
  void setUp() {
    rule = TestFileNamingRule();
    super.setUp();
  }

  static const _unitSource = '''
void test(Object name, Object body) {}
void main() {
  test('a', () {});
}
''';

  static const _widgetSource = '''
void testWidgets(Object name, Object body) {}
void main() {
  testWidgets('a', (tester) async {});
}
''';

  static const _mixedSource = '''
void test(Object name, Object body) {}
void testWidgets(Object name, Object body) {}
void main() {
  test('a', () {});
  testWidgets('b', (tester) async {});
}
''';

  Future<void> _expectNamingLint(String fileName, String source) async {
    _filePath = fileName;
    await assertDiagnostics(source, [
      lint(
        0,
        source.length,
        messageContainsAll: const ['测试文件命名与内容不符'],
      ),
    ]);
  }

  Future<void> test_widget_in_test_file_reported() =>
      _expectNamingLint('test/fake_test.dart', _widgetSource);

  Future<void> test_unit_in_widget_test_file_reported() =>
      _expectNamingLint('test/fake_widget_test.dart', _unitSource);

  Future<void> test_mixed_in_unit_test_file_reported() =>
      _expectNamingLint('test/fake_test.dart', _mixedSource);

  Future<void> test_mixed_in_widget_test_file_reported() =>
      _expectNamingLint('test/fake_widget_test.dart', _mixedSource);

  Future<void> test_widget_in_widget_file_allowed() async {
    _filePath = 'test/fake_widget_test.dart';
    await assertNoDiagnostics(_widgetSource);
  }

  Future<void> test_unit_in_unit_file_allowed() async {
    _filePath = 'test/fake_test.dart';
    await assertNoDiagnostics(_unitSource);
  }

  Future<void> test_non_test_file_ignored() async {
    _filePath = 'test/support.dart';
    await assertNoDiagnostics(_widgetSource);
  }
}
