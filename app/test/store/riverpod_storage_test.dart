import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/store/structured_store/database.dart';
import 'package:oasx/store/structured_store/drift_store.dart';
import 'package:oasx/store/structured_store/riverpod_storage.dart';
import 'package:riverpod/experimental/persist.dart';

// Riverpod 持久化信封到 `kv` 的映射 2.4。 见 docs/openspec/changes/storage-architecture/tasks.md
void main() {
  late OasxDatabase database;
  late DriftStructuredStore store;
  late JsonSqlStorage storage;

  setUp(() {
    database = OasxDatabase(NativeDatabase.memory());
    store = DriftStructuredStore(database);
    storage = JsonSqlStorage(store);
  });
  tearDown(() => database.close());

  test('write 把 destroyKey、expireAt 和 domain 一起存下来', () async {
    await storage.write(
      'ui.theme_mode',
      'dark',
      const StorageOptions(
        destroyKey: '7',
        cacheTime: StorageCacheTime(Duration(hours: 1)),
      ),
    );
    final record = await store.read('ui.theme_mode');
    expect(record!.valueJson, 'dark');
    expect(record.destroyKey, '7');
    expect(record.domain, 'riverpod');
    expect(record.expireAt, isNotNull);
  });

  test('cacheTime 永久时 expireAt 为空', () async {
    await storage.write(
      'ui.theme_mode',
      'dark',
      const StorageOptions(cacheTime: StorageCacheTime.unsafe_forever),
    );
    expect((await store.read('ui.theme_mode'))!.expireAt, isNull);
  });

  test('read 还原 PersistedData，没有记录时返回 null', () async {
    expect(await storage.read('ui.theme_mode'), isNull);
    await storage.write(
      'ui.theme_mode',
      'dark',
      const StorageOptions(destroyKey: '7'),
    );
    final restored = await storage.read('ui.theme_mode');
    expect(restored!.data, 'dark');
    expect(restored.destroyKey, '7');
    // 默认 cacheTime 两天，expireAt 在未来。 见 docs/openspec/changes/storage-architecture/design.md
    expect(restored.expireAt!.isAfter(DateTime.now()), isTrue);
  });

  test('delete 删掉对应记录', () async {
    await storage.write('ui.theme_mode', 'dark', const StorageOptions());
    await storage.delete('ui.theme_mode');
    expect(await store.read('ui.theme_mode'), isNull);
  });
}
