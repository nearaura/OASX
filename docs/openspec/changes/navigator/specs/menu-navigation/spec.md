# 两级菜单导航

## Purpose

统一一级菜单和二级菜单的选择、路由和返回行为，让用户在不同骨架下都能回到原来的业务位置。

## ADDED Requirements

主界面业务地址使用 `/app/...`。应用导航入口 SHALL 只接收绝对路径字符串。

### Requirement: 两级菜单导航

一级和二级菜单 SHALL 提供主视图业务目的地的选择。一级菜单 SHALL 显示主页、各 OAS 实例以及固定在底部的设置。主页 SHALL 提供主页、路由层级、OAS 更新、工具、通知测试、通知和组件分组；组件分组 SHALL 包含[子菜单样式展示页](../../../submenu/showcase.md)。每个 OAS 实例 SHALL 提供自己的总览和任务树，设置 SHALL 提供常规、外观、连接和关于。一级菜单的图标和颜色 SHALL 保持现状。宽屏左侧和中屏点击一级菜单分组 SHALL 只切换所展示的二级菜单并保留当前业务目的地，SHALL NOT 自动进入该组首个目的地。宽屏顶部点击一级菜单 SHALL 直接选中该组预先指定的默认二级项并打开对应主视区页面，不等待第二次点击。主页组 SHALL 默认进入 `/app/homeview`，设置组 SHALL 默认进入 `/app/settings/generalview`，每个实例组 SHALL 默认进入 `/app/instances/:instanceId/overview`。默认项 SHALL NOT 依赖二级菜单顺序或上次访问页面；切换 SHALL NOT 替换 `/app` 或让顶部 AppBar 参与主视区转场。二级菜单的详细树、颜色、尺寸、任务定义卡片和设置入口要求见 [submenu 规范](../../../submenu/specs/submenu-navigation/spec.md)。

点击二级菜单有子结点的分支行 SHALL 只切换展开/收起，SHALL NOT 进入首个叶结点或产生路径跳转；点击无子结点的叶结点行 SHALL 进入该叶结点自身的路径。宽屏点击分支行 SHALL 保持当前路由；中屏点击分支行 SHALL 保持抽屉打开，点击叶结点 SHALL 关闭抽屉；窄屏点击分支行 SHALL 保持当前路由，点击带路径的叶结点行或该行的 `>` 进入指示 SHALL 进入并回主视图。分支行 SHALL NOT 显示 `>`；窄屏只有带路径的叶结点行显示 `>`，宽屏和中屏的叶结点 SHALL NOT 显示。分支行内指示和窄屏叶结点 `>` SHALL 都属于整行，按到它们时 SHALL 与按到行其他位置一样处理。

Dart 中一级菜单 SHALL 使用 `menu` / `Menu` 命名，二级菜单 SHALL 使用 `subMenu` / `SubMenu` 命名，例如 `menuProvider` 和 `subMenuProvider`。窄屏一级菜单 SHALL 使用 `/app/menu`，二级菜单 SHALL 使用 `/app/menu/:section`（`:section` 为稳定分组 ID）。两者 SHALL 共用 `/app` 的子栈，菜单路径 SHALL 独立于来源业务路径；窄屏一级菜单选择 SHALL 只进入二级菜单路由并保留最近的业务目的地，SHALL NOT 自动进入该组首个目的地。`/app/menu` 和 `/app/menu/:section` SHALL 仅在窄屏骨架下使用。菜单路由切换期间 SHALL 保留最近选中的一级、二级菜单。OAS 实例总览和任务实例参数 SHALL 分别使用 `/app/instances/:instanceId/overview` 和 `/app/instances/:instanceId/argsview/:taskId`，其中 `taskId` SHALL 为任务实例的稳定 ID。导航控制器 SHALL 根据目标业务路径和路由元数据一次写入对应的 OAS 实例、任务实例与菜单选择。

#### Scenario: OAS 实例使用自己的二级菜单和主视图内容

- **WHEN** 用户浏览另一 OAS 实例的二级菜单并选择与当前 OAS 实例同名的任务实例
- **THEN** 应用 SHALL 在选择后同时更新 OAS 实例和任务实例选择，并在 `/app/instances/:instanceId/argsview/:taskId` 显示新 OAS 实例的该任务实例内容

