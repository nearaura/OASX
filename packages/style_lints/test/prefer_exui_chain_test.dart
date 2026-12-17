@TestOn('vm')
library;

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:style_lints/src/prefer_exui_chain.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(PreferExuiChainTest);
  });
}

@reflectiveTest
class PreferExuiChainTest extends AnalysisRuleTest {
  String _fileName = 'ui/test.dart';

  @override
  String get testFileName => _fileName;

  @override
  bool get addFlutterPackageDep => true;

  @override
  void setUp() {
    rule = PreferExuiChainRule();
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
        messageContainsAll: const ['padding', 'Padding'],
        correctionContains: 'exui',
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
        messageContainsAll: const ['decoratedBox', 'DecoratedBox'],
      ),
    ]);
  }

  Future<void> test_center_reported() async {
    const source = '''
import 'package:flutter/widgets.dart';

Widget build() => Center(child: Text('x'));
''';
    final start = source.indexOf('Center(');

    await assertDiagnostics(source, [
      lint(start, _lengthToSemicolon(source, start)),
    ]);
  }

  Future<void> test_sized_box_with_child_reported() async {
    const source = '''
import 'package:flutter/widgets.dart';

Widget build() => SizedBox(width: 100, child: Text('x'));
''';
    final start = source.indexOf('SizedBox(');

    await assertDiagnostics(source, [
      lint(start, _lengthToSemicolon(source, start)),
    ]);
  }

  Future<void> test_sized_box_placeholder_ok() async {
    const source = '''
import 'package:flutter/widgets.dart';

Widget build() => const SizedBox(width: 4, height: 4);
''';

    await assertNoDiagnostics(source);
  }

  Future<void> test_sized_box_named_constructor_ok() async {
    const source = '''
import 'package:flutter/widgets.dart';

Widget build() => const SizedBox.shrink();
''';

    await assertNoDiagnostics(source);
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

  Future<void> test_keyed_construct_ok() async {
    const source = '''
import 'package:flutter/widgets.dart';

Widget build(Key key) =>
    Padding(key: key, padding: EdgeInsets.zero, child: Text('x'));
''';

    await assertNoDiagnostics(source);
  }

  Future<void> test_edge_insets_geometry_ok() async {
    const source = '''
import 'package:flutter/widgets.dart';

Widget build(EdgeInsetsGeometry padding) =>
    Padding(padding: padding, child: Text('x'));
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

  Future<void> test_exui_chain_ok() async {
    const source = '''
import 'package:flutter/widgets.dart';

extension Chain on Widget {
  Widget center() => this;
}

Widget build() => Text('x').center();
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
    _fileName = 'ui/common/style/style_gap.dart';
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
