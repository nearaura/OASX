# Spec Delta

## Purpose

让 OASX 在一个独立的 OAS 本体更新页面中呈现和触发单个 OAS 服务端的更新流程，同时不替代 OAS 执行更新与重启。

## ADDED Requirements

### Requirement: OAS 本体更新使用独立页面与状态

OAS 本体更新 SHALL 拥有独立页面、入口和状态，入口固定在 Home 菜单，路由为 `/app/updaterview`；整个客户端只有一份 OAS 本体更新。MUST NOT 与 OASX 前端更新共用页面、面板、进度、失败信息或操作；MUST NOT 按实例或主机拆分；OAS 更新页面的路由、状态和通知 MUST NOT 接收 `instanceId` 或 `hostId` 作为更新目标。

#### Scenario: 两个更新界面互不聚合

- **WHEN** 用户进入 OAS 本体更新页面
- **THEN** 页面只展示 OAS 本体的版本、状态和动作，不出现 OASX 前端更新的版本、进度或安装动作

#### Scenario: OAS 更新入口固定在 Home

- **WHEN** 用户打开 Home 菜单
- **THEN** 只有一个 OAS 本体更新入口，地址为 `/app/updaterview`；实例菜单不提供单独的 OAS 更新入口

#### Scenario: 切换实例或主机不改变 OAS 更新对象

- **WHEN** 用户在其他业务中切换 OAS 实例或主机
- **THEN** OAS 本体更新仍指向同一个 OAS 服务端更新对象，不产生按切换对象区分的新页面、状态或通知

#### Scenario: OASX 前端更新面板不展示 OAS 本体状态

- **WHEN** 用户打开 OASX 前端更新面板
- **THEN** 面板只展示 OASX 自身的版本、状态和动作，不出现 OAS 本体的版本、进度或更新动作

### Requirement: 状态以 OAS 更新流程为准

OAS 本体更新 SHALL 是单个 OAS 服务端的全局状态：一次更新覆盖整个 OAS 服务端，MUST NOT 按实例或主机拆分版本、状态、进度或通知，目标不随实例或主机切换变化。OAS 本体更新的当前版本、最新版本、状态、进度和消息 SHALL 来自 OAS 提供的更新状态；OASX MUST NOT 自行推断版本、伪造进度或用本地文件替换 OAS 本体。

#### Scenario: OAS 推送更新状态

- **WHEN** OAS 推送可更新、下载中或失败状态
- **THEN** OASX 显示 OAS 给出的版本、状态、进度和消息，不自行改变这些值

#### Scenario: OAS 未提供更新能力

- **WHEN** 当前连接的 OAS 没有暴露更新能力
- **THEN** OAS 本体更新页面显示不可用及原因，不显示可执行成功的动作

### Requirement: 更新与重启由 OAS 执行

OASX SHALL 仅在 OAS 声明支持时提供检查、更新、取消等动作；OAS 本体的更新执行与重启 SHALL 由 OAS 自己的维护流程完成，OASX MUST NOT 因 OAS 本体更新重启自身。

#### Scenario: 触发 OAS 本体更新

- **WHEN** 用户触发 OAS 本体更新
- **THEN** OAS 执行更新并在需要时重启；OASX 展示维护或重连状态，不重启 OASX 进程

#### Scenario: OAS 正在维护

- **WHEN** OAS 处于更新、重启或队列恢复状态
- **THEN** 页面显示该状态及可用动作，不把尚未完成的状态显示为完成

### Requirement: 失败与不可用可解释

OAS 本体更新失败、连接断开或当前部署不支持更新时，SHALL 显示明确原因；MUST NOT 把失败或未知状态显示为成功，也不得静默无限重试。

#### Scenario: OAS 本体更新失败

- **WHEN** OAS 返回更新失败
- **THEN** 页面展示失败原因，保留当前 OAS 版本，并给出可执行的后续动作

#### Scenario: 连接断开

- **WHEN** 与 OAS 的连接断开且更新状态尚未完成
- **THEN** 页面显示连接中断，不把更新标记为成功，并可在重连后重新读取状态

### Requirement: 更新提示带对象与目标

OAS 本体更新产生的应用内提示、未读或徽章 SHALL 标明更新对象是 OAS 本体；MUST NOT 与 OASX 前端更新合并成无法区分对象的一条提示。发现可用 OAS 本体更新时，通知域 SHALL 把该更新信息同步写入通知中心的更新类别，不依赖通知开关是否允许弹出横幅或系统通知；记录 OAS 本体对象、版本、构建（OAS 提供时）、发行说明和通知时间，并按通知域的半年规则持久化，到期删除整条记录；点击只进入 OAS 本体更新页面 `/app/updaterview`，不直接执行更新或重启。

#### Scenario: OAS 本体发现新版本

- **WHEN** OAS 返回可更新版本
- **THEN** 更新提示标明这是 OAS 本体更新，不显示为 OASX 自身更新

#### Scenario: OAS 本体更新入库

- **WHEN** 发现可用的 OAS 本体更新，即使通知总开关关闭
- **THEN** 通知中心新增或更新记录，标明 OAS 本体、版本、构建（有则记录）和发行说明；记录按半年保留，点击只进入 OAS 本体更新页面

#### Scenario: OAS 更新通知不带实例或主机目标

- **WHEN** 通知域写入一条 OAS 本体更新
- **THEN** 记录不带实例或主机字段；点击固定进入 `/app/updaterview`，不因当前实例或主机不同而生成不同目标

#### Scenario: 两类更新同时可用

- **WHEN** OAS 本体和 OASX 前端同时存在可用更新
- **THEN** 两个更新分别进入 OAS 页面和 OASX 面板及各自提示，不合并成一个版本或一个进度

#### Scenario: 同一个 OAS 更新重复返回

- **WHEN** OAS 反复返回同一版本更新
- **THEN** 通知中心保留一条按稳定身份去重的 OAS 本体更新记录，不按实例或主机拆分；点击进入同一个 `/app/updaterview` 页面
