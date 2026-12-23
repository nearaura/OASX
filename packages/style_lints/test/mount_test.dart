@TestOn('vm')
library;

import 'dart:io';

import 'package:test/test.dart';
import 'package:style_lints/src/prefer_exui_chain.dart';

void main() {
  // 挂载验证。 见 docs/openspec/changes/style-system/design.md
  test('合法写法在临时 Flutter 工程中分析通过', () async {
    final result = await _analyze('''
import 'package:flutter/widgets.dart';

final Widget app = SizedBox(width: 4, height: 4);
''');

    expect(result.exitCode, 0, reason: result.output);
    expect(result.output, isNot(contains('prefer_exui_chain')));
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('直接构造 Padding 报告 prefer_exui_chain 且退出码非零', () async {
    final result = await _analyze('''
import 'package:flutter/widgets.dart';

final Widget app = Padding(
  padding: EdgeInsets.zero,
  child: Text('x'),
);
''');

    expect(result.exitCode, isNot(0), reason: result.output);
    expect(result.output, contains('prefer_exui_chain'));
    expect(result.output, contains('padding'));
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('每个启用规则报告原生构造，真实链式替代全部通过', () async {
    expect(_nativeCases.keys.toSet(), PreferExuiChainRule.coveredConstructors);
    expect(_chainCases.keys.toSet(), PreferExuiChainRule.coveredConstructors);
    final native = await _analyze(_source(_nativeCases, chains: false));
    expect(native.exitCode, isNot(0), reason: native.output);
    expect(
      'prefer_exui_chain'.allMatches(native.output).length,
      _nativeCases.length,
      reason: native.output,
    );
    final chain = await _analyze(_source(_chainCases, chains: true));
    expect(chain.exitCode, 0, reason: chain.output);
    expect(chain.output, isNot(contains('prefer_exui_chain')));
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('滑块 onChanged 写状态报告 prefer_slider_draft', () async {
    final result = await _analyze(
      '''
import 'package:oasx/state/fake_controller.dart';

class SettingsSliderTile {
  const SettingsSliderTile({
    required this.onChanged,
    required this.onChangeEnd,
  });

  final void Function(double) onChanged;
  final void Function(double) onChangeEnd;
}

void build(FakeController controller) {
  SettingsSliderTile(
    onChanged: (v) => controller.setValue(v),
    onChangeEnd: (v) => controller.commit(v),
  );
}
''',
      extraFiles: const {
        'lib/state/fake_controller.dart': '''
class FakeController {
  void setValue(double value) {}
  void commit(double value) {}
}
''',
      },
      diagnostics: const {'prefer_slider_draft': true},
    );

    expect(result.exitCode, isNot(0), reason: result.output);
    expect(result.output, contains('prefer_slider_draft'));
    expect(result.output, contains('setValue'));
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('可空 child、占位、命名构造和自定义同名类型通过', () async {
    final result = await _analyze('''
import 'package:flutter/material.dart' as f;
class Card extends f.StatelessWidget {
  const Card({super.key, required this.child});
  final f.Widget child;
  @override
  f.Widget build(f.BuildContext context) => child;
}
f.Widget build(f.Widget? child) => f.Container(child: child);
final f.Widget a = f.SizedBox(width: 4);
final f.Widget b = f.Positioned.fill(child: f.Text('b'));
final f.Widget c = Card(child: f.Text('c'));
final f.Widget d = f.Card.filled(child: f.Text('d'));
final f.Widget e = f.Container(child: null);
''');
    expect(result.exitCode, 0, reason: result.output);
  }, timeout: const Timeout(Duration(minutes: 5)));
}

class _AnalyzeResult {
  _AnalyzeResult(this.exitCode, this.output);

  final int exitCode;
  final String output;
}

Future<_AnalyzeResult> _analyze(
  String mainSource, {
  Map<String, String> extraFiles = const {},
  Map<String, bool> diagnostics = const {'prefer_exui_chain': true},
}) async {
  final pluginPath = Directory.current.absolute.path.replaceAll('\\', '/');
  final exuiPath = Directory('../exui').absolute.path.replaceAll('\\', '/');
  final stylePath = Directory('../../app/lib/ui/common/style');
  final project = Directory.systemTemp.createTempSync('style_lints_mount_');
  try {
    File('${project.path}/pubspec.yaml').writeAsStringSync('''
name: oasx
environment:
  sdk: ^3.13.0
dependencies:
  flutter:
    sdk: flutter
  exui:
    path: '$exuiPath'
''');
    final diagnosticsYaml = diagnostics.entries
        .map((entry) => '      ${entry.key}: ${entry.value}')
        .join('\n');
    File('${project.path}/analysis_options.yaml').writeAsStringSync('''
plugins:
  style_lints:
    path: '$pluginPath'
    diagnostics:
$diagnosticsYaml
''');
    final adapters = Directory('${project.path}/lib/ui/common/style')
      ..createSync(recursive: true);
    for (final name in ['style_gap.dart', 'style_animation.dart']) {
      File('${stylePath.path}/$name').copySync('${adapters.path}/$name');
    }
    for (final entry in extraFiles.entries) {
      final file = File('${project.path}/${entry.key}');
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(entry.value);
    }
    final lib = Directory('${project.path}/lib/ui')
      ..createSync(recursive: true);
    File('${lib.path}/main.dart').writeAsStringSync(mainSource);
    await Process.run(
      'flutter',
      ['pub', 'get'],
      workingDirectory: project.path,
      runInShell: true,
    );

    final process = await Process.run(
      'flutter',
      ['analyze', '--no-fatal-infos'],
      workingDirectory: project.path,
      runInShell: true,
    );
    return _AnalyzeResult(
      process.exitCode,
      '${process.stdout}\n${process.stderr}',
    );
  } finally {
    project.deleteSync(recursive: true);
  }
}

String _source(Map<String, String> cases, {required bool chains}) =>
    '''
import 'package:flutter/material.dart';
${chains ? "import 'package:exui/exui.dart';\nimport 'package:oasx/ui/common/style/style_gap.dart';" : ""}
const key = ValueKey('wrapper');
const child = Text('content');
const shape = ShapeDecoration(shape: CircleBorder());
${cases.entries.map((entry) => 'final Widget case${entry.key} = ${entry.value};').join('\n')}
''';

const _nativeCases = <String, String>{
  "Padding": "Padding(key: key, padding: EdgeInsetsDirectional.only(start: 8), child: child)",
  "DecoratedBox": "DecoratedBox(key: key, decoration: shape, position: DecorationPosition.foreground, child: child)",
  "Container": "Container(key: key, decoration: shape, foregroundDecoration: shape, transform: Matrix4.identity(), child: child)",
  "Center": "Center(key: key, widthFactor: 2, child: child)",
  "Align":
      "Align(key: key, alignment: AlignmentDirectional.topStart, child: child)",
  "SizedBox": "SizedBox(key: key, width: 20, child: child)",
  "Expanded": "Expanded(key: key, flex: 2, child: child)",
  "Flexible": "Flexible(key: key, flex: 2, fit: FlexFit.tight, child: child)",
  "Positioned": "Positioned(key: key, left: 2, width: 20, child: child)",
  "SafeArea": "SafeArea(key: key, left: false, minimum: EdgeInsets.all(2), maintainBottomViewPadding: true, child: child)",
  "Opacity": "Opacity(key: key, opacity: 0.5, alwaysIncludeSemantics: true, child: child)",
  "ClipRRect": "ClipRRect(key: key, borderRadius: BorderRadiusDirectional.circular(4), clipBehavior: Clip.hardEdge, child: child)",
  "ClipOval": "ClipOval(key: key, clipBehavior: Clip.hardEdge, child: child)",
  "ClipPath": "ClipPath(key: key, clipBehavior: Clip.hardEdge, child: child)",
  "ColoredBox": "ColoredBox(key: key, color: Color(0xff112233), child: child)",
  "ConstrainedBox": "ConstrainedBox(key: key, constraints: BoxConstraints(maxWidth: 40), child: child)",
  "FittedBox": "FittedBox(key: key, fit: BoxFit.cover, alignment: AlignmentDirectional.topStart, clipBehavior: Clip.hardEdge, child: child)",
  "IntrinsicWidth":
      "IntrinsicWidth(key: key, stepWidth: 4, stepHeight: 8, child: child)",
  "IntrinsicHeight": "IntrinsicHeight(key: key, child: child)",
  "Hero":
      "Hero(key: key, tag: 123, transitionOnUserGestures: true, child: child)",
  "GestureDetector": "GestureDetector(key: key, onTapMove: (_) {}, trackpadScrollCausesScale: true, child: child)",
  "Offstage": "Offstage(key: key, offstage: false, child: child)",
  "AspectRatio": "AspectRatio(key: key, aspectRatio: 2, child: child)",
  "FractionallySizedBox": "FractionallySizedBox(key: key, widthFactor: 0.5, alignment: AlignmentDirectional.topStart, child: child)",
  "LimitedBox": "LimitedBox(key: key, maxWidth: 40, child: child)",
  "Card": "Card(key: key, shadowColor: Color(0xff112233), surfaceTintColor: Color(0xff445566), child: child)",
  "ClipRect": "ClipRect(key: key, clipBehavior: Clip.antiAlias, child: child)",
  "Transform": "Transform(key: key, transform: Matrix4.identity(), filterQuality: FilterQuality.high, child: child)",
  "Row": "Row(key: key, spacing: 2, children: [child])",
  "Column": "Column(key: key, spacing: 2, children: [child])",
  "Stack": "Stack(key: key, fit: StackFit.expand, children: [child])",
  "Wrap": "Wrap(key: key, runSpacing: 2, children: [child])",
};

const _chainCases = <String, String>{
  "Padding": "child.padding(EdgeInsetsDirectional.only(start: 8), key: key)",
  "DecoratedBox": "child.decoratedBox(key: key, decoration: shape, position: DecorationPosition.foreground)",
  "Container": "child.container(key: key, decoration: shape, foregroundDecoration: shape, transform: Matrix4.identity())",
  "Center": "child.center(key: key, widthFactor: 2)",
  "Align": "child.align(key: key, alignment: AlignmentDirectional.topStart)",
  "SizedBox": "child.sizedBox(key: key, width: 20)",
  "Expanded": "child.flex(key: key, flex: 2, fit: FlexFit.tight)",
  "Flexible": "child.flex(key: key, flex: 2, fit: FlexFit.tight)",
  "Positioned": "child.positioned(key: key, left: 2, width: 20)",
  "SafeArea": "child.safeArea(key: key, left: false, minimum: EdgeInsets.all(2), maintainBottomViewPadding: true)",
  "Opacity": "child.opacity(0.5, key: key, alwaysIncludeSemantics: true)",
  "ClipRRect": "child.clipRRect(key: key, borderRadius: BorderRadiusDirectional.circular(4), clipBehavior: Clip.hardEdge)",
  "ClipOval": "child.clipOval(key: key, clipBehavior: Clip.hardEdge)",
  "ClipPath": "child.clipPath(key: key, clipBehavior: Clip.hardEdge)",
  "ColoredBox": "child.coloredBox(Color(0xff112233), key: key)",
  "ConstrainedBox": "child.constrainedBox(key: key, constraints: BoxConstraints(maxWidth: 40))",
  "FittedBox": "child.fittedBox(key: key, fit: BoxFit.cover, alignment: AlignmentDirectional.topStart, clipBehavior: Clip.hardEdge)",
  "IntrinsicWidth":
      "child.intrinsicWidthWith(key: key, stepWidth: 4, stepHeight: 8)",
  "IntrinsicHeight": "child.intrinsicHeight(key: key)",
  "Hero": "child.hero(123, key: key, transitionOnUserGestures: true)",
  "GestureDetector": "child.gestureDetector(key: key, onTapMove: (_) {}, trackpadScrollCausesScale: true)",
  "Offstage": "child.offstage(key: key, offstage: false)",
  "AspectRatio": "child.aspectRatio(key: key, aspectRatio: 2)",
  "FractionallySizedBox": "child.fractionallySizedBox(key: key, widthFactor: 0.5, alignment: AlignmentDirectional.topStart)",
  "LimitedBox": "child.limitedBox(key: key, maxWidth: 40)",
  "Card": "child.card(key: key, shadowColor: Color(0xff112233), surfaceTintColor: Color(0xff445566))",
  "ClipRect": "child.clipRect(key: key, clipBehavior: Clip.antiAlias)",
  "Transform": "child.transform(key: key, transform: Matrix4.identity(), filterQuality: FilterQuality.high)",
  "Row": "[child].row(key: key, spacing: 2)",
  "Column": "[child].column(key: key, spacing: 2)",
  "Stack": "[child].stack(key: key, fit: StackFit.expand)",
  "Wrap": "[child].toWrap(key: key, runSpacing: 2)",
};
