import 'dart:typed_data';

import 'package:oasx/store/store.dart';

// l10n 测试用的内存 BlobStore：只实现契约，不碰平台文件系统。 见 docs/openspec/changes/dynamic-l10n/design.md
final class MemoryBlobStore implements BlobStore {
  final Map<String, Uint8List> files = <String, Uint8List>{};

  @override
  Future<List<BlobEntry>> list(String dir) async {
    final prefix = dir.isEmpty ? '' : '$dir/';
    return files.entries
        .where((entry) => entry.key.startsWith(prefix))
        .map(
          (entry) => BlobEntry(
            path: entry.key.substring(prefix.length),
            size: entry.value.length,
          ),
        )
        .toList();
  }

  @override
  Future<Uint8List> read(String path) async {
    final bytes = files[path];
    if (bytes == null) throw BlobMissing(path);
    return bytes;
  }

  @override
  Future<void> writeAtomic(String path, Uint8List bytes) async {
    files[path] = Uint8List.fromList(bytes);
  }

  @override
  Future<void> writeFolder(String dir, Map<String, Uint8List> files) async {
    final prefix = '$dir/';
    this.files.removeWhere((key, _) => key.startsWith(prefix));
    for (final entry in files.entries) {
      this.files['$dir/${entry.key}'] = Uint8List.fromList(entry.value);
    }
  }

  @override
  Future<void> delete(String path) async {
    files.remove(path);
  }

  @override
  Future<({int used, int? quota})> usage() async => (
    used: files.values.fold(0, (sum, bytes) => sum + bytes.length),
    quota: null,
  );
}
