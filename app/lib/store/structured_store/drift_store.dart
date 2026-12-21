import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:oasx/store/structured_store/database.dart';
import 'package:oasx/store/structured_store/structured_store.dart';

// [StructuredStore] 的 Drift 实现。将通用结构化操作映射为数据库操作。 见 docs/openspec/changes/storage-architecture/design.md
final class DriftStructuredStore implements StructuredStore {
  DriftStructuredStore(this.database);

  final OasxDatabase database;

  @override
  Future<KvRecord?> read(String key) async {
    await _open();
    final row = await (database.select(
      database.kv,
    )..where((table) => table.key.equals(key))).getSingleOrNull();
    return row == null ? null : _record(row);
  }

  @override
  Future<void> write(
    String key,
    String valueJson, {
    required String domain,
    String? destroyKey,
    DateTime? expireAt,
  }) async {
    await _open();
    await database
        .into(database.kv)
        .insertOnConflictUpdate(
          KvCompanion.insert(
            key: key,
            valueJson: valueJson,
            domain: domain,
            destroyKey: Value(destroyKey),
            expireAt: Value(expireAt),
            updatedAt: DateTime.now(),
          ),
        );
  }

  @override
  Future<void> delete(String key) async {
    await _open();
    await (database.delete(
      database.kv,
    )..where((table) => table.key.equals(key))).go();
  }

  @override
  Future<List<KvRecord>> readDomain(String domain) async {
    await _open();
    final rows = await (database.select(
      database.kv,
    )..where((table) => table.domain.equals(domain))).get();
    return rows.map(_record).toList(growable: false);
  }

  @override
  Stream<List<KvRecord>> watchDomain(String domain) {
    return (database.select(database.kv)
          ..where((table) => table.domain.equals(domain)))
        .watch()
        .map((rows) => rows.map(_record).toList(growable: false));
  }

  @override
  Future<int> schemaVersion() async {
    await _open();
    return database.schemaVersion;
  }

  @override
  Future<void> migrate(int toVersion) async {
    if (toVersion != oasxSchemaVersion) {
      throw ArgumentError.value(
        toVersion,
        'toVersion',
        'unknown schema version',
      );
    }
    await _open();
  }

  @override
  Future<({int used, int? quota})> usage() async {
    await _open();
    final pageCount = await _pragma('page_count');
    final pageSize = await _pragma('page_size');
    // 原生 SQLite 的占用可精确读取；Web 的整体配额由 BlobStore 报。 见 docs/openspec/changes/storage-architecture/design.md
    return (used: pageCount * pageSize, quota: null);
  }

  @override
  Future<Map<String, Object?>> snapshot() async {
    await _open();
    final kv = await database.select(database.kv).get();
    return {
      'version': oasxSchemaVersion,
      'kv': kv.map(_kvJson).toList(growable: false),
    };
  }

  @override
  Future<void> restore(Map<String, Object?> snapshot) async {
    await _open();
    final version = snapshot['version'];
    if (version != oasxSchemaVersion) {
      throw FormatException(
        'snapshot version $version does not match current schema $oasxSchemaVersion',
      );
    }
    final kv = _rows(snapshot['kv']);
    await database.transaction(() async {
      await database.delete(database.kv).go();
      for (final item in kv) {
        await database
            .into(database.kv)
            .insert(
              KvCompanion.insert(
                key: _string(item, 'key'),
                valueJson: _string(item, 'valueJson'),
                domain: _string(item, 'domain'),
                destroyKey: Value(_nullableString(item, 'destroyKey')),
                expireAt: Value(_nullableDate(item, 'expireAt')),
                updatedAt: _date(item, 'updatedAt'),
              ),
            );
      }
    });
  }

  @override
  Future<void> deleteExpired() async {
    await _open();
    await (database.delete(database.kv)
          ..where((table) => table.expireAt.isSmallerThanValue(DateTime.now())))
        .go();
  }

  // 打开数据库并确认落到了持久化实现：drift 在首次查询时连接文件并执行 schema 升级，Web 上 `inMemory` 表示数据存不下来 design.md「Web verification」。 见 docs/openspec/changes/storage-architecture/design.md
  Future<void> _open() async {
    await database.customSelect('SELECT 1').get();
    if (OasxDatabase.chosenWebImplementation ==
        WasmStorageImplementation.inMemory) {
      throw const StorageUnavailable(
        'no persistent backend is available in this browser; local data cannot be saved.',
      );
    }
  }

  Future<int> _pragma(String name) async {
    final row = await database.customSelect('PRAGMA $name').getSingle();
    return row.read<int>(name);
  }

  List<Map<String, Object?>> _rows(Object? value) {
    if (value == null) return const [];
    if (value is! List) {
      throw const FormatException('snapshot data is not a list');
    }
    return value.map(_map).toList(growable: false);
  }

  Map<String, Object?> _map(Object? value) {
    if (value is! Map) {
      throw const FormatException('snapshot record is not an object');
    }
    return value.map((key, value) => MapEntry(key as String, value));
  }

  String _string(Map<String, Object?> item, String key) {
    final value = item[key];
    if (value is! String) {
      throw FormatException('snapshot field $key is not a string');
    }
    return value;
  }

  String? _nullableString(Map<String, Object?> item, String key) {
    final value = item[key];
    if (value == null || value is String) return value as String?;
    throw FormatException('snapshot field $key is not a string');
  }

  DateTime _date(Map<String, Object?> item, String key) {
    final value = item[key];
    final parsed = value is String ? DateTime.tryParse(value) : null;
    if (parsed == null) {
      throw FormatException('snapshot field $key is not a time');
    }
    return parsed;
  }

  DateTime? _nullableDate(Map<String, Object?> item, String key) {
    final value = item[key];
    if (value == null) return null;
    return _date(item, key);
  }

  KvRecord _record(KvData row) {
    return KvRecord(
      key: row.key,
      valueJson: row.valueJson,
      domain: row.domain,
      destroyKey: row.destroyKey,
      expireAt: row.expireAt,
      updatedAt: row.updatedAt,
    );
  }

  Map<String, Object?> _kvJson(KvData row) => {
    'key': row.key,
    'valueJson': row.valueJson,
    'domain': row.domain,
    'destroyKey': row.destroyKey,
    'expireAt': row.expireAt?.toIso8601String(),
    'updatedAt': row.updatedAt.toIso8601String(),
  };
}
