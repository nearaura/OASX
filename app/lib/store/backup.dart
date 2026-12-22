import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:oasx/store/blob_store/blob_store.dart';
import 'package:oasx/store/structured_store/structured_store.dart';

// 备份包格式版本。 见 docs/openspec/changes/storage-architecture/design.md
const backupFormat = 1;

// 恢复结果：写入了多少，哪些没对上。 见 docs/openspec/changes/storage-architecture/design.md
final class BackupRestoreReport {
  const BackupRestoreReport({
    required this.kvRecords,
    required this.blobs,
    required this.problems,
  });

  final int kvRecords;
  final int blobs;
  final List<String> problems;
}

// 顶层备份服务：唯一允许同时编排结构化域和 Blob 域的地方。包内容固定为 `manifest.json`、`structured.json` 与 `blobs/<逻辑路径>`；凭据秘密值不在这里，也就不可能进包。 见 docs/openspec/changes/storage-architecture/design.md
final class BackupService {
  BackupService({required this.structured, required this.blobs});

  final StructuredStore structured;
  final BlobStore blobs;

  Future<Uint8List> export() async {
    final snapshot = await structured.snapshot();
    final archive = Archive();
    archive.addFile(
      ArchiveFile.string(
        'manifest.json',
        jsonEncode({
          'format': backupFormat,
          'schemaVersion': await structured.schemaVersion(),
          'createdAt': DateTime.now().toUtc().toIso8601String(),
        }),
      ),
    );
    archive.addFile(
      ArchiveFile.string('structured.json', jsonEncode(snapshot)),
    );
    for (final entry in await blobs.list('')) {
      archive.addFile(
        ArchiveFile.bytes('blobs/${entry.path}', await blobs.read(entry.path)),
      );
    }
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  Future<BackupRestoreReport> restore(Uint8List data) async {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(data);
    } on Object {
      throw const FormatException('backup package is not a valid ZIP');
    }
    final manifest = _jsonEntry(archive, 'manifest.json');
    if (manifest['format'] != backupFormat) {
      throw FormatException('unsupported backup format ${manifest['format']}');
    }
    final problems = <String>[];
    final schemaVersion = manifest['schemaVersion'];
    final current = await structured.schemaVersion();
    if (schemaVersion is! int) {
      throw const FormatException('manifest.json is missing schemaVersion');
    }
    if (schemaVersion > current) {
      throw FormatException(
        'backup comes from newer schema version $schemaVersion',
      );
    }
    if (schemaVersion < current) {
      // 目前只有 v1；升级 schema 时在这里按版本补字段迁移。 见 docs/openspec/changes/storage-architecture/design.md
      problems.add(
        'backup schema $schemaVersion is older than current $current; no field migration applied',
      );
    }

    final snapshot = _jsonEntry(archive, 'structured.json');
    await structured.restore(snapshot);
    final kvRecords = (snapshot['kv'] as List?)?.length ?? 0;

    var restoredBlobs = 0;
    final restored = <String>{};
    for (final file in archive.files) {
      if (!file.isFile || !file.name.startsWith('blobs/')) continue;
      final path = file.name.substring('blobs/'.length);
      if (path.isEmpty) continue;
      if (!restored.add(path)) {
        problems.add('duplicate blob in backup package: $path');
      }
      await blobs.writeAtomic(path, file.readBytes() ?? Uint8List(0));
      restoredBlobs++;
    }

    // 写完之后按目录对账：索引里有的必须读得到，大小要和包里一致。 见 docs/openspec/changes/storage-architecture/design.md
    final onDisk = {
      for (final entry in await blobs.list('')) entry.path: entry.size,
    };
    for (final path in restored) {
      final size = onDisk[path];
      if (size == null) {
        problems.add('blob not found after restore: $path');
        continue;
      }
      final archived = _find(archive, 'blobs/$path');
      if (archived != null && size != archived.size) {
        problems.add('blob size mismatch: $path');
      }
    }
    for (final path in onDisk.keys) {
      if (!restored.contains(path)) {
        problems.add('blob exists in media but not in backup package: $path');
      }
    }

    return BackupRestoreReport(
      kvRecords: kvRecords,
      blobs: restoredBlobs,
      problems: problems,
    );
  }

  Map<String, Object?> _jsonEntry(Archive archive, String name) {
    final file = _find(archive, name);
    if (file == null) throw FormatException('backup package is missing $name');
    final decoded = jsonDecode(utf8.decode(file.readBytes() ?? const []));
    if (decoded is! Map) throw FormatException('$name is not an object');
    return decoded.map((key, value) => MapEntry('$key', value));
  }

  ArchiveFile? _find(Archive archive, String name) {
    for (final file in archive.files) {
      if (file.name == name) return file;
    }
    return null;
  }
}
