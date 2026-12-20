import 'package:oasx/store/structured_store/structured_store.dart';
import 'package:riverpod/experimental/persist.dart';

// 把 Riverpod 的持久化信封映射到 `kv` 表。 见 docs/openspec/changes/storage-architecture/design.md
final class JsonSqlStorage extends Storage<String, String> {
  JsonSqlStorage(this.store);

  final StructuredStore store;

  // 过期清理在启动门闩里统一执行；这里由 `Storage` 构造函数同步调用，不能把数据库失败变成未处理的异步错误。 见 docs/openspec/changes/storage-architecture/design.md
  @override
  void deleteOutOfDate() {}

  @override
  Future<PersistedData<String>?> read(String key) async {
    final record = await store.read(key);
    if (record == null) return null;
    return PersistedData(
      record.valueJson,
      destroyKey: record.destroyKey,
      expireAt: record.expireAt,
    );
  }

  @override
  Future<void> write(String key, String value, StorageOptions options) {
    return store.write(
      key,
      value,
      domain: 'riverpod',
      destroyKey: options.destroyKey,
      expireAt: switch (options.cacheTime.duration) {
        final duration? => DateTime.now().add(duration),
        null => null,
      },
    );
  }

  @override
  Future<void> delete(String key) => store.delete(key);
}
