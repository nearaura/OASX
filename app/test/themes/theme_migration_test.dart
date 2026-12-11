import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/themes/theme_migration_io.dart';

/// 旧 `<support>/themes/` 搬进 BlobStore 根下的 `themes/`，见
/// `docs/openspec/changes/storage-architecture/design.md`「Blob migration」。
void main() {
  late Directory root;

  setUp(() {
    root = Directory.systemTemp.createTempSync('oasx-theme-migration');
  });
  tearDown(() => root.deleteSync(recursive: true));

  test('把 user-* 主题搬进新根，中间态目录留在原处', () async {
    final from = Directory('${root.path}/themes')..createSync();
    final to = Directory('${root.path}/blobs/themes')
      ..createSync(recursive: true);
    Directory('${from.path}/user-a').createSync();
    File('${from.path}/user-a/theme.json').writeAsStringSync('{}');
    Directory('${from.path}/.staging-1').createSync();
    Directory('${from.path}/.trash-2').createSync();

    final moved = await migrateThemeFoldersBetween(from, to);

    expect(moved, ['user-a']);
    expect(File('${to.path}/user-a/theme.json').existsSync(), isTrue);
    expect(Directory('${from.path}/user-a').existsSync(), isFalse);
    expect(Directory('${from.path}/.staging-1').existsSync(), isTrue);
    expect(Directory('${from.path}/.trash-2').existsSync(), isTrue);
  });

  test('目标已有同名主题时保留旧目录，不覆盖', () async {
    final from = Directory('${root.path}/themes')..createSync();
    final to = Directory('${root.path}/blobs/themes')
      ..createSync(recursive: true);
    Directory('${from.path}/user-a').createSync();
    File('${from.path}/user-a/theme.json').writeAsStringSync('old');
    Directory('${to.path}/user-a').createSync();
    File('${to.path}/user-a/theme.json').writeAsStringSync('new');

    final moved = await migrateThemeFoldersBetween(from, to);

    expect(moved, isEmpty);
    expect(File('${to.path}/user-a/theme.json').readAsStringSync(), 'new');
    expect(File('${from.path}/user-a/theme.json').readAsStringSync(), 'old');
  });

  test('旧目录不存在时返回空', () async {
    expect(
      await migrateThemeFoldersBetween(
        Directory('${root.path}/missing'),
        Directory('${root.path}/blobs/themes'),
      ),
      isEmpty,
    );
  });
}
