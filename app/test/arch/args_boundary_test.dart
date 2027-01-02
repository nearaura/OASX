// args UI 域内目录依赖守卫。 见 docs/architecture.md$2.5
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _domain = 'ui/args/';
const _compat = 'ui/args/args_legacy_compat.dart';
const _layers = ['tasks', 'groups', 'components', 'common'];

String? _violation(String from, String to) {
  if (!from.startsWith(_domain) || !to.startsWith(_domain)) return null;
  final fromLayer = _layerOf(from);
  final toLayer = _layerOf(to);
  if (fromLayer == null) return null;
  if (to == _compat) {
    return '$from -> $to: 子目录不能引用旧版兼容层';
  }
  if (toLayer == null) {
    return '$from -> $to: 子目录不能引用域根页面';
  }
  final fromIndex = _layers.indexOf(fromLayer);
  final toIndex = _layers.indexOf(toLayer);
  if (toIndex < fromIndex) {
    return '$from -> $to: 只能引用本层或更下层';
  }
  return null;
}

String? _layerOf(String path) {
  final rest = path.substring(_domain.length);
  final slash = rest.indexOf('/');
  if (slash < 0) return null;
  final layer = rest.substring(0, slash);
  return _layers.contains(layer) ? layer : null;
}

List<({String from, String to})> _edges() {
  final edges = <({String from, String to})>[];
  for (final entity in Directory('lib/ui/args').listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    final from = p.posix.joinAll(p.split(p.relative(entity.path, from: 'lib')));
    final unit = parseString(
      content: entity.readAsStringSync(),
      path: entity.path,
      throwIfDiagnostics: false,
    ).unit;
    for (final directive in unit.directives.whereType<ImportDirective>()) {
      final uri = directive.uri.stringValue;
      if (uri == null) continue;
      String? to;
      if (uri.startsWith('package:oasx/')) {
        to = uri.substring('package:oasx/'.length);
      } else if (!uri.contains(':')) {
        to = p.posix.normalize(p.posix.join(p.posix.dirname(from), uri));
      }
      if (to == null || !to.startsWith(_domain)) continue;
      edges.add((from: from, to: to));
    }
  }
  return edges;
}

void main() {
  test('args 子目录只按 tasks → groups → components → common 向下引用', () {
    final violations =
        _edges()
            .map((edge) => _violation(edge.from, edge.to))
            .whereType<String>()
            .toSet()
            .toList()
          ..sort();
    expect(violations, isEmpty, reason: '把共享件放更下层，子目录不要反向引用或引用域根页面。');
  });

  test('args 目录守卫规则接受向下和同层引用', () {
    expect(
      _violation('ui/args/args_view.dart', 'ui/args/tasks/a.dart'),
      isNull,
    );
    expect(_violation('ui/args/args_view.dart', _compat), isNull);
    expect(_violation('ui/args/tasks/a.dart', 'ui/args/groups/b.dart'), isNull);
    expect(
      _violation('ui/args/groups/a.dart', 'ui/args/components/b.dart'),
      isNull,
    );
    expect(
      _violation('ui/args/components/a.dart', 'ui/args/common/b.dart'),
      isNull,
    );
    expect(
      _violation('ui/args/common/a.dart', 'ui/args/common/b.dart'),
      isNull,
    );
  });

  test('args 目录守卫规则拒绝向上和根页面引用', () {
    expect(_violation('ui/args/tasks/a.dart', 'ui/args/a.dart'), isNotNull);
    expect(_violation('ui/args/tasks/a.dart', _compat), isNotNull);
    expect(
      _violation('ui/args/groups/a.dart', 'ui/args/tasks/b.dart'),
      isNotNull,
    );
    expect(
      _violation('ui/args/components/a.dart', 'ui/args/groups/b.dart'),
      isNotNull,
    );
    expect(
      _violation('ui/args/common/a.dart', 'ui/args/components/b.dart'),
      isNotNull,
    );
  });
}
