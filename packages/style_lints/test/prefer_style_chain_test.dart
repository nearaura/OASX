@TestOn('vm')
library;

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:style_lints/src/prefer_style_chain.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(PreferStyleChainTest);
  });
}

@reflectiveTest
class PreferStyleChainTest extends AnalysisRuleTest {
  String _fileName = 'ui/test.dart';

  @override
  String get testFileName => _fileName;

  @override
  bool get addFlutterPackageDep => true;

  @override
  void setUp() {
    rule = PreferStyleChainRule();
    super.setUp();
  }

  Future<void> test_padding_reported() async {
    const source = '''
import 'package:flutter/widgets.dart';

Widget build() {
  return Padding(padding: EdgeInsets.all(8), child: Text('x'));
}
''';
    final start = source.indexOf('Padding(');

    await assertDiagnostics(source, [
      lint(
        start,
        _lengthToSemicolon(source, start),
        messageContainsAll: const ['padded', 'Padding'],
        correctionContains: '链式',
      ),
    ]);
  }

  Future<void> test_decorated_box_reported() async {
    const source = '''
import 'package:flutter/widgets.dart';

Widget build() {
  return DecoratedBox(decoration: BoxDecoration(), child: Text('x'));
}
''';
    final start = source.indexOf('DecoratedBox(');

    await assertDiagnostics(source, [
      lint(
        start,
        _lengthToSemicolon(source, start),
        messageContainsAll: const ['decorated', 'DecoratedBox'],
      ),
    ]);
  }

  Future<void> test_surfaces_path_reported() async {
    _fileName = 'ui/common/surfaces/theme_surface.dart';
    const source = '''
import 'package:flutter/widgets.dart';

Widget build() => Padding(padding: EdgeInsets.zero, child: Text('x'));
''';
    final start = source.indexOf('Padding(');

    await assertDiagnostics(source, [
      lint(start, _lengthToSemicolon(source, start)),
    ]);
  }

  Future<void> test_multi_line_reported() async {
    const source = '''
import 'package:flutter/widgets.dart';

Widget build() => Padding(
  padding: const EdgeInsets.all(8),
  child: const Text('x'),
);
''';
    final start = source.indexOf('Padding(');
    final end = source.indexOf(');', start) + 1;

    await assertDiagnostics(source, [lint(start, end - start)]);
  }

  Future<void> test_import_prefix_reported() async {
    const source = '''
import 'package:flutter/widgets.dart' as w;

w.Widget build() =>
    w.Padding(padding: w.EdgeInsets.zero, child: w.Text('x'));
''';
    final start = source.indexOf('w.Padding(');

    await assertDiagnostics(source, [
      lint(start, _lengthToSemicolon(source, start)),
    ]);
  }

  Future<void> test_const_construct_reported() async {
    const source = '''
import 'package:flutter/widgets.dart';

Widget build() =>
    const Padding(padding: EdgeInsets.zero, child: Text('x'));
''';
    final start = source.indexOf('const Padding(');

    await assertDiagnostics(source, [
      lint(start, _lengthToSemicolon(source, start)),
    ]);
  }

  Future<void> test_no_child_sizedbox_ok() async {
    const source = '''
import 'package:flutter/widgets.dart';

Widget build() => const SizedBox(width: 4, height: 4);
''';

    await assertNoDiagnostics(source);
  }

  Future<void> test_comment_and_string_ok() async {
    const source = '''
import 'package:flutter/widgets.dart';

// Padding(padding: EdgeInsets.zero, child: Text('x')),
const label = 'Padding(';

Widget build() => Text(label);
''';

    await assertNoDiagnostics(source);
  }

  Future<void> test_extension_chain_ok() async {
    const source = '''
import 'package:flutter/widgets.dart';

extension Chain on Widget {
  Widget paddingAll(double value) => this;
}

Widget build() => Text('x').paddingAll(8);
''';

    await assertNoDiagnostics(source);
  }

  Future<void> test_local_class_named_padding_ok() async {
    const source = '''
class Padding {
  const Padding();
}

Padding build() => const Padding();
''';

    await assertNoDiagnostics(source);
  }

  Future<void> test_style_dir_exempt() async {
    _fileName = 'ui/common/style/widget_style.dart';
    const source = '''
import 'package:flutter/widgets.dart';

Widget build() => Padding(padding: EdgeInsets.zero, child: Text('x'));
''';

    await assertNoDiagnostics(source);
  }

  Future<void> test_themes_dir_exempt() async {
    _fileName = 'ui/themes/glass.dart';
    const source = '''
import 'package:flutter/widgets.dart';

Widget build() => Padding(padding: EdgeInsets.zero, child: Text('x'));
''';

    await assertNoDiagnostics(source);
  }

  Future<void> test_non_ui_path_ignored() async {
    _fileName = 'entry.dart';
    const source = '''
import 'package:flutter/widgets.dart';

Widget build() => Padding(padding: EdgeInsets.zero, child: Text('x'));
''';

    await assertNoDiagnostics(source);
  }
}

int _lengthToSemicolon(String source, int start) {
  return source.indexOf(';', start) - start;
}
