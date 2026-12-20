# Design

## Context

OASX 的本地存储不是一个单一的 KV 需求。应用同时需要结构化查询、文件语义、秘密值隔离、内存缓存、迁移、备份和跨平台实现。Web 还要求 IndexedDB、OPFS、SQLite WASM、worker、MIME 和 origin 约束能够被明确观察和验证。

当前识别的数据按生命周期分成四类。A 类是需要恢复的界面和应用偏好。B 类是需要结构化管理的业务记录。C 类是大容量素材。D 类是可以重新获取或重新计算的数据缓存。这四类是存储语义分类，不限制未来业务域数量。

## Goals

- 面向整个 OASX 应用提供可扩展存储能力。
- 让底层数据库可以替换，且不把 SQL 实现类型泄露到业务层。
- 保留 SQL 表、索引、约束、事务、排序、筛选、关联和响应式查询能力。
- 统一原生路径和 Web 存储实现的边界。
- 支持版本迁移、备份、恢复、清理、占用统计和错误恢复。
- 让缓存可丢弃，且不会改变持久数据的语义。

## Non-Goals

- 不写自有 ORM。
- 不把所有业务数据编码为一个 KV JSON 表。
- 不要求所有 Blob 都进入数据库。
- 不把秘密值写入普通结构化存储或备份包。
- 不提前为未来业务域创建没有实际查询需求的表。
- 不为缓存增加持久化语义。

## Storage Layout

原生端唯一存储根由 `StoragePaths` 提供：

```text
<support>/
├── db/
│   └── oasx.sqlite
└── blobs/
```

`StoragePaths` 在存储内部创建应用支持目录、`db/` 和 `blobs/`。Drift 使用 `databaseDirectory` 生成 `oasx.sqlite`。业务模块定义 Blob 根目录下的逻辑路径。过渡期的原生主题库通过门面的 `nativeBlobRootPath()` 取得根路径，历史主题目录由迁移代码定位。

使用应用支持目录的理由是数据库属于应用内部状态，不属于用户 Documents。Documents 可能处于 iCloud Drive 或 OneDrive 等已知同步目录中，数据库写入时被同步程序复制会增加损坏风险。统一根目录也让清库、备份和占用统计能够枚举所有本地状态。

Web 没有原生路径。Drift Web 使用 WASM、worker 或 IndexedDB 实现。BlobStore 在浏览器提供 `FileSystemHandle.move()` 时用 OPFS（staging 目录 + move 提交），否则用 IndexedDB（单事务提交整目录）。当前 Chrome 和 Safari 都不提供 `move()`，所以 Web 实际走 IndexedDB。`Directory` 和 `StoragePaths` 留在存储实现内部，Web 通过同一门面取得存储能力。

## Store facade

`package:oasx/store/store.dart` 是应用、启动入口、业务测试和工具使用存储的入口。门面显式导出通用契约和类型，并提供平台对应的默认 provider。应用启动注册业务迁移，存储层在打开数据库后调用。自动校验和审阅规则见 `docs/architecture.md`「`store/` 门面」。

## Data Placement

| 语义类别 | 典型数据 | 物理介质 | 关键语义 |
|---|---|---|---|
| A 偏好 | 主题、语言、布局、应用选项 | SQL `kv` 表 | 异步读写、可迁移、可备份 |
| B 结构化记录 | 任意需要业务查询的应用数据 | SQL 独立业务表或 `kv` | 表、索引、约束、事务和 Stream |
| C Blob | 主题、宠物、壁纸、导入包和其他大文件 | 原生文件、Web OPFS/IndexedDB | 临时写入、校验、原子提交 |
| D 缓存 | OAS 结果、列表快照、缩略图和计算结果 | 内存 provider 或 `MemoryCache` | 有界、TTL、可丢弃、可重建 |
| 秘密值 | 令牌、API key、密码材料 | 系统安全存储 | 不进入普通数据库快照 |

这些类别按数据命运划分。未来业务域可以根据实际特征选择其中一种或组合使用。

## StructuredStore Boundary

`StructuredStore` 是数据库实现抽象，不是全应用的通用 KV API。它只暴露数据库后端共性的生命周期、`kv` 操作、迁移、快照和占用能力。

```dart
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
  Future<int> schemaVersion();
  Future<void> migrate(int toVersion);
  Future<({int used, int? quota})> usage();
  Future<Map<String, Object?>> snapshot();
  Future<void> restore(Map<String, Object?> snapshot);
  Future<void> deleteExpired();
}
```

`KvRecord` 是结构化域自己的普通 Dart 值类型。接口不能出现 Drift Row、Table、DAO、Query 或 `MigrationStrategy`。`readDomain` 和 `watchDomain` 只查询 `kv.domain`，不能承担业务表查询。

### Business repositories

需要按业务字段查询时，由业务域定义 Repository 和领域类型。专用表和数据适配器根据实际查询需求随业务功能设计。存储层提供通用持久化能力。目前只有通用 `Kv` 表，业务专用的表和适配器在出现实际查询需求时设计。

当前 Drift 实现包含 `DriftStructuredStore`、`OasxDatabase`、`Kv` 表和生成代码。只有结构化存储实现域可以 import Drift。未来替换数据库时新增另一个 `StructuredStore` 实现并修改装配，业务消费者不变。

## Riverpod persistence

`JsonSqlStorage implements Storage<String, String>` 将 Riverpod `PersistedData` 的 `data`、`destroyKey` 和 `expireAt` 映射到 `kv` 表。`persist()` 只适用于 provider 状态恢复，不是所有结构化数据的统一入口。需要按字段查询的业务记录走业务域的 Repository，不塞进 `kv`。

