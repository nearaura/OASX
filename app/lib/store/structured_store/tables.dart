import 'package:drift/drift.dart';

/// KV 表，见 `docs/openspec/changes/storage-architecture/design.md`
/// 「StructuredStore Boundary」。
///
/// 只承载偏好与 Riverpod persist 信封；需要查询的业务数据用独立业务表。
class Kv extends Table {
  TextColumn get key => text()();

  TextColumn get valueJson => text()();

  TextColumn get domain => text()();

  TextColumn get destroyKey => text().nullable()();

  DateTimeColumn get expireAt => dateTime().nullable()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
