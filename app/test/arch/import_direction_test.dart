// 依赖方向守卫，规则。五条规则：1. ui/ 以外不引用 ui/（入口 main.dart、app.dart 除外）；2. ui/ 内按层引用：skeleton（顶层）→ 业务域 → common / themes（底层）。common 可引 themes，themes 不得反向引用渲染部件。3. state/ 按域建子目录，域之间不互引；跨域共用的状态放 state/common/。4. ui/ 下不得引用 dart:io；平台能力经 lib/themes 或 service 的条件导出封装。5. 禁止只有 export 语句的转发文件；统一出口需登记白名单。生成物（*.gr.dart、*.g.dart、*.freezed.dart）不参与判断：auto_route 的 路由表需要引用被生成的页面。 见 docs/architecture.md
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

// 已存在的反向边。只减不增；import 消失后要同步删掉这里。 见 docs/architecture.md
const _allowedExternal = <String>{};

// ui/common/ 已存在的对业务 state 域的反向边。只减不增；import 消失后要同步删掉这里。 见 docs/architecture.md
const _allowedCommonStateEdges = <String>{
  'ui/common/star_project_link.dart -> state/community/star_prompt_state.dart',
  'ui/common/wallpaper/wallpaper_backdrop.dart -> state/wallpaper/wallpaper_state.dart',
  'ui/common/wallpaper/wallpaper_editor_page.dart -> state/wallpaper/wallpaper_state.dart',
};

// 允许只写 export 的统一出口。只减不增。 见 docs/architecture.md
const _exportOnlyAllowed = <String>{'ui/themes/theme.dart'};

