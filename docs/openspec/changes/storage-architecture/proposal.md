# Proposal

## Why

OASX 是一个面向 Android、iOS、Linux、macOS、Web 和 Windows 的完整应用。当前存储调用分散在状态、主题、壁纸和导入模块中，业务代码直接依赖 `shared_preferences`、原生文件系统和 Web 特殊实现。这个边界无法承载统一的 SQL 查询、迁移、备份、恢复、占用统计、Web 持久化和后续业务域扩展。

存储架构需要覆盖整个应用。界面偏好、主机档案、凭据引用、主题包、宠物包、壁纸、安装收据和缓存是当前已经识别的数据域，未来的日志、会话、任务、统计、回放和其他业务数据也应能够在相同架构下选择合适的存储介质。当前识别到的数据不构成持久化范围上限。

## What Changes

- 建立统一的应用存储根。原生端使用应用支持目录，数据库固定在 `<support>/db/oasx.sqlite`，主题和宠物包使用 `themes/`，壁纸使用 `wallpaper/`，通用大文件使用 `blobs/`。
- 以 `StructuredStore` 隔离结构化数据库实现。当前后端使用 Drift，业务层不依赖 Drift 的 Row、Table、DAO、Query 或 `MigrationStrategy`。
- 将 `kv` 定义为结构化数据库中的一张专用键值表，用于偏好和 Riverpod `persist` 信封。需要筛选、排序、唯一约束、关联或流式查询的任何业务域必须使用独立业务表和类型化 Repository。
- 以 `BlobStore` 保存大容量二进制数据。数据库保存索引、清单、版本、校验值和逻辑路径，素材字节不进入结构化表。
- 以 `CredentialStore` 保存令牌、API key 和其他秘密值。安全存储不参与普通数据库备份。
- 以 provider 生命周期和必要的 `MemoryCache` 管理可重新获取的内存缓存。缓存不成为唯一数据源。
- 由 `BackupService` 在顶层编排结构化快照、Blob 清单和字节的导出、导入、迁移、冲突处理和一致性对账。
- 规定数据库打开失败、迁移失败、Web WASM 加载失败、配额不足、损坏和 `inMemory` 降级的可见失败路径。

## Capabilities

### New Capabilities

- `storage-architecture`：定义面向整个 OASX 应用的存储根、介质选择、抽象接口、业务表扩展、备份恢复和平台行为。

### Modified Capabilities

- 现有状态、主题、壁纸、导入导出和设置能力将迁移到新的存储接口，但不在本次规范变更中实现具体业务代码。

## Impact

规划会影响 `app/lib/store/`、状态 provider、主题库、壁纸实现、工作坊导入导出、`pubspec.yaml`、Web WASM/worker 资源和平台验证。该 OpenSpec 变更只建立完整规范和实施任务，不直接修改应用代码。
