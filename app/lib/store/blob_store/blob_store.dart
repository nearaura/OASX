import 'dart:typed_data';

// Blob 目录里的一条记录，路径是相对存储根的逻辑路径（`/` 分隔）。 见 docs/openspec/changes/storage-architecture/design.md
final class BlobEntry {
  const BlobEntry({required this.path, required this.size});

  final String path;
  final int size;
}

// 索引里有、介质里没有。 见 docs/openspec/changes/storage-architecture/design.md
final class BlobMissing implements Exception {
  const BlobMissing(this.path);

  final String path;

  @override
  String toString() => 'Blob not found: $path';
}

// 大容量素材的唯一契约。数据库只存索引与清单，字节走这里。方法只收两端的交集能力：没有 isolate 解压、精确占用这类单端能力。 见 docs/openspec/changes/storage-architecture/design.md
abstract interface class BlobStore {
  // 递列出 [dir] 下的全部文件；[dir] 为空串时列根目录。 见 docs/openspec/changes/storage-architecture/design.md
  Future<List<BlobEntry>> list(String dir);

  // 读整个文件；不存在时抛 [BlobMissing]。 见 docs/openspec/changes/storage-architecture/design.md
  Future<Uint8List> read(String path);

  // 原子写入：先写临时文件，提交后替换目标，中途失败不留半个文件。 见 docs/openspec/changes/storage-architecture/design.md
  Future<void> writeAtomic(String path, Uint8List bytes);

  // 目录级原子提交：[files] 的 key 是相对 [dir] 的路径。成功时整个目录内容 替换为 [files]；失败时保持调用前的内容不变（旧版本完整保留或目录仍不存在）。 见 docs/openspec/changes/storage-architecture/design.md
  Future<void> writeFolder(String dir, Map<String, Uint8List> files);

  // 删文件或整个目录；不存在时什么都不做。 见 docs/openspec/changes/storage-architecture/design.md
  Future<void> delete(String path);

  // 已用字节与配额（Web 是浏览器给的估算值）。 见 docs/openspec/changes/storage-architecture/design.md
  Future<({int used, int? quota})> usage();
}
