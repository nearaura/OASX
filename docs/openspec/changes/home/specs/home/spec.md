# Home

## Purpose

定义 OASX 的首页：应用自己的落点，路由 `/app/homeview`，不绑定实例，也不替代实例总览。

## ADDED Requirements

### Requirement: 首页路由

首页 SHALL 以路径 `/app/homeview` 注册在主骨架下，作为一级菜单 `home`（“主页”）的入口。页面组件 SHALL 是 `MainDestination(id: 'home')` 的主视图。系统 MUST NOT 为首页新增第二路径（例如 `/home/home`），也不保留别名。

#### Scenario: 从菜单进入首页

- **WHEN** 用户在一级菜单选择“主页”
- **THEN** 主视图切到 `/app/homeview`，地址与菜单选中态一致

#### Scenario: 不引入第二路径

- **WHEN** 有人新增 `/home/home` 或其它首页路径
- **THEN** 审查拒绝：首页只有一个地址

### Requirement: 不绑定实例

首页 MUST NOT 依赖实例参数，也 MUST NOT 在构建时读取某个实例的数据来决定能否显示。

#### Scenario: 没有任何实例

- **WHEN** 实例列表为空，但首页被直接打开（例如深链或返回栈）
- **THEN** 首页照常显示，不抛“找不到实例”

#### Scenario: 带实例参数访问

- **WHEN** 用 `/app/instances/oas1/overview` 访问
- **THEN** 进入实例总览，不是首页

### Requirement: 默认落点资格

启动门判定为“已就绪”时，默认落点 SHALL 是 `/app/homeview`；MUST NOT 落实例总览或其他二级页。判定本身归 `root-gate`，本要求只约束落点。

#### Scenario: 已就绪启动

- **WHEN** 有实例、有可用凭据、引导完成
- **THEN** 首屏是 `/app/homeview`，不是 `/app/instances/<id>/overview`

### Requirement: 页面骨架

首页内容未定稿期间，页面 SHALL 渲染可见骨架，MUST NOT 返回空白。

#### Scenario: 内容尚未实现

- **WHEN** 首页还没有真实内容分区
- **THEN** 显示可见的占位内容（当前是一行“首页”文字），不是 `SizedBox.shrink()`
