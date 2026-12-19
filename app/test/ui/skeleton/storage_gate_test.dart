import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/store/store.dart';

import '../../store/support/storage_test_support.dart';

/// 启动门闩的加载、错误和重试形态，见
/// `docs/openspec/changes/storage-architecture/tasks.md` 2.6。
void main() {
  test('门面等待启动迁移后才让 Riverpod 读取持久化数据', () async {
    final database = openTestStructuredStore();
    addTearDown(database.close);
    final started = Completer<void>();
    final continueMigration = Completer<void>();
    final container = ProviderContainer.test(
      overrides: [
        structuredStoreProvider.overrideWithValue(database.store),
        storageMigrationProvider.overrideWithValue((store) async {
          started.complete();
          await continueMigration.future;
          await store.write('sample', 'migrated', domain: 'example');
        }),
      ],
    );

    final persisted = container.read(jsonSqlStorageProvider);
    var ready = false;
    final read = persisted.then((storage) {
      ready = true;
      return storage.read('sample');
    });
    await started.future;
    expect(ready, isFalse);
    continueMigration.complete();
    expect((await read)?.data, 'migrated');
  });
}
