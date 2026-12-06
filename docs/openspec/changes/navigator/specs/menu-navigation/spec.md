# 两级菜单导航

## Purpose

统一一级菜单和二级菜单的选择、路由和返回行为，让用户在不同骨架下都能回到原来的业务位置。

## ADDED Requirements

### Requirement: 两级菜单导航

一级和二级菜单 SHALL 提供主视图业务目的地的选择。一级菜单 SHALL 显示主页、各 OAS 实例以及固定在底部的设置。主页 SHALL 提供主页、更新器和工具，每个实例 SHALL 提供自己的总览和任务树。宽屏和中屏浏览菜单时 SHALL 保留当前业务目的地及路由。窄屏一级菜单 SHALL 使用 `/menu`，二级菜单 SHALL 使用 `/menu/<分组>`，菜单路径 SHALL 独立于来源业务路径。`/menu` 和 `/menu/<分组>` SHALL 仅在窄屏骨架下使用。菜单路由切换期间 SHALL 保留最近选中的一级、二级菜单。实例总览和任务参数 SHALL 分别使用 `/instances/:instanceId/overview` 和 `/instances/:instanceId/argsview/:taskId`。业务路由匹配后 SHALL 将对应的实例、任务与菜单选择同步到共享状态。

#### Scenario: 实例使用自己的二级菜单和主视图内容

- **WHEN** 用户浏览另一实例的二级菜单并选择与当前实例同名的任务
- **THEN** 应用 SHALL 在选择任务后同时更新实例和任务选择，并在 `/instances/:instanceId/argsview/:taskId` 显示新实例的任务内容

#### Scenario: 切换实例总览

- **WHEN** 用户从 `oas1` 的总览浏览到 `oas2` 的二级菜单并选择总览
- **THEN** 主视图 SHALL 在浏览期间保留 `oas1` 的总览，并在选择后通过 `/instances/oas2/overview` 显示 `oas2` 的总览

#### Scenario: 直达实例任务

- **WHEN** 用户直接打开或刷新 `/instances/oas2/argsview/daily`
- **THEN** 应用 SHALL 选择 `oas2` 的 `daily` 并在参数主视图显示对应数据

#### Scenario: 返回已访问的实例总览

- **WHEN** 用户在同一会话先调整 `oas1` 的总览筛选，再查看 `oas2` 并返回 `oas1`
- **THEN** 应用 SHALL 恢复 `oas1` 的筛选，`oas2` 的筛选保持独立

#### Scenario: 宽屏同时收起两级菜单

- **WHEN** 用户按下宽屏左上角的菜单按钮
- **THEN** 一级和二级菜单一起收起或展开，当前目的地保持不变

#### Scenario: 中屏从抽屉选择目的地

- **WHEN** 用户打开中屏抽屉并选中二级菜单项
- **THEN** 抽屉关闭，主视区显示对应内容

#### Scenario: 窄屏打开一级菜单与二级菜单

- **WHEN** 用户在窄屏总览 `/instances/oas1/overview` 点底栏右侧，再点设置
- **THEN** 应用先进入 `/menu`，一级菜单左上角不显示返回按钮，然后进入 `/menu/settings`，已选业务目的地保持为总览

#### Scenario: 窄屏从二级菜单返回

- **WHEN** 用户从某个业务目的地进入 `/menu/settings`
- **THEN** 点左上角返回按钮或底栏右侧均回到 `/menu`，点底栏左侧直接回到最近选中的业务目的地

#### Scenario: 菜单路由仅用于窄屏

- **WHEN** 宽屏或中屏请求 `/menu` 或 `/menu/<分组>`，或使用菜单路由时窗口从窄屏切到宽屏或中屏
- **THEN** 应用 SHALL NOT 进入或保留菜单路由

#### Scenario: 窄屏选择目的地后回主视图

- **WHEN** 用户从底栏右侧打开菜单，进入设置的二级菜单并选择外观
- **THEN** 底栏回到左侧主视图并显示外观，再点右侧时打开一级菜单首页
