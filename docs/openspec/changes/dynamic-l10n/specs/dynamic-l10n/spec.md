# Spec Delta

## Purpose

定义 OASX 运行时可下发翻译能力：翻译表的内存结构与查找语义、context + key 复合匹配与回退、启动缓存与 OAS 同步、按语言持久化、链式调用接口与 UI 刷新行为。

## ADDED Requirements

### Requirement: 翻译表必须支持运行时新增 key 与更新 value

系统 MUST 在运行时把 OAS 下发的词条合并进内存翻译表，不依赖重新编译或发版。合并 MUST 同时影响新 key（新增条目）与已有 key（覆盖 value）。合并后下一次读取 MUST 返回新值。

#### Scenario: 下发新 key

- **WHEN** OAS 下发当前语言表中不存在的 `key → value`
- **THEN** 该 key 被写入内存表，随后以该 key 调用翻译返回新 value

#### Scenario: 更新已有 key 的 value

- **WHEN** OAS 下发已存在 key 的新 value
- **THEN** 内存表中该 key 的 value 被覆盖，随后调用返回新 value

### Requirement: 内置基础翻译表必须所有语言 key 对齐

`BaseMessages` 中每个支持语言（locale）的内置词条 MUST 拥有完全相同的 key 集合。新增内置 key MUST 同时写入所有语言；任何语言缺失或多余一个 key MUST 被测试判失败并阻断合并。此约束只针对随应用发布的基础表；OTA 运行时下发的增量词条允许只出现在部分语言，未命中时走既有回退链。

#### Scenario: 基础 key 只加了中文

- **WHEN** 新增一个内置 key 只写入 `zh-CN`，`en-US` 没有
- **THEN** `base_key_parity_test.dart` 失败，PR 的 `flutter test` 变红

#### Scenario: 全语言同时补齐

- **WHEN** 同一内置 key 写入所有支持语言
- **THEN** 对齐测试通过

#### Scenario: 新增语言

- **WHEN** 加入新的支持语言，其基础表未提供完整 key 集合
- **THEN** 对齐测试失败，不允许只加空表或部分词条

#### Scenario: OTA 增量不受此约束

- **WHEN** OAS 只下发某一种语言的新 key
- **THEN** 对齐测试不失败，该 key 在未下发语言里走裸 key 缺失时的兜底

### Requirement: context 与 key 必须复合匹配并回退

系统 MUST 用 `context::key` 作为复合 key 精确匹配。仅当 context 与 key 同时匹配时才返回上下文译文。`context::key` 未命中、或调用时没有 context 时，只要裸 `key` 存在，MUST 优先用裸 `key` 的默认译文——不论是否传了 context、也不论表里是否有其他 context 的同名条目。默认译文也不存在时 MUST 返回 `key` 本身。不得用 ARB 的 `context` 元数据或 `select` 分支替代该语义。

#### Scenario: context 与 key 同时匹配

- **WHEN** 以 `'save'.tr('dialog')` 调用，且表中存在 `dialog::save`
- **THEN** 返回 `dialog::save` 对应的上下文译文

#### Scenario: 有 key 但没匹配到 context::key 时优先用裸 key

- **WHEN** 以 `'save'.tr('toolbar')` 调用，表中无 `toolbar::save`，但存在裸 `save`
- **THEN** 用裸 `save` 的默认译文，不返回 key 本身

#### Scenario: 没有 context 但有 key

- **WHEN** 调用 `'save'.tr(context)`，`context::save` 未命中，但表中存在裸 `save`
- **THEN** 用裸 `save` 的默认译文；无论 context 传了什么值，只要裸 `save` 存在就先用它

#### Scenario: 无 context 直接取默认

- **WHEN** 以 `'save'.tr()` 调用
- **THEN** 只查裸 `save`，不拼任何 context 前缀

#### Scenario: 复合 key 与默认都不存在

- **WHEN** 查不到复合 key 也查不到裸 key
- **THEN** 返回传入的 key 字符串本身，不返回空串、不抛异常

#### Scenario: context 与 key 不是条件选择关系

- **WHEN** 表中同时存在 `dialog::save` 与其他 context 下的 `save`
- **THEN** 仅按传入的 context 精确取对应条目，不依据参数值或运行时条件在多个 context 间切换

### Requirement: context 必须是受约束且大小写敏感的字符串

context MUST 是字符串，且 MUST 只含字母、数字与下划线（正则 `[A-Za-z0-9_]+`）；不得包含 `:`、`::`、空格、`-` 或其他符号。context MUST 大小写敏感，`Dialog` 与 `dialog` 视为不同 context。context MUST NOT 是枚举。非法 context MUST 在门面拼 key 之前明确抛 `ArgumentError`，MUST NOT 静默走兜底。

