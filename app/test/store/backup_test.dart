import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/store/backup.dart';
import 'package:oasx/store/blob_store/blob_store_io.dart';
import 'package:oasx/store/structured_store/database.dart';
import 'package:oasx/store/structured_store/drift_store.dart';

// 备份与恢复：包结构、版本、对账。 见 docs/openspec/changes/storage-architecture/tasks.md$5
void main() {
  late Directory root;
  late OasxDatabase database;
  late DriftStructuredStore store;
  late IoBlobStore blobs;
  late BackupService backup;

  setUp(() {
    root = Directory.systemTemp.createTempSync('oasx-backup');
    database = OasxDatabase(NativeDatabase.memory());
    store = DriftStructuredStore(database);
    blobs = IoBlobStore(root: () async => root);
    backup = BackupService(structured: store, blobs: blobs);
  });
  tearDown(() async {
    await database.close();
    root.deleteSync(recursive: true);
  });

  test('导出包含 manifest、结构化快照和 Blob 字节', () async {
    await store.write('ui.theme_mode', 'dark', domain: 'ui', destroyKey: '1');
    await blobs.writeAtomic('themes/a.txt', Uint8List.fromList([1, 2]));
    final archive = ZipDecoder().decodeBytes(await backup.export());
    expect(archive.files.map((file) => file.name), [
      'manifest.json',
      'structured.json',
      'blobs/themes/a.txt',
    ]);
  });

  test('恢复写回偏好与 Blob，报告无问题', () async {
    await store.write('ui.theme_mode', 'dark', domain: 'ui');
    await blobs.writeAtomic('themes/a.txt', Uint8List.fromList([1, 2]));
    final bytes = await backup.export();

    await store.delete('ui.theme_mode');
    await blobs.delete('themes/a.txt');
    final report = await backup.restore(bytes);

    expect((await store.read('ui.theme_mode'))!.valueJson, 'dark');
    expect(await blobs.read('themes/a.txt'), [1, 2]);
    expect(report.kvRecords, 1);
    expect(report.blobs, 1);
    expect(report.problems, isEmpty);
  });

  test('介质里多出来的 Blob 记成问题，不删除', () async {
    final bytes = await backup.export();
    await blobs.writeAtomic('themes/extra.txt', Uint8List.fromList([3]));
    final report = await backup.restore(bytes);
    expect(
      report.problems,
      contains(
        'blob exists in media but not in backup package: themes/extra.txt',
      ),
    );
    expect(await blobs.read('themes/extra.txt'), [3]);
  });

  test('缺 manifest.json 或格式不认识时明确失败', () async {
    final empty = Archive()
      ..addFile(ArchiveFile.string('structured.json', '{}'));
    expect(
      () => backup.restore(Uint8List.fromList(ZipEncoder().encode(empty))),
      throwsFormatException,
    );
    final wrongFormat = Archive()
      ..addFile(
        ArchiveFile.string('manifest.json', '{"format":99,"schemaVersion":1}'),
      )
      ..addFile(ArchiveFile.string('structured.json', '{}'));
    expect(
      () =>
          backup.restore(Uint8List.fromList(ZipEncoder().encode(wrongFormat))),
      throwsFormatException,
    );
  });

  test('备份来自更新的 schema 版本时拒绝导入', () async {
    final bytes = await backup.export();
    final archive = ZipDecoder().decodeBytes(bytes);
    archive.addFile(
      ArchiveFile.string('manifest.json', '{"format":1,"schemaVersion":99}'),
    );
    expect(
      () => backup.restore(Uint8List.fromList(ZipEncoder().encode(archive))),
      throwsFormatException,
    );
  });
}
