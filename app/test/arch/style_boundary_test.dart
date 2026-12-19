import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:flutter_test/flutter_test.dart';

/// 样式边界守卫。规则见 docs/openspec/changes/style-system/design.md
/// 「一、依赖与 API 使用」与「三、代码质量管理体系」。
///
/// 链式调用统一来自 `package:exui/exui.dart`；exui 未覆盖、styled_widget 原有的
/// 效果只在 `lib/ui/common/style/style_gap.dart` 里补最小适配。页面和主题实现
/// 不得再定义 Widget/Text/Icon 等样式扩展，也不得重新引入被替换的样式库。
const _gapPrefix = 'lib/ui/common/style/';
const _bannedPackages = <String>[
  'styled_widget',
  'mix',
  'awesome_extensions',
  'velocity_x',
];

void main() {
  group('样式扩展定义位置', () {
    test('页面定义 Widget 或 Text 扩展被拦截', () {
      expect(_extensionHits('extension X on Widget {}\n'), hasLength(1));
      expect(_extensionHits('extension X on Text {}\n'), hasLength(1));
      expect(_extensionHits('extension X on List<Widget> {}\n'), hasLength(1));
      expect(_extensionHits('extension X on String {}\n'), isEmpty);
    });

    test('lib 中样式扩展只定义在 gap 适配目录', () {
      final violations = <String>[];
      for (final file in _dartFiles('lib')) {
        final path = _posix(file.path);
        if (path.startsWith(_gapPrefix)) continue;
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

    test('pubspec 声明 exui 且不声明被否样式库', () {
      final lines = File('pubspec.yaml').readAsLinesSync();
      final violations = <String>[];
      var exuiFound = false;
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i].trimRight();
        if (!line.startsWith('  ') || line.startsWith('    ')) continue;
        final name = line.split(':').first.trim();
        if (name == 'exui') exuiFound = true;
        if (_bannedPackages.contains(name)) {
          violations.add('pubspec.yaml:${i + 1}: $name');
        }
      }

      expect(violations, isEmpty, reason: violations.join('\n'));
      expect(exuiFound, isTrue, reason: 'exui 必须作为直接依赖声明');
    });
  });
}

List<_Hit> _extensionHits(String source) {
  final unit = parseString(content: source, throwIfDiagnostics: false).unit;
  final violations = <_Hit>[];
  for (final declaration in unit.declarations) {
    if (declaration is! ExtensionDeclaration) continue;
    final onType = declaration.onClause?.extendedType.toSource().trim();
    if (onType == 'Widget' ||
        onType == 'Text' ||
        onType == 'TextSpan' ||
        onType == 'Icon' ||
        onType == 'List<Widget>') {
      violations.add(
        _Hit(
          unit.lineInfo.getLocation(declaration.offset).lineNumber,
          '样式扩展只能定义在 $_gapPrefix 下',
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
