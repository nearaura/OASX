// 仓库资产守卫：docs/ 不收截图等位图（截图走 PR 附件），被跟踪单文件不超过 512 KB，超限须登记。 见 docs/architecture.md$2.5
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  final policy = jsonDecode(
    File('tool/repo_asset_policy.json').readAsStringSync(),
  ) as Map<String, Object?>;
  final maxBytes = policy['maxBytes']! as int;
  final allowedLargeFiles = (policy['allowedLargeFiles']! as List)
      .cast<String>()
      .toSet();
  final imageExtensions = (policy['docsImageExtensions']! as List)
      .cast<String>()
      .toSet();
  final repoRoot = Directory.current.parent;
  final result = Process.runSync(
    'git',
    ['ls-files', '-z'],
    workingDirectory: repoRoot.path,
    stdoutEncoding: utf8,
  );
  if (result.exitCode != 0) {
    fail('git ls-files 失败: ${result.stderr}');
  }
  final tracked = (result.stdout as String)
      .split('\x00')
      .where((s) => s.isNotEmpty)
      .toList();

  test('docs/ 不新增截图等位图', () {
    final actual = tracked
        .where(
          (path) =>
              path.startsWith('docs/') &&
              imageExtensions.contains(p.extension(path).toLowerCase()),
        )
        .toSet();

    expect(
      actual.toList()..sort(),
      isEmpty,
      reason: 'UI 截图作为 PR 附件上传，不要提交进仓库。',
    );
  });

  test('仓库跟踪文件不超过 512 KB', () {
    final actual = <String>{};
    for (final relative in tracked) {
      final full = p.join(repoRoot.path, relative);
      if (FileSystemEntity.typeSync(full, followLinks: false) !=
          FileSystemEntityType.file) {
        continue; // 跳过 website 等 submodule gitlink。 见 docs/architecture.md$2.5
      }
      if (File(full).lengthSync() > maxBytes) actual.add(relative);
    }

    expect(
      actual.difference(allowedLargeFiles).toList()..sort(),
      isEmpty,
      reason: '超过 512 KB 的文件会撑大仓库和 PR diff；压缩、拆分或作为附件，不要直接提交。',
    );
    expect(
      allowedLargeFiles.difference(actual).toList()..sort(),
      isEmpty,
      reason: '这些大文件已不存在或已缩小，从 allowedLargeFiles 里删掉。',
    );
  });
}
