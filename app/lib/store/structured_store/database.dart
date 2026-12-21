import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:oasx/store/common/storage_paths.dart';
import 'package:oasx/store/structured_store/tables.dart';

part 'database.g.dart';

// 库文件名固定为 `<support>/db/oasx.sqlite`。 见 docs/openspec/changes/storage-architecture/design.md
const oasxDatabaseName = 'oasx';

// schema 版本。新增表或列时递增，并在 [OasxDatabase.migration] 补升级步骤。 见 docs/openspec/changes/storage-architecture/design.md
const oasxSchemaVersion = 1;

@DriftDatabase(tables: [Kv])
class OasxDatabase extends _$OasxDatabase {
  OasxDatabase([QueryExecutor? executor])
    : super(executor ?? _openConnection());

  @override
  int get schemaVersion => oasxSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      // 版本升级只能靠这里补 DDL，不能用 destroyKey 丢弃用户数据 design.md「Backup and restore」。 见 docs/openspec/changes/storage-architecture/design.md
      if (from < oasxSchemaVersion) {
        throw StateError('missing database migration step $from -> $to.');
      }
    },
  );

  // Web 端实际选中的实现，原生端恒为 null。`inMemory` 表示浏览器没有 给出持久化后端 design.md「Web verification」。 见 docs/openspec/changes/storage-architecture/design.md
  static WasmStorageImplementation? chosenWebImplementation;

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: oasxDatabaseName,
      native: const DriftNativeOptions(databaseDirectory: StoragePaths.dbDir),
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
        onResult: (result) =>
            chosenWebImplementation = result.chosenImplementation,
      ),
    );
  }

  Future<void> closeDatabase() => close();
}
