# OASX 项目架构候选提案

## Why

OASX 需要先明确项目级目录、模块依赖和数据归属，让新增功能知道代码放在哪、状态从哪里来、操作该交给谁。这份候选稿为后续专项规范提供共同的架构边界。

## What Changes

- `oas_client` 负责对接 OAS `solana` 的 `/api/ws` 订阅与 RPC，供 OASX 托管和外部管理的 OAS 共用。服务端公开且授权的生命周期操作也经由此客户端请求。
- `oas_runtime` 负责 OASX 托管实例的直接进程或服务管理，控制权由对应宿主验证。
- `oas_platform` 集中各系统的适配及原生桥，通过统一能力表供 App 和运行时使用。
- App 按功能组织页面，集中装配三个包，维护界面状态及客户端资料，并将运行时提供的连接信息交给业务客户端。
- 以 [architecture.md](../../../architecture.md) 为架构真源，记录目录、数据流与依赖规则。设计稿说明选型依据。进程启停、连接恢复、平台能力和功能域内部实现由专项规范定义。

## Capabilities

### New Capabilities

- `server-connection` — OAS 业务协议、托管与外部管理实例的统一接入，以及获授权的服务端生命周期请求。
- `engine-process` — 本机托管职责、进程控制权及连接交接。
- `platform-capabilities` — 各系统的平台适配、能力查询和缺失语义。

### Modified Capabilities

无。

## Impact

涉及 App 的顶层目录与装配、`oas_client`、`oas_runtime`、`oas_platform` 三个包的边界，以及 App 与 OAS 之间的数据流。候选稿以现有 OAS 协议为接入基准，待评审选定方案后再制定实施任务。
