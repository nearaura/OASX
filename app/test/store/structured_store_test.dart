import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/store/structured_store/database.dart';
import 'package:oasx/store/structured_store/drift_store.dart';

/// 结构化存储的后端契约测试：换实现时这些行为不能变，
/// 见 `docs/openspec/changes/storage-architecture/tasks.md` 3.5 与 7.5。
void main() {
  late OasxDatabase database;
  late DriftStructuredStore store;

  setUp(() {
    database = OasxDatabase(NativeDatabase.memory());
    store = DriftStructuredStore(database);
  });
  tearDown(() => database.close());

  test('写入后读回同一条记录，删除后读不到', () async {
    expect(await store.read('ui.theme_mode'), isNull);
    await store.write('ui.theme_mode', '"dark"', domain: 'ui');
    final record = await store.read('ui.theme_mode');
    expect(record, isNotNull);
    expect(record!.valueJson, '"dark"');
    expect(record.domain, 'ui');
    await store.delete('ui.theme_mode');
    expect(await store.read('ui.theme_mode'), isNull);
  });

  test('再写入同一个键会覆盖而不是新增', () async {
    await store.write('ui.theme_mode', '"dark"', domain: 'ui');
    await store.write('ui.theme_mode', '"light"', domain: 'ui');
    expect((await store.readDomain('ui')), hasLength(1));
    expect((await store.read('ui.theme_mode'))!.valueJson, '"light"');
  });

  test('readDomain 只返回本域的键', () async {
    await store.write('ui.theme_mode', '"dark"', domain: 'ui');
    await store.write('riverpod.a', '"1"', domain: 'riverpod');
    expect((await store.readDomain('ui')).map((r) => r.key), ['ui.theme_mode']);
    expect((await store.watchDomain('riverpod').first).map((r) => r.key), [
      'riverpod.a',
    ]);
  });

  test('deleteExpired 只清过期记录', () async {
    final now = DateTime.now();
    await store.write(
      'expired',
      '"x"',
      domain: 'ui',
      expireAt: now.subtract(const Duration(days: 1)),
    );
    await store.write(
      'live',
      '"y"',
      domain: 'ui',
      expireAt: now.add(const Duration(days: 1)),
    );
    await store.write('forever', '"z"', domain: 'ui');
    await store.deleteExpired();
    expect(await store.read('expired'), isNull);
    expect(await store.read('live'), isNotNull);
    expect(await store.read('forever'), isNotNull);
  });

  test('snapshot 与 restore 往返 kv 偏好', () async {
    await store.write('ui.theme_mode', '"dark"', domain: 'ui', destroyKey: '1');
    final snapshot = await store.snapshot();

    await store.delete('ui.theme_mode');
    await store.restore(snapshot);

    expect((await store.read('ui.theme_mode'))!.valueJson, '"dark"');
    expect((await store.read('ui.theme_mode'))!.destroyKey, '1');
  });

  test('restore 拒绝不认识的 schema 版本', () async {
    expect(
      () => store.restore({'version': oasxSchemaVersion + 1, 'kv': <Object>[]}),
      throwsFormatException,
    );
  });

  test('usage 报出非零占用，schemaVersion 返回当前版本', () async {
    await store.write('ui.theme_mode', '"dark"', domain: 'ui');
    expect((await store.usage()).used, greaterThan(0));
    expect(await store.schemaVersion(), oasxSchemaVersion);
  });

  test('migrate 只认当前 schema 版本', () async {
    await store.migrate(oasxSchemaVersion);
    expect(() => store.migrate(oasxSchemaVersion + 1), throwsArgumentError);
  });
}