#### Scenario: 宽屏左侧点击一级菜单只切换子菜单

- **WHEN** 用户在宽屏打开 `oas1` 的任务实例参数，然后点击左侧的一级菜单 `oas2`
- **THEN** 二级菜单切换到 `oas2`，主视图 SHALL 保持 `/app/instances/oas1/argsview/:taskId`，SHALL NOT 自动进入 `/app/instances/oas2/overview`

#### Scenario: 宽屏浏览二级菜单保留当前目的地

- **WHEN** 用户已在 `oas2` 的总览，展开任务分组但尚未选择任务实例
- **THEN** 主视图 SHALL 保持 `oas2` 的总览，选择任务实例 `daily` 后才进入对应参数页

#### Scenario: 宽屏点击子菜单分支行只展开

- **WHEN** 用户在宽屏 `/app/homeview` 点击二级菜单「组件」分支行
- **THEN** 「组件」分支 SHALL 切换展开/收起，主视图 SHALL 保持 `/app/homeview`，SHALL NOT 进入 `/app/componentbasicsview` 或选中「基础组件」

#### Scenario: 宽屏点击分支行内指示只展开

- **WHEN** 用户在宽屏 `/app/homeview` 点击「组件」分支行内的展开/收起指示
- **THEN** 「组件」分支 SHALL 只切换展开/收起，主视图 SHALL 保持 `/app/homeview`，SHALL NOT 进入 `/app/componentbasicsview`

#### Scenario: 宽屏点击子菜单叶结点进入

- **WHEN** 用户在宽屏 `/app/homeview` 展开「组件」分支后点击无子结点的「基础组件」叶结点行
- **THEN** 应用 SHALL 进入 `/app/componentbasicsview` 并选中「基础组件」

#### Scenario: 中屏点击一级菜单只切换子菜单

- **WHEN** 用户打开中屏抽屉并点击一级菜单「设置」
- **THEN** 二级菜单切换到设置，抽屉保持打开，主视图 SHALL 保持原业务目的地，SHALL NOT 自动进入 `/app/settings/generalview`

#### Scenario: 中屏从抽屉选择目的地

- **WHEN** 用户在中屏抽屉中选中二级菜单叶结点
- **THEN** 抽屉关闭，主视区显示对应内容

#### Scenario: 中屏点击子菜单分支只展开

- **WHEN** 用户在中屏抽屉中点击「组件」分支行
- **THEN** 「组件」分支 SHALL 切换展开/收起，抽屉 SHALL 保持打开，主视图和路由 SHALL 保持不变，SHALL NOT 进入 `/app/componentbasicsview`

#### Scenario: 中屏点击子菜单叶结点

- **WHEN** 用户在中屏抽屉中展开「组件」后点击「基础组件」叶结点行
- **THEN** 抽屉 SHALL 关闭，应用 SHALL 进入 `/app/componentbasicsview`

#### Scenario: 直达任务实例

- **WHEN** 用户直接打开或刷新 `/app/instances/oas2/argsview/daily`
- **THEN** 应用 SHALL 选择 `oas2` 的任务实例 `daily` 并在参数主视图显示对应数据

#### Scenario: 返回已访问的 OAS 实例总览

- **WHEN** 用户在同一会话先调整 `oas1` 的总览筛选，再查看 `oas2` 并返回 `oas1`
- **THEN** 应用 SHALL 恢复 `oas1` 的筛选，`oas2` 的筛选保持独立

#### Scenario: 宽屏同时收起两级菜单

- **WHEN** 用户按下宽屏左上角的菜单按钮
- **THEN** 一级和二级菜单一起收起或展开，当前目的地保持不变

#### Scenario: 窄屏打开一级菜单与二级菜单

- **WHEN** 用户在窄屏总览 `/app/instances/oas1/overview` 点底栏右侧，再点设置
- **THEN** 应用先进入 `/app/menu`，一级菜单左上角不显示返回按钮，然后进入 `/app/menu/settings`，已选业务目的地保持为总览，且不自动进入 `/app/settings/generalview`

#### Scenario: 窄屏点击子菜单分支不跳转

