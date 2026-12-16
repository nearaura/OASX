import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:flutter_test/flutter_test.dart';

/// 已迁移的样式构造与替代写法。
///
/// 规则见 docs/openspec/changes/style-system/design.md
/// 「守卫规则」一节。
const _replacements = <String, String>{
  'Padding': 'padded / paddingAll / paddingSymmetric / paddingOnly',
  'DecoratedBox': 'decorated',
};

const _stylePrefix = 'lib/ui/common/style/';
const _themePrefix = 'lib/ui/themes/';
const _uiPrefix = 'lib/ui/';

const _bannedPackages = <String>[
  'styled_widget',
  'mix',
  'awesome_extensions',
  'exui',
  'velocity_x',
];

void main() {
  group('已迁移样式构造', () {
    test('页面直接构造被拦截', () {
      final hits = _constructHits(
        "Padding(padding: EdgeInsets.all(8), child: Text('x'))",
      );

      expect(hits, hasLength(1));
      expect(hits.single.message, contains('padded'));
    });

    test('多行与命名参数同样被拦截', () {
      const source = '''
Padding(
  padding: const EdgeInsets.all(8),
  child: const Text('x'),
);
''';

      expect(_constructHits(source), hasLength(1));
    });

    test('注释与字符串不误报', () {
      const source = '''
// Padding(padding: EdgeInsets.all(8), child: Text('x')),
const label = 'Padding(';
''';

      expect(_constructHits(source), isEmpty);
    });

    test('扩展调用通过', () {
      expect(_constructHits("Text('x').paddingAll(8)"), isEmpty);
      expect(_constructHits("Text('x').decorated(BoxDecoration())"), isEmpty);
    });

    test('app/lib/ui 中除扩展与主题外无直接构造', () {
      final violations = <String>[];
      for (final file in _dartFiles(_uiPrefix)) {
        final path = _posix(file.path);
        if (!_isCheckedPath(path)) continue;
        for (final hit in _constructHits(
          file.readAsStringSync(),
          wrap: false,
        )) {
          violations.add('$path:${hit.line}: ${hit.message}');
        }
      }

      expect(violations, isEmpty, reason: violations.join('\n'));
    });
  });

  group('扩展定义位置', () {
    test('页面定义 Widget 或 Text 扩展被拦截', () {
      expect(_extensionHits('extension X on Widget {}\n'), hasLength(1));
      expect(_extensionHits('extension X on Text {}\n'), hasLength(1));
      expect(_extensionHits('extension X on String {}\n'), isEmpty);
    });

    test('lib 中扩展只定义在 style 目录', () {
      final violations = <String>[];
      for (final file in _dartFiles('lib')) {
        final path = _posix(file.path);
        if (path.startsWith(_stylePrefix)) continue;
        for (final hit in _extensionHits(file.readAsStringSync())) {
          violations.add('$path:${hit.line}: ${hit.message}');
        }
      }

      expect(violations, isEmpty, reason: violations.join('\n'));
    });
  });

  group('样式库依赖', () {
    test('lib 不 import 被否样式库', () {
      final violations = <String>[];
      for (final file in _dartFiles('lib')) {
        final path = _posix(file.path);
        for (final hit in _importHits(file.readAsStringSync())) {
          violations.add('$path:${hit.line}: ${hit.message}');
        }
      }

      expect(violations, isEmpty, reason: violations.join('\n'));
    });

    test('pubspec 不声明被否样式库', () {
      final lines = File('pubspec.yaml').readAsLinesSync();
      final violations = <String>[];
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i].trimRight();
        if (!line.startsWith('  ') || line.startsWith('    ')) continue;
        final name = line.split(':').first.trim();
        if (_bannedPackages.contains(name)) {
          violations.add('pubspec.yaml:${i + 1}: $name');
        }
      }

      expect(violations, isEmpty, reason: violations.join('\n'));
    });
  });
}

bool _isCheckedPath(String path) {
  return path.startsWith(_uiPrefix) &&
      !path.startsWith(_stylePrefix) &&
      !path.startsWith(_themePrefix);
}

List<_Hit> _constructHits(String source, {bool wrap = true}) {
  final content = wrap ? 'void _styleFixture() {\n$source\n}\n' : source;
  final unit = parseString(content: content, throwIfDiagnostics: false).unit;
  final visitor = _ConstructVisitor();
  unit.accept(visitor);
  return [
    for (final (offset, name) in visitor.hits)
      _Hit(
        unit.lineInfo.getLocation(offset).lineNumber,
        '直接构造 $name，改用 ${_replacements[name]}',
      ),
  ];
}

List<_Hit> _extensionHits(String source) {
  final unit = parseString(content: source, throwIfDiagnostics: false).unit;
  final violations = <_Hit>[];
  for (final declaration in unit.declarations) {
    if (declaration is! ExtensionDeclaration) continue;
    final onType = declaration.onClause?.extendedType.toSource().trim();
    if (onType == 'Widget' || onType == 'Text') {
      violations.add(
        _Hit(
          unit.lineInfo.getLocation(declaration.offset).lineNumber,
          '样式扩展只能定义在 $_stylePrefix 下',
        ),
      );
    }
  }
  return violations;
}

List<_Hit> _importHits(String source) {
  final unit = parseString(content: source, throwIfDiagnostics: false).unit;
  final violations = <_Hit>[];
  for (final directive in unit.directives) {
    if (directive is! ImportDirective) continue;
    final uri = directive.uri.stringValue ?? '';
    for (final package in _bannedPackages) {
      if (uri.startsWith('package:$package')) {
        violations.add(
          _Hit(
            unit.lineInfo.getLocation(directive.offset).lineNumber,
            '不依赖被否样式库 $package',
          ),
        );
      }
    }
  }
  return violations;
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

class _ConstructVisitor extends RecursiveAstVisitor<void> {
  final hits = <(int, String)>[];

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    _record(node.constructorName.type.name.lexeme, node.offset);
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.target == null) {
      _record(node.methodName.name, node.offset);
    }
    super.visitMethodInvocation(node);
  }

  void _record(String name, int offset) {
    if (_replacements.containsKey(name)) {
      hits.add((offset, name));
    }
  }
}
