# OAS 服务端连接

## Purpose

让各平台的 OASX 通过同一客户端接入 OAS，获取业务主题状态并提交业务命令或经授权的生命周期请求。OASX 托管与外部管理的 OAS 沿用相同的连接契约。

## ADDED Requirements

### Requirement: OAS 业务协议

OASX SHALL 通过 `oas_client` 对接 OAS `solana` 的 `/api/ws` 主题订阅与 RPC。客户端 SHALL 以主题推送为 OAS 业务状态来源，并向调用方分别呈现业务状态和命令结果。

#### Scenario: 观察后端状态并提交命令

- **WHEN** 页面观察 OAS 业务主题并提交对应的业务命令
- **THEN** 页面通过同一业务客户端取得主题状态和命令结果，各自按服务端协议解释

### Requirement: 托管与外部管理的 OAS 共用客户端

App SHALL 将业务端点与对应的鉴权信息交给 `oas_client`。OASX 托管与外部管理的 OAS SHALL 使用同一套面向页面的业务接口。各端点的业务状态 SHALL 归属各自的连接会话。

#### Scenario: 切换业务端点

- **WHEN** 用户从 OASX 托管的 OAS 切换到外部管理的 OAS
- **THEN** 页面使用相同的业务接口取得当前会话的数据，原会话的数据仍归属原端点

### Requirement: 经服务端授权的生命周期操作

对于 OAS 公开的生命周期操作，`oas_client` SHALL 通过该服务端定义的 WebSocket RPC 或 HTTPS 接口提交请求并呈现结果。操作的授权和执行 SHALL 由服务端及其宿主负责。请求的接收或完成 SHALL 保持实例原有的托管归属。

#### Scenario: 请求外部管理的 OAS 重启

- **WHEN** 用户已连接外部管理的 OAS，且目标服务端支持并授权当前会话请求重启
- **THEN** `oas_client` 将重启请求发给目标服务端，由该侧执行并反馈，实例仍属于外部管理

#### Scenario: 服务端拒绝生命周期请求

- **WHEN** 服务端不提供对应操作或拒绝当前会话的请求
- **THEN** 客户端呈现该操作不可用或被拒绝，实例的托管归属保持不变

### Requirement: OAS 业务数据与客户端资料的归属

OAS SHALL 作为任务、配置、队列、日志和运行状态的权威来源。App SHALL 将主机档案、凭据引用、界面偏好和编辑草稿作为客户端资料管理。页面 SHALL 按当前连接会话读取 OAS 业务状态，并保持业务状态与本地资料的来源可区分。

#### Scenario: 已保存主机档案但尚未连接

- **WHEN** App 恢复上次保存的主机档案并打开任务页，但当前会话尚未收到任务数据
- **THEN** 页面可显示已保存的主机信息，任务状态以当前连接的实际数据为准