void main() {
  final edges = _parseLib(Directory('lib'));

  test('ui/ 以外的代码不引用 ui/', () {
    final actual = edges
        .where(
          (e) =>
              !e.from.startsWith('ui/') &&
              e.from != 'main.dart' &&
              e.from != 'app.dart' &&
              e.to.startsWith('ui/'),
        )
        .map((e) => '${e.from} -> ${e.to}')
        .toSet();

    expect(
      actual.difference(_allowedExternal).toList()..sort(),
      isEmpty,
      reason: '把被引用的类型移出 ui/，不要新增反向依赖。',
    );
    expect(
      _allowedExternal.difference(actual).toList()..sort(),
      isEmpty,
      reason: '这些 import 已经没了，从 _allowedExternal 里删掉。',
    );
  });

  test('下层不引用上层', () {
    final violations =
        edges
            .where((e) => _violation(e) != null)
            .map((e) => _violation(e)!)
            .toSet()
            .toList()
          ..sort();

    expect(
      violations,
      isEmpty,
      reason:
          'ui/ 的分层是 skeleton → 业务域 → common → themes。'
          '要共享的东西放 ui/common，不要从业务域往 skeleton 引。',
    );
  });

  test('ui_state 只依赖状态并保留所属域边界', () {
    String? check(String from, String uri) =>
        _violation(_Edge(from, _resolve(from, uri)!));

    const state = 'ui/ui_state/skeleton/appbar_state.dart';
    expect(
      check('ui/skeleton/a.dart', '../ui_state/skeleton/appbar_state.dart'),
      isNull,
    );
    expect(check(state, '../../skeleton/a.dart'), isNotNull);
    expect(check(state, 'package:oasx/ui/common/b.dart'), isNotNull);
    expect(check(state, '../../root.dart'), isNotNull);
    expect(check(state, '../../skeleton/a.g.dart'), isNotNull);
    expect(check(state, 'package:oasx/state/navigation_state.dart'), isNull);
    expect(
      check('ui/settings/a.dart', '../ui_state/skeleton/appbar_state.dart'),
      isNotNull,
    );
    expect(
      check(
        'ui/ui_state/settings/a.dart',
        'package:oasx/ui/ui_state/submenu/a.dart',
      ),
      isNotNull,
    );
    expect(
      _uiStateDirectives("""
import 'allowed.dart'
    if (dart.library.io) '../../common/native.dart';
export '../../skeleton/shell.dart';
part 'part.dart';
part of '../../common/parent.dart';
"""),
      [
        'allowed.dart',
        '../../common/native.dart',
        '../../skeleton/shell.dart',
        'part.dart',
        '../../common/parent.dart',
      ],
    );
  });

  test('子菜单不引用任务配置域，任务配置不反向引用其他业务 UI 域', () {
    final violations =
        edges
            .where((e) {
              if (e.from.startsWith('ui/submenu/') &&
                  e.to.startsWith('ui/tasks/')) {
                return true;
              }
              if (!e.from.startsWith('ui/tasks/')) return false;
              final layer = _layer(e.to);
              return layer != null &&
                  layer != 'tasks' &&
                  layer != 'common' &&
                  layer != 'themes';
            })
            .map((e) => '${e.from} -> ${e.to}')
            .toSet()
            .toList()
          ..sort();

    expect(
      violations,
      isEmpty,
      reason: '子菜单通过 state/tasks 读数据；配置页不依赖其他业务 UI 域。',
    );
  });

  test('ui/common/ 不引用具体业务 state 域', () {
    final actual = edges
        .where((e) {
          if (!e.from.startsWith('ui/common/')) return false;
          final parts = e.to.split('/');
          return parts.length >= 3 &&
              parts.first == 'state' &&
              parts[1] != 'common';
        })
        .map((e) => '${e.from} -> ${e.to}')
        .toSet();

    expect(
      actual.difference(_allowedCommonStateEdges).toList()..sort(),
      isEmpty,
      reason:
          'ui/common/ 是底层，不引用业务 state 域；共享状态放 state/common/，业务状态由对应 UI 域读取。',
    );
    expect(
      _allowedCommonStateEdges.difference(actual).toList()..sort(),
      isEmpty,
      reason: '这些 import 已经没了，从 _allowedCommonStateEdges 里删掉。',
    );
  });

  test('state/ 各域之间不互相引用', () {
    final violations =
        edges
            .where((e) => _stateViolation(e) != null)
            .map((e) => _stateViolation(e)!)
            .toSet()
            .toList()
          ..sort();

    expect(
      violations,
      isEmpty,
      reason: 'state/ 各域之间不直接 import；跨域共用的状态和 provider 放 state/common/。',
    );
  });

  test('ui/ 下的文件不引用 dart:io', () {
    final lib = Directory('lib');
    final violations = <String>[];
    for (final file in _libDartFiles(lib)) {
      final from = _relativeToLib(file, lib);
      if (!from.startsWith('ui/')) continue;
      if (RegExp(
        r'''^\s*import\s+['"]dart:io['"]''',
        multiLine: true,
      ).hasMatch(file.readAsStringSync())) {
        violations.add(from);
      }
    }
    expect(
      violations..sort(),
      isEmpty,
      reason: 'dart:io 在 Web 上不存在；平台能力放到 lib/themes 或 lib/service，经条件导出封装。',
    );
  });

  test('桌面与通知插件只在 platform/ 下引用', () {
    const guarded = [
      'package:window_manager/',
      'package:tray_manager/',
      'package:flutter_local_notifications/',
    ];
    final lib = Directory('lib');
    final violations = <String>[];
    for (final file in _libDartFiles(lib)) {
      final from = _relativeToLib(file, lib);
      if (from.startsWith('platform/')) continue;
      for (final spec in _directives(file.readAsStringSync())) {
        if (guarded.any(spec.startsWith)) violations.add('$from -> $spec');
      }
    }
    expect(
      violations..sort(),
      isEmpty,
      reason: '平台插件放到 lib/platform/ 下，装配入口经 platform/desktop 的壳接入。',
    );
  });

  test('禁止只有 export 语句的转发文件', () {
    final lib = Directory('lib');
    final violations = <String>[];
    for (final file in _libDartFiles(lib)) {
      final from = _relativeToLib(file, lib);
      if (_exportOnlyAllowed.contains(from)) continue;
      final body = file
          .readAsStringSync()
          .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
          .replaceAll(RegExp(r'//[^\n]*'), '')
          .trim();
      if (body.isEmpty) continue;
      final statements = body
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty);
      if (statements.every(
        (line) => RegExp(r'^export\s+.+;$').hasMatch(line),
      )) {
        violations.add(from);
      }
    }
    expect(
      violations..sort(),
      isEmpty,
      reason: '把实现放到最终目录，调用方直接 import 实现文件；统一出口需登记白名单。',
    );
  });

  test('扫描器能识别相对、package 和条件 import', () {
    final root = Directory.systemTemp.createTempSync('import_direction');
    addTearDown(() => root.deleteSync(recursive: true));
    final lib = Directory('${root.path}/lib')..createSync();
    void write(String path, String source) {
      final file = File('${lib.path}/$path');
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(source);
    }

    write('ui/skeleton/a.dart', '');
    write('ui/settings/b.dart', '');
    write('ui/common/c.dart', '');
    write(
      'ui/settings/d.dart',
      "import '../skeleton/a.dart';\n"
          "import 'package:oasx/ui/common/c.dart';\n"
          "import 'dart:async';\n"
          "export 'b.dart';\n",
    );
    write(
      'state/s.dart',
      "import '../ui/settings/b.dart';\n"
          "import '../ui/common/c.dart' if (dart.library.io) '../ui/skeleton/a.dart';\n",
    );

    final parsed = _parseLib(lib);
    expect(parsed.map((e) => '${e.from} -> ${e.to}').toSet(), {
      'state/s.dart -> ui/settings/b.dart',
      'state/s.dart -> ui/common/c.dart',
      'state/s.dart -> ui/skeleton/a.dart',
      'ui/settings/d.dart -> ui/skeleton/a.dart',
      'ui/settings/d.dart -> ui/common/c.dart',
      'ui/settings/d.dart -> ui/settings/b.dart',
    });
  });
}