- **WHEN** 用户在窄屏 `/app/menu/home` 点击二级菜单「组件」分支行或行内展开/收起指示
- **THEN** 「组件」分支只展开或收起，路由 SHALL 保持 `/app/menu/home`，SHALL NOT 进入 `/app/componentbasicsview`；该分支行 SHALL NOT 显示 `>`

#### Scenario: 窄屏从二级菜单返回

- **WHEN** 用户从某个业务目的地进入 `/app/menu/settings`
- **THEN** 点左上角返回按钮或底栏右侧均回到 `/app/menu`，点底栏左侧直接回到最近选中的业务目的地

#### Scenario: 菜单路由仅用于窄屏

- **WHEN** 宽屏或中屏请求 `/app/menu` 或 `/app/menu/:section`，或使用菜单路由时窗口从窄屏切到宽屏或中屏
- **THEN** 应用 SHALL NOT 进入或保留菜单路由

#### Scenario: 窄屏选择目的地后回主视图

- **WHEN** 用户从底栏右侧打开菜单，进入设置的二级菜单并选择外观
- **THEN** 底栏回到左侧主视图并显示外观，再点右侧时打开一级菜单首页

### Requirement: 页面路由由全局导航状态驱动

应用 SHALL 使用一份应用级、仅在会话内存中存在的导航状态，SHALL NOT 写入 `store/` 或持久化。菜单、按钮、启动、通知、深链、系统返回及浏览器前进/返回 SHALL 先通过统一控制器更新该状态，再由路由适配层同步页面；同步引发的路由通知 SHALL NOT 反写此次导航。仅浏览分组 SHALL NOT 触发页面跳转。

控制器和适配层的目标地址 SHALL 是以单个 `/` 开头的 App 绝对路径字符串。只有适配层 SHALL 调用 `auto_route` 的页面跳转 API，且 SHALL 只用以 `Path` 结尾的 API，SHALL NOT 裁剪路径前缀或传生成的路由对象。返回 SHALL 先计算状态中的目标绝对路径。该约束不覆盖路由声明、局部弹层（含全屏壁纸预览和编辑）或适配层的转场旧页清理。架构守卫或 Lint SHALL 检测绕开适配层和使用非 `Path` 页面跳转 API 的调用；测试 SHALL 覆盖动态路径校验和从状态到路由栈的单向同步。

启动页挂载后根栈 SHALL 始终只有一条记录，跨根切换和转场也不例外。`/app` 的子栈 SHALL 支持需要返回的多条历史。运行中收到有效通知目标时 SHALL 保留当前子页供返回，目标已是当前页时 SHALL NOT 重复入栈；冷启动 SHALL 在启动和进入条件满足后直接打开有效目标，不先垫主页。无效目标 SHALL NOT 绕过登录或引导。

#### Scenario: 顶部切换只更新一次导航状态

- **WHEN** 用户在宽屏顶部从 `/app/homeview` 切换到设置
- **THEN** 一次状态更新 SHALL 同时选中设置和其「常规」二级项，并将主视区切换到 `/app/settings/generalview`；同步后的路由通知 SHALL NOT 再写一次导航状态，根栈 SHALL 保持 `[/app]`，AppBar SHALL NOT 被重新挂载或参与页面转场

#### Scenario: 窄屏子栈保留一级菜单以便返回

- **WHEN** 用户从 `/app/menu` 进入 `/app/menu/settings` 再返回
- **THEN** 根栈 SHALL 始终为 `[/app]`，实际子栈 SHALL 随导航状态从 `[/app/menu, /app/menu/settings]` 回到 `[/app/menu]`

#### Scenario: 拒绝非绝对路径

- **WHEN** 导航入口收到 `menu/settings` 或 `//example.com/settings`
- **THEN** 应用 SHALL 拒绝请求，状态和路由栈 SHALL 保持不变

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

- **WHEN** 用户在窄屏 `/app/menu/home` 展开「组件」分支，离开二级菜单页后再次进入 `/app/menu/home`
- **THEN** 「组件」分支 SHALL 保持展开

#### Scenario: 点击叶结点不自动展开分支

- **WHEN** 用户直接打开已选中的任务实例叶结点 `/app/instances/oas1/argsview/restart`，而「任务」分支此前处于收起状态
- **THEN** 「任务」分支 SHALL 保持收起，SHALL NOT 因为该叶结点被选中而自动展开
