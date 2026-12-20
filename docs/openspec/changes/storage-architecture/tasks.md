# Tasks

## 1. 规范和存储根

- [x] 1.1 固化 `StoragePaths`，统一应用支持目录、数据库和 Blob 介质根目录，逻辑子路径归业务模块。
- [x] 1.2 明确 Web 不依赖原生路径，记录 Drift Web、OPFS 和 IndexedDB 的平台实现边界。
- [x] 1.3 建立 `StructuredStore` 契约、`KvRecord` 和 provider 装配接口，持久化键由业务模块定义。

## 2. Drift 结构化后端

- [x] 2.1 引入 `drift`、`drift_flutter` 和 `drift_dev`，建立 `OasxDatabase` 和生成代码。
- [x] 2.2 创建单库 `oasx.sqlite` 和 `kv` 表，字段包含 key、JSON、domain、destroyKey、expireAt 和更新时间。
- [x] 2.3 实现 `DriftStructuredStore`，只在结构化存储域 import Drift。
- [x] 2.4 实现 `JsonSqlStorage implements Storage<String, String>`，将 Riverpod 信封映射到 `kv`。
- [x] 2.5 实现 schema version、迁移、过期清理、快照、恢复和占用统计。
- [x] 2.6 为打开失败、迁移失败、损坏、配额不足和 `inMemory` 增加恢复门闩失败终态。

## 3. 业务表和 Repository

- [x] 3.1 根据真实业务查询需求设计业务表，而不是把领域对象压入 KV JSON。
- [ ] 3.2 主机档案：业务域定义 `HostProfile` 与 `HostRepository`，实际查询需求出现后再设计专用适配器。当前无消费者，暂不建表。
- [ ] 3.3 安装收据：同上，业务域定义契约，实际查询需求出现后再设计专用适配器。当前无消费者，暂不建表。
- [x] 3.4 规定新增业务域使用类型化 Repository，不能通过 `readDomain` 代替 SQL 查询。契约和专用实现归业务域，见 design.md「Business repositories」。
- [x] 3.5 为 `StructuredStore` 与 `kv` 表编写后端契约测试；业务表的测试随业务域落地时补。

> 2026-12-12 更正：3.2 / 3.3 一度把业务契约与实现一起放进 `store/structured_store/`，属于分层错误，已撤回。分层约束见 `docs/architecture.md`「`store/` 门面」，守卫为 `app/test/arch/store_direction_test.dart`。

## 4. 现有数据迁移

- [x] 4.1 将主题、外观、壁纸参数、语言和其他现有偏好迁入 `kv`。
- [x] 4.2 实现旧 `shared_preferences` 键到新结构化存储的幂等迁移。
- [x] 4.3 覆盖只有旧键、只有新键、两者同时存在和迁移失败的测试。
- [x] 4.4 保证迁移不把秘密值复制到普通数据库。

## 5. 备份和恢复

- [x] 5.1 实现顶层 `BackupService`，编排结构化域和 Blob 域。
- [x] 5.2 定义 `manifest.json`、结构化快照和 Blob 索引/字节的导出格式。
- [x] 5.3 实现导入版本迁移、冲突报告、重复数据处理和恢复后的索引/Blob 对账。
- [ ] 5.4 验证备份包不包含凭据秘密值，凭据恢复进入重新登录流程。（包结构已不含凭据；应用当前没有登录流程，凭据恢复路径待登录落地时接）

## 6. Blob、凭据和缓存

