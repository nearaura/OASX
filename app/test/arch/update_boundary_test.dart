// 更新域边界守卫：状态层不直接接触通知域或通知存储，关于页与更新面板不互相引用，通知不提供用户删除接口。 见 docs/architecture.md
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final lib = Directory('lib');

  test('state/update 不依赖通知状态或存储', () {
    final violations =
        _filesUnder(lib, 'state/update')
            .where((file) {
              final source = file.readAsStringSync();
              return _imports(source, 'state/notifications/') ||
                  _imports(source, 'notices/');
            })
            .map((file) => _relative(file, lib))
            .toList()
          ..sort();
    expect(
      violations,
      isEmpty,
      reason: '更新状态只通过 UpdateNoticePort 发布，不能直接读取或写入通知域。',
    );
  });

  test('ui/settings 不引用更新面板', () {
    final violations =
        _filesUnder(lib, 'ui/settings')
            .where((file) => _imports(file.readAsStringSync(), 'ui/update/'))
            .map((file) => _relative(file, lib))
            .toList()
          ..sort();
    expect(
      violations,
      isEmpty,
      reason:
          '关于页通过 appUpdateSheetPresenterProvider 打开共享面板，不能直接 import ui/update。',
    );
  });

  test('ui/update 不引用设置页或设置部件', () {
    final violations =
        _filesUnder(lib, 'ui/update')
            .where((file) {
              final source = file.readAsStringSync();
              return _imports(source, 'ui/settings/') ||
                  _imports(source, 'settings_widgets.dart');
            })
            .map((file) => _relative(file, lib))
            .toList()
          ..sort();
    expect(violations, isEmpty, reason: '更新面板只依赖状态和通用 UI，不能反向依赖设置页。');
  });

  test('更新核心不依赖状态管理、平台或存储实现', () {
    final violations =
        _filesUnder(lib, 'update')
            .where((file) {
              final source = file.readAsStringSync();
              return _imports(source, 'dart:io') ||
                  _imports(source, 'flutter_riverpod/') ||
                  _imports(source, 'riverpod/') ||
                  _imports(source, 'platform/') ||
                  _imports(source, 'state/') ||
                  _imports(source, 'store/');
            })
            .map((file) => _relative(file, lib))
            .toList()
          ..sort();
    expect(violations, isEmpty, reason: 'update/ 保持纯契约，状态装配、平台实现和 IO 下载器都在外层。');
  });

  test('清单传输与解析已拆分到各自适配器', () {
    final core = File('${lib.path}/update/update_source.dart')
        .readAsStringSync();
    expect(_imports(core, 'package:http/'), isFalse);
    expect(_imports(core, 'package:xml/'), isFalse);
    final adapter = File('${lib.path}/update/http_update_source.dart')
        .readAsStringSync();
    expect(adapter, contains('HttpUpdateManifestClient'));
    expect(adapter, contains('UpdateManifestSignatureVerifier'));
    expect(adapter, contains('WindowsAppcastParser'));
    expect(adapter, contains('AndroidReleaseJsonParser'));
  });

  test('AppUpdateHost 位于骨架层', () {
    expect(
      File('${lib.path}/ui/update/app_update_host.dart').existsSync(),
      isFalse,
    );
    expect(
      File('${lib.path}/ui/skeleton/app_update_host.dart').existsSync(),
      isTrue,
    );
  });

  test('更新域不直接调用通知删除', () {
    final violations = <String>[];
    for (final file in _dartFiles(lib)) {
      final from = _relative(file, lib);
      if (!from.startsWith('state/update/') && !from.startsWith('ui/update/')) {
        continue;
      }
      final source = file.readAsStringSync();
      if (source.contains('NotificationsController') ||
          RegExp(r'notificationsProvider[\s\S]{0,120}\.remove\(')
              .hasMatch(source)) {
        violations.add(from);
      }
    }
    expect(violations..sort(), isEmpty, reason: '更新域不能拿到通知控制器，也不能绕过端口删除通知记录。');
  });

  test('通知状态不暴露用户删除接口', () {
    final source = File(
      '${lib.path}/state/notifications/notifications_state.dart',
    ).readAsStringSync();
    expect(
      RegExp(
        r'^\s*(?:Future<[^>]+>\s+|void\s+)remove\s*\(',
        multiLine: true,
      ).hasMatch(source),
      isFalse,
      reason: '更新公告和置顶通知只能按保留期限过期，不能提供用户删除入口。',
    );
  });

  test('更新面板的 star 入口走 OAS 仓库统一入口', () {
    final source = File('${lib.path}/ui/update/app_update_sheet.dart')
        .readAsStringSync();
    expect(source, contains('openStarProject'));
    expect(source, contains('starPromptSettingsRow'));
  });
}

List<File> _filesUnder(Directory lib, String directory) =>
    _dartFiles(Directory('${lib.path}/$directory'));

List<File> _dartFiles(Directory directory) => directory
    .listSync(recursive: true)
    .whereType<File>()
    .where((file) => file.path.endsWith('.dart'))
    .toList();

String _relative(File file, Directory lib) => file.absolute.path
    .replaceAll('\\', '/')
    .substring(lib.absolute.path.replaceAll('\\', '/').length + 1);

bool _imports(String source, String target) => RegExp(
  '^\\s*(?:import|export)\\s+[\'"][^\'"]*$target',
  multiLine: true,
).hasMatch(source);
