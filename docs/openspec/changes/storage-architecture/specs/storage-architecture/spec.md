# Spec Delta

## Purpose

定义面向整个 OASX 应用的统一存储架构。规范覆盖存储根、结构化数据库、业务表、Blob、凭据、缓存、备份恢复、平台行为和可替换实现。

## ADDED Requirements

### Requirement: 应用必须拥有统一存储根

原生平台 MUST 使用应用支持目录作为应用存储根。存储层内部 MUST 统一提供数据库和 Blob 介质根目录。数据库 MUST 使用 `<support>/db/oasx.sqlite`，BlobStore MUST 使用 `<support>/blobs/`。逻辑子路径及历史业务目录 MUST 由所属功能定义。

#### Scenario: 首次启动

- **WHEN** 应用支持目录或所需子目录不存在
- **THEN** 存储初始化创建目录后继续启动

#### Scenario: 数据库打开

- **WHEN** Drift 打开原生数据库
- **THEN** 使用 `StoragePaths.dbDir()` 作为 database directory，并生成 `oasx.sqlite`

### Requirement: 存储必须通过唯一门面公开

应用、启动入口、工具与业务测试 MUST 通过 `package:oasx/store/store.dart` 导入存储能力。门面 MUST 用显式 `show` 列出导出项。测试存储实现的白盒测试 MAY 在 `test/store/` 内直接导入实现。存储层 MUST 只依赖自身、Dart SDK 和登记的基础设施依赖。业务键、目录、数据格式、模型和迁移 MUST 由对应功能定义。

#### Scenario: 外部引用存储内部实现

- **WHEN** 应用文件从门面以外的存储文件导入，或通过 `export`、`part` 接入存储库
- **THEN** 存储边界 lint MUST 报告违规，条件分支内的引用同样适用

#### Scenario: Web 加载存储门面

- **WHEN** Web 代码导入存储门面
- **THEN** 存储能力 MUST 通过 Web 实现提供，原生路径类型留在实现内部

### Requirement: 数据库实现必须通过 StructuredStore 隔离

业务层 MUST 依赖 `StructuredStore` 或具体业务 Repository。业务层 MUST NOT 依赖 Drift 的 Row、Table、DAO、Query 或迁移类型。当前 Drift 实现 MUST 集中在结构化存储适配域。

#### Scenario: 替换数据库

- **WHEN** 使用另一种数据库实现替换 Drift
- **THEN** 业务接口和消费者无需修改，只修改实现和装配

### Requirement: KV 表与业务表必须保留不同职责

系统 MUST 使用 `kv` 表保存键值状态和 Riverpod 持久化信封。`readDomain` 和 `watchDomain` MUST 只查询 KV 域。任何需要筛选、排序、唯一约束、关联、事务语义或流式查询的业务数据 MUST 使用独立表和类型化 Repository。

#### Scenario: 保存偏好

- **WHEN** provider 持久化主题或应用选项
- **THEN** 通过 `StructuredStore` 的 KV 操作保存 JSON、domain、destroyKey 和 expireAt

#### Scenario: 查询业务记录

- **WHEN** 上层按业务字段查询任意业务记录
- **THEN** 通过该业务域的 Repository 查询独立表，并保留索引、排序、约束和 Stream 能力

### Requirement: 结构化读写必须异步且可失败

`StructuredStore` 和业务 Repository 的读写 MUST 返回 `Future` 或 `Stream`。数据库打开失败、迁移失败、WASM 加载失败、配额不足、数据损坏或不可用实现 MUST 进入可见失败状态。恢复门闩 MUST 提供重试或清理路径，不能永久等待。启动后第一个路由的判定归 `root-gate`（[design](../../../root-gate/design.md)），存储失败不改变落点。

#### Scenario: 恢复成功

- **WHEN** 数据库打开并完成迁移
- **THEN** 恢复门闩放行应用，provider 可以异步读回持久状态

#### Scenario: 恢复失败

- **WHEN** 数据库打开或迁移失败
- **THEN** 应用显示错误状态并提供重试或清理入口

### Requirement: Web 持久化实现必须可观察

Web MUST 提供匹配 Drift 版本的 WASM 和 worker。WASM 响应 MUST 使用 `application/wasm`。系统 MUST 暴露实际选择的数据库实现。选择 `inMemory` MUST 视为持久化不可用。

#### Scenario: Web 刷新恢复

- **WHEN** Web 写入数据后刷新页面
- **THEN** 数据从持久化实现恢复，且实现不是 `inMemory`

### Requirement: 大文件必须通过 BlobStore

主题、宠物、壁纸、导入包以及未来的大容量二进制数据 MUST 通过 `BlobStore` 保存。结构化数据库只保存索引、清单、逻辑路径、版本和校验信息。Blob 写入 MUST 支持临时写入、校验和原子提交语义。

多文件包 MUST 通过目录级原子提交（`writeFolder`）写入：写入成功时整个目录生效，失败时旧版本 MUST 保持不变。禁止先删除旧目录再逐个写文件。删除目录 MUST 不暴露半删除状态。

#### Scenario: 安装中断

- **WHEN** Blob 写入完成但结构化索引提交失败
- **THEN** 启动对账可以识别临时或孤儿文件，不能留下已完成但指向不存在 Blob 的记录

#### Scenario: 升级主题包时进程退出

- **WHEN** 目录级提交写到一半进程退出
- **THEN** 已安装的旧版本仍能完整读取，残留的临时目录由启动对账清理

### Requirement: 秘密值必须独立保存

令牌、API key、密码材料和其他秘密值 MUST 通过 `CredentialStore` 保存。普通数据库、结构化快照、Blob 清单和备份包 MUST NOT 包含秘密值。凭据引用 MAY 存入业务表。

#### Scenario: 导入凭据引用

- **WHEN** 用户导入包含凭据引用的业务记录
- **THEN** 恢复引用和非秘密字段，并通过重新登录或重新录入建立秘密值

### Requirement: 缓存必须可丢弃

可重新获取或重新计算的数据 MUST 只保存在 provider 运行时状态或内存 `MemoryCache`。缓存 MUST 支持与业务需要匹配的 TTL、容量或生命周期淘汰。缓存丢失 MUST 触发重新获取或重新计算，不能删除结构化数据和 Blob。

#### Scenario: 清理缓存

- **WHEN** 用户清理缓存或进程重启
- **THEN** 持久化数据和 Blob 保留，缓存 miss 触发重新构建

### Requirement: 备份恢复必须由顶层服务编排

`BackupService` MUST 负责结构化快照、业务表数据、Blob 清单和字节的导出、导入、版本处理、冲突报告和一致性对账。其他存储域 MUST NOT 直接互相调用完成跨域备份流程。备份 MUST 排除秘密值。

#### Scenario: 旧版本导入

- **WHEN** 导入包的 schema 版本低于当前版本
- **THEN** 在写入当前存储前执行版本迁移，并报告无法自动解决的冲突

#### Scenario: 恢复后对账

- **WHEN** 结构化索引和 Blob 内容同时恢复
- **THEN** 校验索引指向的 Blob 存在且校验值匹配，否则报告失败或移除未完成记录
