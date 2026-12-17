@TestOn('vm')
library;

import 'dart:io';

import 'package:test/test.dart';

void main() {
  // 挂载验证见 docs/openspec/changes/style-system/design.md「lint 插件测试」。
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

  test('完整规则表在真实 Flutter SDK 中报告', () async {
    final result = await _analyze('''
import 'package:flutter/widgets.dart';

final Widget a = Container(width: 10, child: Text('a'));
final Widget b = ClipPath(child: Text('b'));
final Widget c = IntrinsicWidth(child: Text('c'));
final Widget d = IntrinsicHeight(child: Text('d'));
final Widget e = Hero(tag: 'e', child: Text('e'));
final Widget f = Row(children: [Text('f')]);
final Widget g = Column(children: [Text('g')]);
final Widget h = Stack(children: [Text('h')]);
final Widget i = Wrap(spacing: 8, children: [Text('i')]);
''');

    expect(result.exitCode, isNot(0), reason: result.output);
    expect(
      'prefer_exui_chain'.allMatches(result.output).length,
      greaterThanOrEqualTo(9),
      reason: result.output,
    );
    for (final hint in [
      'container',
      'clipPath',
      'intrinsicWidth',
      'intrinsicHeight',
      'hero',
      'row()',
      'column()',
      'stack()',
      'toWrap()',
    ]) {
      expect(result.output, contains(hint), reason: result.output);
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}

class _AnalyzeResult {
  _AnalyzeResult(this.exitCode, this.output);

  final int exitCode;
  final String output;
}

Future<_AnalyzeResult> _analyze(String mainSource) async {
  final pluginPath = Directory.current.absolute.path.replaceAll('\\', '/');
  final project = Directory.systemTemp.createTempSync('style_lints_mount_');
  try {
    File('${project.path}/pubspec.yaml').writeAsStringSync('''
name: style_lints_mount
environment:
  sdk: ^3.13.0
dependencies:
  flutter:
    sdk: flutter
''');
    File('${project.path}/analysis_options.yaml').writeAsStringSync('''
plugins:
  style_lints:
    path: '$pluginPath'
    diagnostics:
      prefer_exui_chain: true
''');
    final lib = Directory('${project.path}/lib/ui')
      ..createSync(recursive: true);
    File('${lib.path}/main.dart').writeAsStringSync(mainSource);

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
