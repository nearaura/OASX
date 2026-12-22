import 'package:oasx/store/store.dart';

// 只保存 KV 记录的内存结构化存储，供不关心落盘细节的 UI 测试使用。 见 docs/architecture.md
final class MemoryStructuredStore implements StructuredStore {
  final _records = <String, KvRecord>{};
  bool failWrites = false;

  Iterable<KvRecord> get records => _records.values;

  @override
  Future<KvRecord?> read(String key) async => _records[key];

  @override
  Future<void> write(
    String key,
    String valueJson, {
    required String domain,
    String? destroyKey,
    DateTime? expireAt,
  }) async {
    if (failWrites) throw StateError('write failed');
    _records[key] = KvRecord(
      key: key,
      valueJson: valueJson,
      domain: domain,
      destroyKey: destroyKey,
      expireAt: expireAt,
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<void> delete(String key) async => _records.remove(key);

  @override
  Future<List<KvRecord>> readDomain(String domain) async => _records.values
      .where((record) => record.domain == domain)
      .toList(growable: false);

  @override
  Stream<List<KvRecord>> watchDomain(String domain) =>
      Stream.value(readDomain(domain) as List<KvRecord>);

  @override
  Future<int> schemaVersion() async => 1;

  @override
  Future<void> migrate(int toVersion) async {}

  @override
  Future<({int used, int? quota})> usage() async => (used: 0, quota: null);

  @override
  Future<Map<String, Object?>> snapshot() async => {};

  @override
  Future<void> restore(Map<String, Object?> snapshot) async {}

  @override
  Future<void> deleteExpired() async {
    final now = DateTime.now();
    _records.removeWhere((_, record) {
      final expireAt = record.expireAt;
      return expireAt != null && expireAt.isBefore(now);
    });
  }
}
