# 两级菜单导航

## Purpose

统一一级菜单和二级菜单的选择、路由和返回行为，让用户在不同骨架下都能回到原来的业务位置。

## ADDED Requirements

### Requirement: 两级菜单导航

一级和二级菜单 SHALL 提供主视图业务目的地的选择。一级菜单 SHALL 显示主页、各 OAS 实例以及固定在底部的设置。主页 SHALL 提供主页、OAS 更新、工具、通知测试、通知和组件分组；组件分组 SHALL 包含[子菜单样式展示页](../../../submenu/showcase.md)。每个 OAS 实例 SHALL 提供自己的总览和任务树，设置 SHALL 提供常规、外观、连接和关于。一级菜单的图标、颜色和点击行为 SHALL 保持现状：宽屏和中屏点击一级菜单分组 SHALL 只切换所展示的二级菜单并保留当前业务目的地，SHALL NOT 自动进入该组首个目的地。二级菜单的详细树、颜色、尺寸、任务定义卡片和设置入口要求见 [submenu 规范](../../../submenu/specs/submenu-navigation/spec.md)。

点击二级菜单有子结点的分支行 SHALL 只切换展开/收起，SHALL NOT 进入首个叶结点或产生路径跳转；点击无子结点的叶结点行 SHALL 进入该叶结点自身的路径。宽屏点击分支行 SHALL 保持当前路由；中屏点击分支行 SHALL 保持抽屉打开，点击叶结点 SHALL 关闭抽屉；窄屏点击分支行 SHALL 保持当前路由，点击带路径的叶结点行或该行的 `>` 进入指示 SHALL 进入并回主视图。分支行 SHALL NOT 显示 `>`；窄屏只有带路径的叶结点行显示 `>`，宽屏和中屏的叶结点 SHALL NOT 显示。分支行内指示和窄屏叶结点 `>` SHALL 都属于整行，按到它们时 SHALL 与按到行其他位置一样处理。

窄屏一级菜单 SHALL 使用 `/menu`，二级菜单 SHALL 使用 `/menu/<分组>`，菜单路径 SHALL 独立于来源业务路径；窄屏一级菜单选择 SHALL 只进入二级菜单路由并保留最近的业务目的地，SHALL NOT 自动进入该组首个目的地。`/menu` 和 `/menu/<分组>` SHALL 仅在窄屏骨架下使用。菜单路由切换期间 SHALL 保留最近选中的一级、二级菜单。OAS 实例总览和任务实例参数 SHALL 分别使用 `/instances/:instanceId/overview` 和 `/instances/:instanceId/argsview/:taskId`，其中 `taskId` SHALL 为任务实例的稳定 ID。业务路由匹配后 SHALL 将对应的 OAS 实例、任务实例与菜单选择同步到共享状态。

#### Scenario: OAS 实例使用自己的二级菜单和主视图内容

- **WHEN** 用户浏览另一 OAS 实例的二级菜单并选择与当前 OAS 实例同名的任务实例
- **THEN** 应用 SHALL 在选择后同时更新 OAS 实例和任务实例选择，并在 `/instances/:instanceId/argsview/:taskId` 显示新 OAS 实例的该任务实例内容

#### Scenario: 宽屏点击一级菜单只切换子菜单

- **WHEN** 用户在宽屏打开 `oas1` 的任务实例参数，然后点击一级菜单 `oas2`
- **THEN** 二级菜单切换到 `oas2`，主视图 SHALL 保持 `/instances/oas1/argsview/:taskId`，SHALL NOT 自动进入 `/instances/oas2/overview`

#### Scenario: 宽屏浏览二级菜单保留当前目的地

- **WHEN** 用户已在 `oas2` 的总览，展开任务分组但尚未选择任务实例
- **THEN** 主视图 SHALL 保持 `oas2` 的总览，选择任务实例 `daily` 后才进入对应参数页

#### Scenario: 宽屏点击子菜单分支行只展开

- **WHEN** 用户在宽屏 `/homeview` 点击二级菜单「组件」分支行
- **THEN** 「组件」分支 SHALL 切换展开/收起，主视图 SHALL 保持 `/homeview`，SHALL NOT 进入 `/componentbasicsview` 或选中「基础组件」

#### Scenario: 宽屏点击分支行内指示只展开

- **WHEN** 用户在宽屏 `/homeview` 点击「组件」分支行内的展开/收起指示
- **THEN** 「组件」分支 SHALL 只切换展开/收起，主视图 SHALL 保持 `/homeview`，SHALL NOT 进入 `/componentbasicsview`

#### Scenario: 宽屏点击子菜单叶结点进入

- **WHEN** 用户在宽屏 `/homeview` 展开「组件」分支后点击无子结点的「基础组件」叶结点行
- **THEN** 应用 SHALL 进入 `/componentbasicsview` 并选中「基础组件」

#### Scenario: 中屏点击一级菜单只切换子菜单

- **WHEN** 用户打开中屏抽屉并点击一级菜单「设置」
- **THEN** 二级菜单切换到设置，抽屉保持打开，主视图 SHALL 保持原业务目的地，SHALL NOT 自动进入 `/settings/generalview`

#### Scenario: 中屏从抽屉选择目的地