- [x] 6.1 实现原生文件 BlobStore，支持临时文件、校验、`writeFolder` 目录级提交与孤儿清理。（单文件 `writeAtomic`、路径校验、删除、占用、目录级 `writeFolder`（staging → 旧目录改名 → 提交，失败回滚）均已实现，`blob_store_io_test` 覆盖替换、失败保留旧版本、空目录与非法子路径、临时目录不进 `list`）
- [x] 6.2 实现 Web OPFS BlobStore 和 IndexedDB 兜底，验证配额和多标签行为。（Chrome 里跑通：单文件写/读/list、缺文件 `BlobMissing`、`../` 拒绝 `ArgumentError`、`writeFolder` 安装包并在替换后读不到旧资产、删目录为空，`usage()` 报 `6989/10737425229`。后端探测发现 Chrome 159 的 `FileSystemDirectoryHandle` 没有 `move()`，整块走 IndexedDB 事务，与 design 的能力探测一致；多标签行为在 7.3 验证）
- [ ] 6.3 将主题、宠物、壁纸和其他大文件迁移到 BlobStore。（已完成：主题模块从存储门面取得 Blob 根目录并定位 `blobs/themes`，`main.dart` 注册 `migrateThemeFolders`，存储恢复门闩把旧 `<support>/themes/user-*` rename 进 BlobStore 根；Web 主题库改成 `themes/<id>/` + `writeFolder/read/list/delete`，不再把整包 base64 写进 `SharedPreferences`，旧键在首次 `list()` 时搬进 BlobStore；`theme_migration_test` 与 `theme_library_web_test` 覆盖搬迁、不覆盖同名、安装/列出/读取/导出/删除、重复安装拒绝与替换、旧 prefs 迁移。剩余：native `ThemeLibrary` 内部的 `Directory`/`File` 调用换成 `BlobStore`（workshop、导出、字体、图片失效逻辑随之调整），然后迁壁纸和宠物）
- [x] 6.4 实现 CredentialStore，迁移令牌和 API key，并明确 Web 弱保护语义。（`PlatformCredentialStore` 走 `flutter_secure_storage` 11.2.0；Windows、Android、Web 三个平台实跑探针均为 `first=secret-value updated=updated-value afterDelete=null`。Windows 侧插件仍要求 ATL，用 `app/windows/cmake/atl_shim/atlstr.h` 补了缺失的 `CA2W`/`CW2A`；当前没有存量令牌可迁）

## 7. 平台验证

- [x] 7.1 Windows 验证数据库确实位于应用支持目录的 `db/oasx.sqlite`。（实跑 Release：`%APPDATA%\com.oas\oasx\db\oasx.sqlite`，32 KB）
- [x] 7.2 Web 构建验证 WASM MIME、worker、base-href 和非 `inMemory` 持久化。（`web/sqlite3.wasm` 的 MIME 为 `application/wasm`、`drift_worker.dart.js` 返回 200；drift 选了 IndexedDB，`oasx` 库 version 1、`blocks`/`files` 两个 store、16 个 4096 字节块，刷新后仍在）
- [x] 7.3 验证 Web IndexedDB 降级、刷新恢复和多标签同时写入行为。（无 COOP/COEP 时落到 IndexedDB 降级；单标签与双标签同时重载后都还能读到 16 个块，控制台无异常。drift 的 IndexedDB 后端不做跨标签写协调，这是已知限制，不是本实现引入的）
- [ ] 7.4 在 Android、iOS、Linux、macOS 和 Windows 按验证矩阵运行分析、测试和存储流程。（已跑：Windows 的 analyze/test/build/Release 启动，Android 的 `flutter build apk --release`、模拟器启动与数据库检查，Web 的 build 与浏览器探针；iOS、Linux、macOS 未运行）
- [x] 7.5 运行契约测试，确保替换 `StructuredStore` 实现不会改变业务层行为。

## 8. 存储门面验收

- [x] 8.1 应用启动、业务代码和工具只通过 `store.dart` 使用存储。公开导出使用 `show`，业务键、目录和迁移由功能模块持有。
- [x] 8.2 CI 运行存储边界 lint 和架构测试，覆盖绕过门面、反向依赖、条件分支和 `part`。
- [x] 8.3 运行全量 Flutter 测试并验证 Windows、Android 和 Web 的存储门面。平台记录见 `docs/testing/`。