#### Scenario: 合法 context

- **WHEN** 以 `'save'.tr('dialog_toolbar2')` 调用
- **THEN** 按 `dialog_toolbar2::save` 正常查表

#### Scenario: 非法 context 含分隔符

- **WHEN** 以 `'save'.tr('dialog::toolbar')` 调用
- **THEN** 门面抛 `ArgumentError`，不拼 key、不查表

#### Scenario: 非法 context 含空格或连字符

- **WHEN** 以 `'save'.tr('my dialog')` 或 `'save'.tr('my-dialog')` 调用
- **THEN** 门面抛 `ArgumentError`

#### Scenario: 大小写敏感

- **WHEN** 表中只有 `dialog::save`，以 `'save'.tr('Dialog')` 调用
- **THEN** 不命中 `dialog::save`；若存在裸 `save` 则用裸 key 译文，否则返回 `save` 本身

### Requirement: 调用接口必须保持链式简洁风格

系统 MUST 通过 `String` 扩展提供 `'key'.tr(context)` 形态的调用，context 为可选位置参数。无 BuildContext 的场景 MUST 提供等价的全局访问入口。调用方 MUST NOT 需要自行拼接 `context::` 前缀或管理翻译表实例。

#### Scenario: 在 widget 中调用

- **WHEN** 业务代码写 `'save'.tr('dialog')`
- **THEN** 扩展方法内部完成复合 key 拼装与查表，返回译文

#### Scenario: 无 context 场景调用

- **WHEN** 无 BuildContext 的状态或服务代码需要翻译
- **THEN** 通过门面提供的全局入口读取当前语言并查表

### Requirement: 语言表选择必须分层回退

系统 MUST 先按 locale 选出语言表，再在表内执行复合 key 查找链。locale 选择 MUST 依次尝试精确 `languageCode_countryCode`、去国家码的相似语言、`fallbackLocale`。语言维度与复合 key 维度 MUST 相互独立。

#### Scenario: 精确 locale 命中

- **WHEN** 当前 locale 为 `zh_CN` 且存在该表
- **THEN** 只在 `zh_CN` 表内执行复合 key 查找

#### Scenario: 相似语言回退

- **WHEN** 当前 locale 对应的精确表不存在，但存在 `zh` 表
- **THEN** 回退到 `zh` 表内查找

#### Scenario: fallbackLocale 回退

- **WHEN** 精确表与相似语言表均无目标词条，且配置了 `fallbackLocale`
- **THEN** 回退到 fallback 语言表查找对应词条

### Requirement: 启动必须先读本地缓存再通过订阅同步 OAS

启动落点由 `root-gate` 判定（[design](../../../root-gate/design.md)），l10n MUST NOT 参与首屏判定。启动时 MUST 尝试读取本地 OTA JSON 并合并进内存表，保证壳之后的界面直接使用缓存文案，不阻塞在网络请求上。随后 MUST 经连接判断契约探测 OAS；可达时 MUST 通过 WebSocket 消息订阅异步接收最新 OTA 翻译，每收到一条 payload 就同时更新内存表与本地文件；不可达时 MUST 仅使用本地缓存，不报错、不阻塞启动。连接判断 MUST 是可替换的契约，当前 MUST 用假探针，后续可换真实探测而不改翻译表。

#### Scenario: 有本地缓存且 OAS 不可达

- **WHEN** BlobStore 的 `i18n/{locale}.json` 存在，但连接探针返回不可达
- **THEN** 用缓存译文出首帧，启动继续，不显示错误

#### Scenario: 有本地缓存且 OAS 可达

- **WHEN** 本地缓存已读入内存，且连接探针放行
- **THEN** 订阅数据源，收到异步推送的翻译后合并进内存并写回本地文件，界面刷新为新译文

#### Scenario: 无本地缓存且 OAS 不可达

- **WHEN** 本地无 OTA JSON 且连接探针返回不可达
- **THEN** 使用内置兜底文案（或 key 本身）出界面，启动不中断

#### Scenario: 夹具异步返回数据

- **WHEN** 使用 `FakeOasTranslationSource` 夹具，延迟推送一份按语言分组的 payload
- **THEN** `syncFromOas()` 在其异步到达后完成合并与写盘，证明链路不依赖 OAS 后端即可验证

#### Scenario: 假连接探针可注入不可达

- **WHEN** 测试把 `FakeConnectionProbe` 设为不可达
- **THEN** 启动不触发订阅，只用本地缓存，不报错

#### Scenario: 下发词当场生效

- **WHEN** 订阅收到的新词条完成内存合并
- **THEN** 当前会话内无需重启即可读到新译文，修复旧方案"只写盘、下次启动才生效"的问题