- **WHEN** 用户在中屏抽屉中选中二级菜单叶结点
- **THEN** 抽屉关闭，主视区显示对应内容

#### Scenario: 中屏点击子菜单分支只展开

- **WHEN** 用户在中屏抽屉中点击「组件」分支行
- **THEN** 「组件」分支 SHALL 切换展开/收起，抽屉 SHALL 保持打开，主视图和路由 SHALL 保持不变，SHALL NOT 进入 `/componentbasicsview`

#### Scenario: 中屏点击子菜单叶结点

- **WHEN** 用户在中屏抽屉中展开「组件」后点击「基础组件」叶结点行
- **THEN** 抽屉 SHALL 关闭，应用 SHALL 进入 `/componentbasicsview`

#### Scenario: 直达任务实例

- **WHEN** 用户直接打开或刷新 `/instances/oas2/argsview/daily`
- **THEN** 应用 SHALL 选择 `oas2` 的任务实例 `daily` 并在参数主视图显示对应数据

#### Scenario: 返回已访问的 OAS 实例总览

- **WHEN** 用户在同一会话先调整 `oas1` 的总览筛选，再查看 `oas2` 并返回 `oas1`
- **THEN** 应用 SHALL 恢复 `oas1` 的筛选，`oas2` 的筛选保持独立

#### Scenario: 宽屏同时收起两级菜单

- **WHEN** 用户按下宽屏左上角的菜单按钮
- **THEN** 一级和二级菜单一起收起或展开，当前目的地保持不变

#### Scenario: 窄屏打开一级菜单与二级菜单

- **WHEN** 用户在窄屏总览 `/instances/oas1/overview` 点底栏右侧，再点设置
- **THEN** 应用先进入 `/menu`，一级菜单左上角不显示返回按钮，然后进入 `/menu/settings`，已选业务目的地保持为总览，且不自动进入 `/settings/generalview`

#### Scenario: 窄屏点击子菜单分支不跳转

- **WHEN** 用户在窄屏 `/menu` 点击二级菜单「组件」分支行或行内展开/收起指示
- **THEN** 「组件」分支只展开或收起，路由 SHALL 保持 `/menu`，SHALL NOT 进入 `/componentbasicsview`；该分支行 SHALL NOT 显示 `>`

#### Scenario: 窄屏从二级菜单返回

- **WHEN** 用户从某个业务目的地进入 `/menu/settings`
- **THEN** 点左上角返回按钮或底栏右侧均回到 `/menu`，点底栏左侧直接回到最近选中的业务目的地

#### Scenario: 菜单路由仅用于窄屏

- **WHEN** 宽屏或中屏请求 `/menu` 或 `/menu/<分组>`，或使用菜单路由时窗口从窄屏切到宽屏或中屏
- **THEN** 应用 SHALL NOT 进入或保留菜单路由

#### Scenario: 窄屏选择目的地后回主视图

- **WHEN** 用户从底栏右侧打开菜单，进入设置的二级菜单并选择外观
- **THEN** 底栏回到左侧主视图并显示外观，再点右侧时打开一级菜单首页

### Requirement: 子菜单域契约

二级菜单 SHALL 由独立的 [submenu 规范](../../../submenu/specs/submenu-navigation/spec.md) 定义。navigator SHALL 只消费子菜单公开入口，SHALL NOT 重复定义子菜单渲染、颜色、尺寸、设备状态或外观设置规则。

### Requirement: 子菜单分支展开状态保留

同一 App 会话内，二级菜单分支的展开/收起状态 SHALL 按一级菜单分组保留。用户切换一级菜单分组、进入其他业务页后返回，或窄屏离开并重新进入同一分组的二级菜单页时，每个分支 SHALL 保持用户最后一次手动展开/收起的结果。用户手动展开和手动收起 SHALL 都记录；返回时 SHALL NOT 因为分支内仍有选中的叶结点而自动展开。只有用户点击或按到有子结点的分支行时才 SHALL 展开该分支或收起该分支并更新状态；点击分支行内的展开/收起指示 SHALL 同样只切换并更新状态。点击叶结点、普通业务页跳转和一级菜单切换 SHALL NOT 改变展开状态，叶结点导航 SHALL NOT 自动展开任何分支。刷新或重启 App 后不要求恢复。

#### Scenario: 切换一级菜单后返回保留展开状态

- **WHEN** 用户在主页展开「组件」分支，切到设置后再切回主页
- **THEN** 「组件」分支 SHALL 保持展开

#### Scenario: 手动收起的分支返回后仍收起

- **WHEN** 用户在主页手动收起「组件」分支（即使其子结点仍有选中的目的地），切到实例再切回主页
- **THEN** 「组件」分支 SHALL 保持收起，SHALL NOT 自动展开

#### Scenario: 窄屏重新进入同一分组保留展开状态

- **WHEN** 用户在窄屏 `/menu/home` 展开「组件」分支，离开二级菜单页后再次进入 `/menu/home`
- **THEN** 「组件」分支 SHALL 保持展开

#### Scenario: 点击叶结点不自动展开分支

- **WHEN** 用户直接打开已选中的任务实例叶结点 `/instances/oas1/argsview/restart`，而「任务」分支此前处于收起状态
- **THEN** 「任务」分支 SHALL 保持收起，SHALL NOT 因为该叶结点被选中而自动展开
