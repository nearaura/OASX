// 仓库资产守卫：docs/ 不收截图等位图（截图走 PR 附件），被跟踪单文件不超过 512 KB，超限须登记。 见 docs/architecture.md$2.5
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _maxBytes = 512 * 1024;

// 历史遗留的大文件。只减不增；体积降下来或删除后同步删掉这里。 见 docs/architecture.md$2.5
const _allowedLargeFiles = <String>{
  'app/assets/fonts/Lato-Bold.ttf',
  'app/assets/images/Icon-app.png',
  'app/assets/images/hero-shiranui-chibi.png',
  'app/ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png',
  'app/macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_1024.png',
  'docs/assets/figma/dark_mode.svg',
  'docs/assets/figma/light_mode.svg',
  'docs/assets/figma/light_mode_glass.svg',
};

const _imageExtensions = <String>{
  '.png',
  '.jpg',
  '.jpeg',
  '.gif',
  '.webp',
  '.bmp',
};

void main() {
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
              _imageExtensions.contains(p.extension(path).toLowerCase()),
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
      if (File(full).lengthSync() > _maxBytes) actual.add(relative);
    }

    expect(
      actual.difference(_allowedLargeFiles).toList()..sort(),
      isEmpty,
      reason: '超过 512 KB 的文件会撑大仓库和 PR diff；压缩、拆分或作为附件，不要直接提交。',
    );
    expect(
      _allowedLargeFiles.difference(actual).toList()..sort(),
      isEmpty,
      reason: '这些大文件已不存在或已缩小，从 _allowedLargeFiles 里删掉。',
    );
  });
}
