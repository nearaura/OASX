@TestOn('vm')
library;

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:style_lints/src/no_hardcoded_chinese.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(NoHardcodedChineseTest);
    defineReflectiveTests(NoHardcodedChineseL10nTest);
  });
}

@reflectiveTest
class NoHardcodedChineseTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = NoHardcodedChineseRule();
    super.setUp();
  }

  Future<void> test_chineseStringLiteralReported() async {
    const source = "const value = '保存';";
    await assertDiagnostics(source, [lint(source.indexOf("'保存'"), 4)]);
  }

  Future<void> test_chineseInterpolationReported() async {
    const source = "const name = 'x';\nfinal value = '你好\$name';";
    await assertDiagnostics(source, [lint(source.indexOf("'你好"), 3)]);
  }

  Future<void> test_interpolationWithChineseTailReported() async {
    const source = "const name = 'x';\nfinal value = '\$name世界';";
    await assertDiagnostics(source, [
      lint(source.indexOf('世界'), 3, messageContainsAll: const ['中文', 'tr()']),
    ]);
  }

  Future<void> test_rawStringReported() async {
    const source = "const value = r'保存';";
    await assertDiagnostics(source, [lint(source.indexOf("r'保存'"), 5)]);
  }

  Future<void> test_englishLiteralAllowed() async {
    await assertNoDiagnostics("const value = 'Save';");
  }

  Future<void> test_chineseCommentAllowed() async {
    await assertNoDiagnostics('// 保存\nconst value = 1;');
  }

  Future<void> test_chineseKeyInTrCallStillReported() async {
    const source = '''
extension E on String {
  String tr() => this;
}
final value = '保存'.tr();
''';
    await assertDiagnostics(source, [lint(source.indexOf("'保存'"), 4)]);
  }
}

@reflectiveTest
class NoHardcodedChineseL10nTest extends AnalysisRuleTest {
  @override
  String get testFileName => 'l10n/base_messages.dart';

  @override
  void setUp() {
    rule = NoHardcodedChineseRule();
    super.setUp();
  }

  Future<void> test_translationTableAllowed() async {
    await assertNoDiagnostics("const value = '保存';");
  }
}
