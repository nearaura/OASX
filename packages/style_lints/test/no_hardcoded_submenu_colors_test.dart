@TestOn('vm')
library;

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:style_lints/src/no_hardcoded_submenu_colors.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(NoHardcodedSubmenuColorsTest);
  });
}

@reflectiveTest
class NoHardcodedSubmenuColorsTest extends AnalysisRuleTest {
  @override
  String get testFileName => 'ui/submenu/task_definition_menu.dart';

  @override
  void setUp() {
    rule = NoHardcodedSubmenuColorsRule();
    super.setUp();
  }

  Future<void> test_toolbarColorConstructorReported() async {
    const source = '''
class Color {
  const Color(int value);
}

class _TaskToolbar {
  const _TaskToolbar() : fill = const Color(0xff112233);
  final Color fill;
}
''';
    final start = source.indexOf('const Color(0xff112233)');
    await assertDiagnostics(source, [
      lint(start, 'const Color(0xff112233)'.length),
    ]);
  }

  Future<void> test_toolbarColorsConstantReported() async {
    const source = '''
class Colors {
  static const white = 1;
}

class _TaskToolbar {
  const _TaskToolbar() : fill = Colors.white;
  final int fill;
}
''';
    final start = source.indexOf('Colors.white');
    await assertDiagnostics(source, [lint(start, 'Colors.white'.length)]);
  }

  Future<void> test_otherSubmenuWidgetIsNotReported() async {
    const source = '''
class Color {
  const Color(int value);
}

class _TaskDeviceHeader {
  const _TaskDeviceHeader() : fill = const Color(0xff112233);
  final Color fill;
}
''';
    await assertNoDiagnostics(source);
  }
}
