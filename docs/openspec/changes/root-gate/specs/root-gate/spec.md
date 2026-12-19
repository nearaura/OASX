# Root Gate

## Purpose

让「启动后第一个界面」只有一个判定入口：只读本地已就绪状态，按固定优先级决定落在引导、登录还是主界面，并在任何异常下给出可用的安全落点。

## ADDED Requirements

### Requirement: 单一判定入口

启动后第一个路由 MUST 由 `root-gate` 的判定结果决定。router 的空路径重定向、`deepLinkBuilder` 与调用方 MUST NOT 各自决定首屏。

#### Scenario: 空路径启动
- **WHEN** 应用以空路径启动且没有深链
- **THEN** 首屏由 `root-gate` 判定给出，而不是由写死的实例路径给出

#### Scenario: 新增一处首屏判断
- **WHEN** 开发者在别处新增「启动时该去哪个页面」的判断
- **THEN** 该判断必须收敛进 `root-gate`，否则审查不通过

### Requirement: 只读本地状态

判定 MUST 只使用本地已就绪的状态，MUST NOT 发起网络请求或等待远端结果。

#### Scenario: 网络不可用
- **WHEN** 设备离线且从未连接过
- **THEN** 判定照常完成，结果基于本地状态（无实例或未连接 → 引导或登录）

#### Scenario: 存储尚未就绪
- **WHEN** `storageReadyProvider` 仍在加载
- **THEN** 首帧照常渲染外壳，判定在存储就绪后执行一次，不阻塞首帧

### Requirement: 优先级

判定 SHALL 按以下顺序：深链 > 显式 `initialScreen` > 持久状态（上次实例、引导完成、凭据存在）> 安全兜底。

#### Scenario: 深链与持久状态冲突
- **WHEN** 深链指向某个实例，而上次活动实例是另一个
- **THEN** 采用深链目标，并更新「上次活动实例」

#### Scenario: 显式入口与持久状态冲突
- **WHEN** 调用方传入 `initialScreen`（测试或布局预览）
- **THEN** 采用显式入口，不读取持久状态

### Requirement: 上次实例恢复

若存在上次活动实例且该实例仍存在，判定 SHALL 回到该实例；实例已不存在时 MUST NOT 落入不存在的路径。

#### Scenario: 上次实例已被删除
- **WHEN** 持久状态记录实例 A，但实例列表中没有 A
- **THEN** 落到实例列表或引导，而不是请求 `instances/A/...`

#### Scenario: 首次安装
- **WHEN** 没有任何实例、没有完成引导
- **THEN** 落到引导页

### Requirement: 安全兜底

判定过程抛错或输入缺失时 MUST 落到可用界面（引导或主界面），MUST NOT 白屏、退出或停在空路由。

#### Scenario: 持久状态读取失败
- **WHEN** 实例或引导状态读取抛错
- **THEN** 落到引导页并记录错误原因，用户可继续操作

### Requirement: 判定可观测

每次判定 SHALL 记录结果与原因（例如 `setup:no-instances`、`main:last-instance`），格式由测试锁定。

#### Scenario: 排查落点
- **WHEN** 用户报告「打开就在登录页」
- **THEN** 启动日志中能看到该次判定的结果与原因
