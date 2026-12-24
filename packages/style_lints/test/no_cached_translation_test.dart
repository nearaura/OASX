@TestOn('vm')
library;

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:style_lints/src/no_cached_translation.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(NoCachedTranslationTest);
    defineReflectiveTests(NoCachedTranslationL10nTest);
  });
}

@reflectiveTest
class NoCachedTranslationTest extends AnalysisRuleTest {
  @override
  String get testFileName => 'ui/settings/settings_view.dart';

  @override
  void setUp() {
    rule = NoCachedTranslationRule();
    super.setUp();
  }

  Future<void> test_staticFinalTrReported() async {
    const source = '''
extension E on String {
  String tr() => this;
}
class Page {
  static final meta = {'label': 'menuHome'.tr()};
}
''';
    await assertDiagnostics(source, [
      lint(source.indexOf("'menuHome'.tr()"), 15),
    ]);
  }

  Future<void> test_topLevelFinalTrReported() async {
    const source = '''
extension E on String {
  String tr() => this;
}
final label = 'menuHome'.tr();
''';
    await assertDiagnostics(source, [
      lint(source.indexOf("'menuHome'.tr()"), 15),
    ]);
  }

  Future<void> test_staticFinalAppLocaleTextAllowed() async {
    const source = '''
class AppLocale {
  static String text(String languageCode, String key) => key;
}
class Page {
  static final label = AppLocale.text('zh', 'menuHome');
}
''';
    await assertNoDiagnostics(source);
  }

  Future<void> test_providerDeclarationAllowed() async {
    const source = '''
extension E on String {
  String tr() => this;
}
class Provider<T> {
  const Provider(T Function(dynamic ref) create);
}
final menuProvider = Provider((ref) => ['menuHome'.tr()]);
''';
    await assertNoDiagnostics(source);
  }

  Future<void> test_methodBodyTrAllowed() async {
    const source = '''
extension E on String {
  String tr() => this;
}
class Page {
  String label() => 'menuHome'.tr();
}
''';
    await assertNoDiagnostics(source);
  }

  Future<void> test_staticFinalConstantAllowed() async {
    await assertNoDiagnostics("class Page { static final key = 'menuHome'; }");
  }
}

@reflectiveTest
class NoCachedTranslationL10nTest extends AnalysisRuleTest {
  @override
  String get testFileName => 'l10n/base_messages.dart';

  @override
  void setUp() {
    rule = NoCachedTranslationRule();
    super.setUp();
  }

  Future<void> test_l10nDirectoryAllowed() async {
    const source = '''
extension E on String {
  String tr() => this;
}
final label = 'menuHome'.tr();
''';
    await assertNoDiagnostics(source);
  }
}
