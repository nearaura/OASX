import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/themes/theme_library_web.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../store/support/storage_test_support.dart';

/// `theme_library_web.dart` 只依赖 `BlobStore` 接口，所以能在 VM 上用临时目录
/// 跑同一份代码，见
/// `docs/openspec/changes/storage-architecture/design.md`「Blob migration」。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  late Directory root;
  late ThemeLibrary library;

  setUp(() {
    root = Directory.systemTemp.createTempSync('oasx-theme-web');
    library = ThemeLibrary(createTestBlobStore(root));
  });
  tearDown(() => root.deleteSync(recursive: true));

  Uint8List zip(
    Map<String, Object?> manifest, {
    Map<String, Uint8List> assets = const {},
  }) {
    final archive = Archive()
      ..add(ArchiveFile.bytes('theme.json', utf8.encode(jsonEncode(manifest))));
    for (final entry in assets.entries) {
      archive.add(ArchiveFile.bytes(entry.key, entry.value));
    }
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  const manifest = {'schema': 1, 'id': 'probe-pack', 'name': 'Probe'};

  test('安装、列出、读取、导出、删除都走 BlobStore', () async {
    final installed = await library.installBytes(zip(manifest));
    expect(installed.replaced, isFalse);
    expect(
      File('${root.path}/themes/${installed.id}/theme.json').existsSync(),
      isTrue,
    );

    final packs = await library.list();
    expect(packs.single.publicId, 'probe-pack');
    expect(packs.single.folderPath, 'themes/${installed.id}');

    final loaded = await library.load(installed.id);
    expect(loaded.name, 'Probe');
    expect(await library.exportBytes(installed.id), isA<Uint8List>());

    await library.remove(installed.id);
    expect(await library.list(), isEmpty);
    expect(File('${root.path}/themes/${installed.id}').existsSync(), isFalse);
  });

  test('重复安装默认拒绝，replaceExisting 时整目录替换', () async {
    final installed = await library.installBytes(zip(manifest));
    expect(
      () => library.installBytes(zip(manifest)),
      throwsA(isA<FormatException>()),
    );

    final replaced = await library.installBytes(
      zip({...manifest, 'name': 'Probe 2'}),
      replaceExisting: true,
    );
    expect(replaced.replaced, isTrue);
    expect((await library.load(installed.id)).name, 'Probe 2');
    expect(await library.list(), hasLength(1));
  });

  test('旧 SharedPreferences 里的 base64 主题搬进 BlobStore', () async {
    SharedPreferences.setMockInitialValues({
      'oasx.theme.web.user-legacy': jsonEncode({
        'json': {'schema': 1, 'id': 'legacy', 'name': 'Legacy'},
        'assets': <String, String>{},
        'revision': 1,
      }),
    });

    final packs = await library.list();

    expect(packs.single.publicId, 'legacy');
    expect(
      File('${root.path}/themes/user-legacy/theme.json').existsSync(),
      isTrue,
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty);
  });
}