### Requirement: OTA 翻译必须经存储门面按语言持久化并原子写入

系统 MUST 通过 `blobStoreProvider`（`package:oasx/store/store.dart`）以逻辑路径 `i18n/{locale}.json` 保存 OTA JSON，物理落点为 `StoragePaths.supportRoot()/blobs/i18n/{locale}.json`。写入 MUST 使用 `BlobStore.writeFolder('i18n', ...)` 做目录级原子提交，map 的 key 是相对 `i18n/` 的文件名（如 `zh-CN.json`），value 是合并后的全量语言表。业务键与 JSON 格式 MUST 由 l10n 功能域定义，不混入通用存储层；l10n MUST NOT 自己实现临时文件 + rename，MUST NOT 直接引用 store 内部实现文件。

#### Scenario: 同步写盘

- **WHEN** 订阅收到翻译需要持久化
- **THEN** 译文按语言原子写入 `i18n/{locale}.json`，中途失败不留半个文件

#### Scenario: 多语言一次提交

- **WHEN** 一次 payload 同时包含多种语言的译文
- **THEN** 用 `writeFolder('i18n', {...})` 整目录替换，失败时旧版本完整保留

#### Scenario: 缺少缓存

- **WHEN** 逻辑路径下没有对应语言的 JSON
- **THEN** 捕获 `BlobMissing` 当"无缓存"处理，不向业务暴露存储内部异常

#### Scenario: 存储边界

- **WHEN** l10n 模块需要读写 OTA JSON
- **THEN** 只 import `package:oasx/store/store.dart` 并用 `blobStoreProvider`，不复制原生路径常量到业务层

### Requirement: 语言偏好必须支持三选一并持久化

系统 MUST 提供「跟随系统 / 简体中文 / English」三选一的语言偏好，MUST 通过 Riverpod `persist` + `kv` 持久化并可跨启动恢复。默认值为「跟随系统」。该状态 MUST 放在 `state/`（共享状态目录），不放进 `l10n/`。当前语言 MUST 在启动时按偏好确定（根门在壳显示期间判定，见 [root-gate](../../../root-gate/design.md)），MUST NOT 先以系统语言画出内容再闪切成偏好语言。运行时修改偏好 MUST 当场切换语言并刷新依赖方，无需重启。

#### Scenario: 默认跟随系统

- **WHEN** 用户从未设置语言偏好
- **THEN** 当前语言按系统 locale 选择（中文系统选 zh-CN，英文系统选 en-US，其他回退 zh-CN）

#### Scenario: 选择中文后重启

- **WHEN** 用户选择「简体中文」后重启应用
- **THEN** 恢复的偏好为「简体中文」，壳之后的界面即为中文，不出现先英文后中文的闪切

#### Scenario: 选择英文后重启

- **WHEN** 用户选择「English」后重启应用
- **THEN** 恢复的偏好为「English」，壳之后的界面即为英文

#### Scenario: 运行时切换立即生效

- **WHEN** 用户在设置页选择另一门语言
- **THEN** 偏好写入 kv，当前语言当场切换，依赖文案的 widget 收到刷新，无需重启

#### Scenario: 偏好缺失或非法

- **WHEN** kv 中没有语言偏好记录，或存的值不在三选一枚举内
- **THEN** 回退到「跟随系统」，不报错、不阻塞启动

### Requirement: UI 刷新必须用 Riverpod 精准 notify

语言切换与 OTA 合并后 MUST 通过 Riverpod 通知依赖方重建，MUST NOT 使用 GetX 的整树 `performReassemble()`。缓存文案 MUST 在首帧可用，不依赖网络返回。

#### Scenario: 语言切换刷新

- **WHEN** 语言被切换
- **THEN** 只通知依赖语言状态的 widget 重建，不整树重建

#### Scenario: OTA 合并刷新

- **WHEN** 启动同步把新译文合并进内存
- **THEN** 依赖翻译表的 widget 收到通知并刷新为新译文

### Requirement: 翻译层必须独立于 GetX 与 Flutter 本地化体系

翻译实现 MUST 是纯 Dart 模块，不依赖 GetX 的路由或状态管理，不走 `localizationsDelegates` / `Localizations.of`。业务代码 MUST 只 import l10n 门面，不直接引用内部实现文件。

#### Scenario: 模块依赖边界

- **WHEN** 审查 l10n 模块的 import
- **THEN** 门面之外的业务文件不得直接导入 `translation_map.dart` 或 `locale_provider.dart`

#### Scenario: 移除 GetX

- **WHEN** 应用不再依赖 GetX
- **THEN** 翻译能力不受影响，无需为翻译保留 GetX
