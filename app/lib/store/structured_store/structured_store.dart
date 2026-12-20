// `kv` 表的一行。 见 docs/openspec/changes/storage-architecture/design.md
final class KvRecord {
  const KvRecord({
    required this.key,
    required this.valueJson,
    required this.domain,
    this.destroyKey,
    this.expireAt,
    required this.updatedAt,
  });

  final String key;
  final String valueJson;
  final String domain;
  final String? destroyKey;
  final DateTime? expireAt;
  final DateTime updatedAt;
}

// 持久化不可用：数据库打不开、迁移失败，或 Web 落到了 `inMemory`。 见 docs/openspec/changes/storage-architecture/specs/storage-architecture/spec.md
final class StorageUnavailable implements Exception {
  const StorageUnavailable(this.message);

  final String message;

  @override
  String toString() => message;
}

// 结构化存储的唯一契约。只出现 Dart 核心类型和 [KvRecord]，不允许泄露 Drift 的 Row / Table / DAO / Query / MigrationStrategy。 见 docs/openspec/changes/storage-architecture/design.md
abstract interface class StructuredStore {
  Future<KvRecord?> read(String key);

  Future<void> write(
    String key,
    String valueJson, {
    required String domain,
    String? destroyKey,
    DateTime? expireAt,
  });

  Future<void> delete(String key);

  Future<List<KvRecord>> readDomain(String domain);

  Stream<List<KvRecord>> watchDomain(String domain);

  // 打开数据库（触发 schema 升级）并返回当前 schema 版本。启动门闩靠它拿到「可用 / 不可用」的终态。 见 docs/openspec/changes/storage-architecture/design.md
  Future<int> schemaVersion();

  // 语义化迁移入口；DDL 升级由实现内部的 schema 迁移完成。 见 docs/openspec/changes/storage-architecture/design.md
  Future<void> migrate(int toVersion);

  Future<({int used, int? quota})> usage();

  Future<Map<String, Object?>> snapshot();

  Future<void> restore(Map<String, Object?> snapshot);

  Future<void> deleteExpired();
}
