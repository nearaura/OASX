// 二级菜单目录结构守卫：layout/submenu 不直接引用 layout/menu，共享件放 layout/ 或 ui/common/。 见 docs/openspec/changes/style-sidebar-appbar/design.md
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _own = 'ui/skeleton/layout/submenu/';
const _forbidden = 'ui/skeleton/layout/menu/';

void main() {
  test('layout/submenu 目录存在，供二级菜单逻辑落地', () {
    expect(Directory('lib/$_own').existsSync(), isTrue);
  });

  test('layout/submenu 不引用 layout/menu', () {
    final lib = Directory('lib');
    final violations = <String>[];
    for (final file in Directory('lib/$_own').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      final from = file.absolute.path
          .replaceAll('\\', '/')
          .substring(lib.absolute.path.replaceAll('\\', '/').length + 1);
      for (final spec in _directives(file.readAsStringSync())) {
        final violation = _violation(from, spec);
        if (violation != null) violations.add(violation);
      }
    }
    expect(violations..sort(), isEmpty, reason: violations.join('\n'));
  });

  test('守卫能识别 package 与相对路径的跨目录引用', () {
    expect(
      _violation('${_own}a.dart', 'package:oasx/$_forbidden/b.dart'),
      isNotNull,
    );
    expect(_violation('${_own}a.dart', '../menu/b.dart'), isNotNull);
    expect(
      _violation('${_own}a.dart', 'package:oasx/ui/common/c.dart'),
      isNull,
    );
    expect(_violation('${_own}a.dart', 'package:oasx/${_own}b.dart'), isNull);
  });
}

Iterable<String> _directives(String source) sync* {
  final line = RegExp(r'''^\s*(?:import|export)\s+(.+)$''', multiLine: true);
  final quoted = RegExp(r'''['"]([^'"]+)['"]''');
  for (final match in line.allMatches(source)) {
    for (final spec in quoted.allMatches(match.group(1)!)) {
      yield spec.group(1)!;
    }
  }
}

String? _violation(String from, String spec) {
  String? to;
  if (spec.startsWith('package:oasx/')) {
    to = p.posix.normalize(spec.substring('package:oasx/'.length));
  } else if (!spec.startsWith('package:') && !spec.startsWith('dart:')) {
    to = p.posix.normalize(p.posix.join(p.posix.dirname(from), spec));
  }
  if (to == null || !to.startsWith(_forbidden)) return null;
  return '$from -> $spec';
}
