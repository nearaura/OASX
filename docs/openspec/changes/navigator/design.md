# 一级菜单与二级菜单设计

## Context

一级菜单选择分组。二级菜单列出该分组的业务目的地。比如「设置」是一级菜单分组，「外观」是可以在主视区打开的业务目的地。

旧版 [`NavCtrl`](../../../../app/lib-bak/controller/ctrl_nav.dart) 共享记录所选的脚本配置和菜单项。沿用这对选择，由 Riverpod 提供给菜单、总览和参数页。

## Goals / Non-Goals

定义两级菜单在各骨架下的路由、选择和返回。骨架如何排布、业务页显示什么以及独立页流程见 [skeleton](../skeleton/design.md)。

## Decisions

### 菜单内容

| 一级菜单 | 二级菜单 | 旧版图标 |
|---|---|---|
| 主页 | 主页、更新器、工具 | `Icons.home_rounded` |
| 每个 OAS 实例 | 总览、任务分组与任务项 | `Icons.play_circle` |
| 设置（一级菜单底部） | 沿用现有设置项 | `Icons.settings` |

先用 `oas1`、`oas2` 两条实例 fixture。两台实例各有自己的任务树，至少有一个同名任务，用于验证菜单和主视图能按实例区分。实例 ID 和任务 ID 用作选择值，显示名称可重复。

### 骨架与路由

| 骨架 | 菜单呈现 | 业务目的地 |
|---|---|---|
| 宽屏 | 两级菜单并排，左上角一起展开或收起 | 浏览两级菜单时保留当前路由，选中具体目的地后切换 |
| 中屏 | 两级菜单共用抽屉，选中目的地后关闭抽屉 | 浏览抽屉时保留当前路由 |
| 窄屏 | 一级菜单为 `/menu`，二级菜单为 `/menu/<分组>` | 浏览期间保留最近的业务目的地，选中后回主视图 |

窄屏从 `/instances/oas1/overview` 打开 `/menu`，点 `oas2` 进入 `/menu/oas2`。此时仍可从底栏左侧回到 `oas1` 的总览。选「总览」后进入 `/instances/oas2/overview`，选任务 `daily` 后进入 `/instances/oas2/argsview/daily`。设置同理，从 `/menu/settings` 选择「外观」后进入 `/settings/appearanceview`。

窄屏一级菜单左上角没有返回按钮。二级菜单左上角回到 `/menu`，底栏右侧也回到 `/menu`。底栏左侧直接回到最近的业务目的地。离开窄屏骨架时退出菜单路由。

没有可恢复的业务目的地时，窄屏菜单的底栏左侧进入 `/homeview`。宽屏和中屏收到菜单地址，或从窄屏菜单切换过来时，回到最近的业务目的地，缺少该位置时进入 `/homeview`。

路径和页面声明沿用 [骨架的路由约定](../skeleton/design.md#21-路由方案auto_route)。两级菜单路径独立于业务路径，菜单跳转沿用按路径导航、可替换时优先替换的约定。菜单和主视区的页面切换沿用 [骨架的页面切换转场](../skeleton/design.md#5-动效与反馈)：替换不增加历史；需要动画的样式下，旧页要保留到进入动画结束，「无」样式和减少动画直接替换。

### 实例路由

| 路径 | 含义 | 参数 |
|---|---|---|
| `/instances/:instanceId/overview` | 实例总览 | `instanceId` |
| `/instances/:instanceId/argsview/:taskId` | 实例的任务参数 | `instanceId`、`taskId` |
| `/menu` | 窄屏一级菜单 | 无 |
| `/menu/:section` | 窄屏二级菜单 | `section`，稳定的菜单分组 ID |

每种主视图只注册一次路径模板。菜单项传完整路径，例如 `router.navigatePath('/instances/oas2/argsview/daily')`，AutoRoute 匹配到同一个 `ArgsView` 并解析两个 ID。路径段按段编码，使用稳定 ID。显示名可重命名，菜单分组 ID 在一级菜单内唯一。新增实例、任务或指向已注册页面的菜单项只更新菜单数据。新增主视图类型才登记路由，各主视图继续在自己的文件中声明路由元数据。

### 状态 API

| API | 职责 |
|---|---|
| `navigationProvider` | 提供 `active` 和 `browsingGroupId`。`active` 包含业务路径、一级和二级菜单 ID，以及适用的 `instanceId`、`taskId` |
| `primaryMenuProvider` | 提供一级菜单分组，实例先用 fixture |
| `secondaryMenuProvider(primaryMenuId)` | 提供该组的二级菜单树。可打开的菜单项提供稳定 `id`、`label` 和完整 `path` |
| `instanceOverviewProvider(instanceId)` | 按实例 ID 提供总览数据和该实例需要恢复的总览状态 |
| `taskArgsProvider((instanceId, taskId))` | 按实例和任务提供参数数据，需保留的编辑草稿也按相同组合区分 |

组件点击时只发起路径跳转。路由层在业务路径匹配后一次更新 `active`，应用内跳转、深链和浏览器前进后退走同一入口。Riverpod 持有业务数据与供组件订阅的选择快照。宽屏和中屏浏览一级菜单时只更新 `browsingGroupId`。窄屏菜单地址也只改变浏览分组，保留上一条 `active.path` 供底栏返回。

### 主视图状态保留

骨架只挂载当前路由的主视图。返回某个主视图时，从对应的 Riverpod provider 恢复需要保留的数据和交互状态，例如总览的筛选项和参数草稿。展开、抽屉等离开后可重置的交互状态留在组件内。

`instanceOverviewProvider` 使用 `family` 按实例键隔离状态。同一 App 会话中，切到 `oas2` 后可保留已加载的 `oas1` 状态，再切回时复用。需要跨页面保留的状态按需 `keepAlive`，普通临时数据采用自动释放。实例删除或登录会话结束时清理对应缓存。刷新后 URL 可恢复实例和任务，内存缓存随 App 会话重新建立。

### 本地树组件

在 [`app/lib/ui/common/navigator/`](../../../../app/lib/ui/common/navigator/) 直接迁入 `treemenu2 0.0.2` 的树与节点源码（上游 [`owlfour/treemenu2`](https://github.com/owlfour/treemenu2)，[GPL-3.0](../../../../LICENSE)）。树组件上报点击，菜单选择交给 Riverpod。后续自研树组件放在同一目录替换。

本地修改（2026-12-06）保留原来的树形渲染和折叠行为，移除发布版资源探测、进程退出和 GetX 翻译调用。节点使用 Flutter 自带的布局组件，调用方传入显示文字。

## Risks / Trade-offs

窄屏 Web 可以通过刷新、链接或历史记录恢复菜单地址。业务地址可以恢复对应的实例和任务。浏览器是否保留上一业务位置取决于本次跳转使用新增还是替换历史记录。

## Open Questions

- 一级菜单的系统返回行为待定。
