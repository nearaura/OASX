import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:flutter_test/flutter_test.dart';

// 轻提示边界守卫：showFeedback 是唯一入口，业务代码不得直接调原生 SnackBar 或 Get.snackbar。 见 docs/openspec/changes/component-system/design.md$7
const _entryFile = 'lib/ui/common/feedback.dart';

// 依赖 SnackBar closed/close 语义的撤销窗口调用可在上一行写此标记豁免。 见 docs/openspec/changes/component-system/design.md$7
const _allowUndoMarker = 'feedback-boundary: allow-undo';

void main() {
  group('轻提示入口规则', () {
    test('能识别原生 SnackBar 与 Get.snackbar 调用', () {
      expect(
        _hits(_wrap('ScaffoldMessenger.of(context).showSnackBar(x);')),
        hasLength(1),
      );
      expect(_hits(_wrap('messenger..showSnackBar(x);')), hasLength(1));
      expect(_hits(_wrap("Get.snackbar('a', 'b');")), hasLength(1));
      expect(_hits(_wrap("showFeedback(context, 'ok');")), isEmpty);
      expect(
        _hits(_wrap('final notice = messenger.showSnackBar(x);')),
        hasLength(1),
      );
    });

    test('带豁免标记的调用放过，未标记的照拦', () {
      expect(
        _hits(
          'void f() {\n'
          '  // $_allowUndoMarker 见 docs/openspec/changes/component-system/design.md\$7\n'
          '  messenger.showSnackBar(x);\n'
          '}',
        ),
        isEmpty,
      );
      expect(
        _hits(
          'void f() {\n'
          '  // 显示提示\n'
          '  messenger.showSnackBar(x);\n'
          '}',
        ),
        hasLength(1),
      );
      expect(
        _hits(
          'void f() {\n'
          '  messenger.showSnackBar(x); // $_allowUndoMarker\n'
          '}',
        ),
        isEmpty,
      );
    });

    test('lib 中原生轻提示调用只留在唯一入口文件', () {
      final violations = <String>[];
      for (final file in _dartFiles('lib')) {
        final path = _posix(file.path);
        if (path == _entryFile) continue;
        for (final hit in _hits(file.readAsStringSync())) {
          violations.add('$path:${hit.line}: ${hit.message}');
        }
      }

      expect(violations, isEmpty, reason: violations.join('\n'));
    });
  });
}

String _wrap(String statement) => 'void f() { $statement }';

List<_Hit> _hits(String source) {
  final unit = parseString(content: source, throwIfDiagnostics: false).unit;
  final visitor = _SnackbarCallVisitor();
  unit.accept(visitor);
  final lines = source.split('\n');
  final hits = <_Hit>[];
  for (final node in visitor.nodes) {
    final line = unit.lineInfo.getLocation(node.offset).lineNumber;
    if (_exempted(lines, line)) continue;
    hits.add(_Hit(line, '轻提示只能走 showFeedback，禁止直接调用 ${node.methodName.name}'));
  }
  return hits;
}

bool _exempted(List<String> lines, int line) {
  if (line < 1 || line > lines.length) return false;
  final current = lines[line - 1];
  if (current.contains(_allowUndoMarker)) return true;
  return line >= 2 && lines[line - 2].contains(_allowUndoMarker);
}

class _SnackbarCallVisitor extends RecursiveAstVisitor<void> {
  final List<MethodInvocation> nodes = [];

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final name = node.methodName.name;
    if (name == 'showSnackBar' ||
        (name == 'snackbar' && node.target?.toString() == 'Get')) {
      nodes.add(node);
    }
    super.visitMethodInvocation(node);
  }
}

List<File> _dartFiles(String directory) {
  return Directory(directory)
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .toList();
}

String _posix(String path) => path.replaceAll('\\', '/');

class _Hit {
  _Hit(this.line, this.message);

  final int line;
  final String message;
}
