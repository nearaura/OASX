# OAS 本机托管

## Purpose

划定 OASX 对托管实例的直接进程与服务控制权。让 App 能按托管归属区分 OASX 托管和外部管理的实例，并将同一连接接口用于两者。

## ADDED Requirements

### Requirement: 直接托管控制权

`oas_runtime` SHALL 管理由 OASX 托管的 OAS 实例。只有对应宿主能验证 OASX 持有直接托管控制权时，运行时 SHALL 提供进程级或服务级操作。直接托管权归其他主体的 OAS SHALL 归类为外部管理，部署位置、启动方式和服务端授权独立于该分类。

#### Scenario: 连接具备生命周期接口的外部管理实例

- **WHEN** 用户连接一个由其他主体托管的 OAS，且该服务端允许 OASX 请求重启
- **THEN** 该实例仍归类为外部管理，`oas_runtime` 的直接进程与服务操作只适用于 OASX 托管的实例

### Requirement: 托管与业务连接分别报告

`oas_runtime` SHALL 通过平台宿主管理实例并向 App 交付可用于业务连接的端点及鉴权信息。App SHALL 分别取得托管状态和业务连接状态。

#### Scenario: 托管实例的业务连接断开

- **WHEN** 业务 WebSocket 断线，平台宿主仍持有托管控制权
- **THEN** App 可分别取得业务断线和实例仍受托管的状态
