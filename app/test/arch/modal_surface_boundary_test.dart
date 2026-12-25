import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:flutter_test/flutter_test.dart';

// 模态入口边界守卫：业务代码只能经 showAppDialog / showAppSheet / showAppMenu 打开弹层，且不得再嵌套默认 AlertDialog。 见 docs/openspec/changes/component-system/design.md
const _overlayPath = 'lib/ui/common/app_overlay.dart';

void main() {
  test('lib 不直接调用 Material 弹层入口，也不嵌套 AlertDialog', () {
    final violations = <String>[];
    for (final file in _dartFiles('lib')) {
      final path = _posix(file.path);
      final unit = parseString(
        content: file.readAsStringSync(),
        throwIfDiagnostics: false,
      ).unit;
      unit.accept(
        _ModalVisitor(
          path: path,
          unit: unit,
          violations: violations,
          allowMaterialDialog: path == _overlayPath,
        ),
      );
    }
    expect(violations, isEmpty, reason: violations.join('\n'));
  });
}

class _ModalVisitor extends RecursiveAstVisitor<void> {
  _ModalVisitor({
    required this.path,
    required this.unit,
    required this.violations,
    required this.allowMaterialDialog,
  });

  final String path;
  final CompilationUnit unit;
  final List<String> violations;
  final bool allowMaterialDialog;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (!allowMaterialDialog && node.target == null) {
      final name = node.methodName.name;
      if (name == 'showDialog' || name == 'showModalBottomSheet') {
        violations.add(
          '$path:${_line(node.offset)}: $name 只能经 app_overlay.dart 的统一入口调用',
        );
      }
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (node.constructorName.type.toSource() == 'AlertDialog') {
      violations.add(
        '$path:${_line(node.offset)}: 模态内容不得嵌套 AlertDialog，直接使用玻璃层内容',
      );
    }
    super.visitInstanceCreationExpression(node);
  }

  int _line(int offset) => unit.lineInfo.getLocation(offset).lineNumber;
}

List<File> _dartFiles(String directory) =>
    Directory(directory)
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .toList();

String _posix(String path) => path.replaceAll(r'\', '/');