结构化读写全部异步。存储就绪由一个恢复门闩负责：打开数据库并完成初始读取，只有成功和失败两个终态；失败时必须显示错误并提供重试或清理入口，不能永久等待。**启动后第一个路由的判定归 [`root-gate`](../root-gate/design.md)，不在这里定义**；存储失败不改变落点，只改变目标页面里的内容。

## BlobStore

```dart
abstract interface class BlobStore {
  Future<List<BlobEntry>> list(String dir);
  Future<Uint8List> read(String path);
  Future<void> writeAtomic(String path, Uint8List bytes);
  Future<void> writeFolder(String dir, Map<String, Uint8List> files);
  Future<void> delete(String path);
  Future<({int used, int? quota})> usage();
}
```

`writeAtomic` 的原子单位是单个文件：先写临时文件再提交，中途失败不留半个文件。`writeFolder` 的原子单位是整个目录，`files` 的 key 是相对 `dir` 的路径：成功时目录内容整体替换为 `files`，失败时保持调用前的内容不变（旧版本完整保留，或目录仍不存在）。主题包、宠物包这类「一个包 = 一个目录」的数据只用 `writeFolder` 安装，不允许先 `delete` 再逐个 `writeAtomic`，那会在崩溃或断电时留下半套包。

实现约定：

- 原生：在存储根下写 `.oasx-staging-<stamp>/`，逐文件 flush；目标目录已存在时先 rename 成 `.oasx-old-<stamp>/`，再把 staging rename 到目标，最后删掉旧目录。第二步失败时把旧目录 rename 回来。`rename` 在同一文件系统内是原子的。
- Web OPFS：同样先写 staging 目录，再用 `FileSystemHandle.move()` 提交。
- Web IndexedDB：把目录内全部文件的写入和旧版本 key 的删除放进同一个 `readwrite` 事务，事务提交即整目录生效；读取按 key 前缀解析。
- 后端在第一次使用时探测一次：`move()` 可用才选 OPFS，否则整个 BlobStore 用 IndexedDB。能力探测只做一次，避免同一个 BlobStore 在两个后端之间分裂。
- `delete` 删除目录时先把目录整体挪到临时名再删，外部观察不到「删了一半」的目录。

目录级提交和结构化索引之间仍然没有共同事务：调用方按「写 Blob → 提交索引 → 清理旧版本」的顺序推进，启动对账负责清理 `.oasx-staging-*` / `.oasx-old-*` 与孤儿目录。

## Blob migration

主题包从 `<support>/themes/<id>/` 迁到 BlobStore 的 `themes/<id>/`，壁纸从 `<support>/wallpaper/` 迁到 `wallpaper/<path>`，宠物包同理。首次启动把旧目录内容用 `writeFolder` 写入 BlobStore，成功后再删旧目录；迁移可重入，失败时保留旧目录并在恢复门闩里报错，不能一半新一半旧。

Web 不再把整包 base64 写进 `SharedPreferences`：主题和素材统一走 BlobStore（OPFS，降级 IndexedDB），结构化存储只保留主题索引与版本。

## Credentials and cache

`CredentialStore` 只负责秘密值。主机档案等结构化数据只能保存 credential key 或引用。Web 的 WebCrypto 存储是弱保护，不能作为跨设备恢复机制。备份包不包含秘密值，凭据恢复通过重新登录或重新录入完成。

缓存默认使用 provider 的运行时生命周期。需要自定义 TTL、容量或淘汰策略时使用内存 `MemoryCache`。缓存 miss 必须能重新请求或重新计算，清缓存不能删除 SQL 或 Blob 数据。

## Backup and restore

`BackupService` 是唯一允许跨存储域编排的顶层服务。导出包包含：

```text
manifest.json   schema 版本、域列表、平台信息
structured.json 结构化快照和业务表导出
blobs/          Blob 索引和字节
```

导入必须处理版本差异、冲突、缺失 Blob、校验失败和中断恢复。凭据秘密值不导出。数据库 schema 迁移由 Drift 的 schema version 和 migration strategy 实现，业务数据迁移由对应 Repository 或 BackupService 编排。

## Web verification

Web 构建前使用 `dart run tool/prepare_web_storage.dart`，从锁定的 Drift 依赖复制 `sqlite3.wasm` 和 `drift_worker.js`。WASM 必须以 `application/wasm` 提供。`/OASX/` base-href 下资源 URI 必须正确。启动时暴露 `chosenImplementation`，`inMemory` 必须视为持久化失败。无 COOP/COEP 时接受 IndexedDB 变体，但要验证刷新恢复和多标签写入行为。

## Risks and trade-offs

- Web WASM、worker、MIME、base-href 和多标签行为必须实际验证。
- Web IndexedDB 降级可能不具备原生 SQLite 的多标签和 WAL 语义。
- 数据库和文件系统没有跨介质事务，需要安装收据和启动对账。
- 统一抽象减少介质耦合，但业务 Repository 仍需维护表迁移和查询契约。
- Web 安全存储不能提供原生平台级安全边界。

## Migration Plan

1. 建立 `StoragePaths`、`StructuredStore`、Drift 数据库和 `kv` 表。
2. 接入 Riverpod `JsonSqlStorage`，迁移现有偏好和壁纸参数。
3. 根据业务查询需求建立业务表和 Repository。
4. 实现备份、恢复、版本迁移和冲突处理。
5. 抽取 BlobStore，迁移主题包、宠物包、壁纸和其他二进制数据。
6. 接入 CredentialStore，完成秘密值迁移和重新登录路径。
7. 按需增加 MemoryCache，补充 Web、Windows、Android 和其他平台验证。
