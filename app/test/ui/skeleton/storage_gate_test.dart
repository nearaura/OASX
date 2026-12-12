import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/ui/skeleton/storage_gate.dart';

import '../../store/support/storage_test_support.dart';

/// 启动门闩的加载、错误和重试形态，见
/// `docs/openspec/changes/storage-architecture/tasks.md` 2.6。
void main() {
  Widget gate(Override override) => ProviderScope(
    overrides: [override],
    child: const MaterialApp(home: StorageGate(child: Text('已就绪'))),
  );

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

  testWidgets('加载中显示进度，打开完成后放行子组件', (tester) async {
    final database = openTestStructuredStore();
    addTearDown(database.close);
    final completer = Completer<StructuredStore>();
    await tester.pumpWidget(
      gate(storageReadyProvider.overrideWith((ref) => completer.future)),
    );
    expect(find.text('已就绪'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    completer.complete(database.store);
    await tester.pumpAndSettle();
    expect(find.text('已就绪'), findsOneWidget);
  });

  testWidgets('打开失败时给出错误和重试，不放行子组件', (tester) async {
    await tester.pumpWidget(
      gate(
        storageReadyProvider.overrideWith(
          (ref) => Future.error(const StorageUnavailable('磁盘只读')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('已就绪'), findsNothing);
    expect(find.text('本地存储打不开'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
  });
}