List<File> _libDartFiles(Directory lib) => lib
    .listSync(recursive: true)
    .whereType<File>()
    .where((file) => file.path.endsWith('.dart'))
    .toList();

String _relativeToLib(File file, Directory lib) => file.absolute.path
    .replaceAll('\\', '/')
    .substring(lib.absolute.path.replaceAll('\\', '/').length + 1);

// 返回 lib 内所有 import / export 边，路径统一成相对 lib 的 POSIX 形式。 见 docs/architecture.md
List<_Edge> _parseLib(Directory lib) {
  final root = lib.absolute.path.replaceAll('\\', '/');
  final edges = <_Edge>[];
  for (final entity in lib.listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    final from = entity.absolute.path
        .replaceAll('\\', '/')
        .substring(root.length + 1);
    final source = entity.readAsStringSync();
    final specs = _isUiState(from)
        ? _uiStateDirectives(source)
        : _directives(source);
    for (final spec in specs) {
      final to = _resolve(from, spec);
      if (to == null || to.startsWith('../')) continue;
      edges.add(_Edge(from, to));
    }
  }
  return edges
    ..sort((a, b) => '${a.from}${a.to}'.compareTo('${b.from}${b.to}'));
}

// import / export 行里的全部字符串，条件 import 的分支也算。 见 docs/architecture.md
Iterable<String> _directives(String source) sync* {
  final line = RegExp(r'''^\s*(?:import|export)\s+(.+)$''', multiLine: true);
  final quoted = RegExp(r'''['"]([^'"]+)['"]''');
  for (final match in line.allMatches(source)) {
    for (final spec in quoted.allMatches(match.group(1)!)) {
      yield spec.group(1)!;
    }
  }
}

Iterable<String> _uiStateDirectives(String source) sync* {
  final unit = parseString(content: source, throwIfDiagnostics: false).unit;
  for (final directive in unit.directives) {
    final uri = switch (directive) {
      UriBasedDirective() => directive.uri.stringValue,
      PartOfDirective() => directive.uri?.stringValue,
      _ => null,
    };
    if (uri != null) yield uri;
    if (directive is NamespaceDirective) {
      for (final configuration in directive.configurations) {
        final uri = configuration.uri.stringValue;
        if (uri != null) yield uri;
      }
    }
  }
}

String? _resolve(String from, String spec) {
  if (spec.startsWith('package:oasx/')) {
    return p.posix.normalize(spec.substring('package:oasx/'.length));
  }
  if (spec.startsWith('package:') || spec.startsWith('dart:')) return null;
  return p.posix.normalize(p.posix.join(p.posix.dirname(from), spec));
}

// 生成路由表要引用页面，不参与分层判断。 见 docs/architecture.md
bool _generated(String path) =>
    path.endsWith('.gr.dart') ||
    path.endsWith('.g.dart') ||
    path.endsWith('.freezed.dart');

// ui/ 下一级目录即层；ui/ 根文件不参与分层。 见 docs/architecture.md
String? _layer(String path) {
  final parts = path.split('/');
  if (parts.length < 3 || parts.first != 'ui') return null;
  return parts[1] == 'ui_state'
      ? (parts.length >= 4 ? parts[2] : null)
      : parts[1];
}

const _bottom = {'common', 'themes'};

bool _isUiState(String path) => path.startsWith('ui/ui_state/');

String? _violation(_Edge edge) {
  if (_isUiState(edge.from) &&
      edge.to.startsWith('ui/') &&
      !_isUiState(edge.to)) {
    return '${edge.from} -> ${edge.to}';
  }
  if (_generated(edge.to)) return null;
  final from = _layer(edge.from);
  final to = _layer(edge.to);
  if (from == null || to == null || from == to) return null;
  if (from == 'skeleton') return null;
  if (from == 'themes') return '${edge.from} -> ${edge.to}';
  final allowed = _bottom.contains(to);
  return allowed ? null : '${edge.from} -> ${edge.to}';
}

// state/ 下一级目录即域；state/ 根下的平铺文件不参与判断。common 是底层，任何域都可以引用。 见 docs/architecture.md
String? _stateViolation(_Edge edge) {
  final from = edge.from;
  final to = edge.to;
  if (!from.startsWith('state/') || !to.startsWith('state/')) return null;
  final fromParts = from.split('/');
  final toParts = to.split('/');
  if (fromParts.length < 3 || toParts.length < 3) return null;
  final fromDomain = fromParts[1];
  final toDomain = toParts[1];
  if (fromDomain == toDomain || toDomain == 'common') return null;
  return '$from -> $to';
}

class _Edge {
  _Edge(this.from, this.to);

  final String from;
  final String to;
}
