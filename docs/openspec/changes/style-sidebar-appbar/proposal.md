# Proposal

## Why

宽屏左侧竖排菜单在实例和任务较多时会同时占住一级菜单、二级菜单和主视区，窗口内容显得很拥挤。需要给宽屏增加一种把一级菜单放到顶部 AppBar 内的布局，同时保留原有左侧竖排模式。

宽屏顶部导航和窄屏底部导航都使用液态玻璃胶囊，并与 `liquid_glass_widgets` 示例库的底部胶囊模板保持相同的玻璃、滑动指示器和按压反馈。原来的 AppBar 在宽屏两种模式下都保留：左侧展开/收起按钮和 logo 保留，只去掉 `OASX · XXX` 这类标题文字字段，把顶部一级菜单胶囊放在 logo 右侧，并让其高度和宽度适合固定的 AppBar。

## What Changes

- 宽屏 SHALL 支持两种一级导航布局：**左侧竖排**（默认）与**顶部横排**。左侧竖排保留现有结构；顶部横排把一级菜单放到 AppBar 内，二级菜单和主视区放在下面。
- 宽屏左侧竖排和顶部横排 SHALL 都保留 AppBar；顶部横排保留 AppBar 左侧的展开/收起按钮和 logo，删除 AppBar 中间的 `OASX · XXX` 标题文字字段，并在 logo 右侧放入液态玻璃一级导航胶囊。
- AppBar 高度 MUST 保持老 OASX 的值，不因本次变更新增高度或覆盖默认高度。顶部胶囊 SHALL 使用适合该固定 AppBar 高度的较小高度，并按一级菜单内容取合适宽度，不占满整条横向空间，也不能把 AppBar 撑高；该要求适用于所有平台，不只是 Windows。
- 顶部横排一级菜单 SHALL 按“主页、设置、实例X”排列。**“主页”和“设置”只显示图标，不显示文字**；实例项按实例列表展开并将实例名显示在图标右侧。
- 宽屏左侧竖排 SHALL 保留 AppBar 展开/收起菜单按钮和 logo；主页/实例标签显示在图标下方，设置 SHALL 固定在左下角最后位置。
- 顶部横排 SHALL 使用液态玻璃胶囊和滑动指示器，与窄屏液态玻璃底栏使用同一个库模板；模板效果必须和 `liquid_glass_widgets` 示例库 demo **一模一样**，不得用自制的近似胶囊替代或自行改默认参数。顶部胶囊 SHALL 不占满整条 AppBar，并适配 AppBar 固定高度。
- 顶部横排胶囊 SHALL 支持横向滚动：实例多到超出可视宽度时，向左或向右滑动胶囊，露出左边或右边的实例；始终是单行、单条胶囊。
- 二级菜单卡片 SHALL 保留：宽屏左侧、宽屏顶部和中屏中的二级菜单继续使用 `ThemeSurface` 卡片，不得因顶部导航调整而删除卡片表面。
- 窄屏底栏 SHALL 由普通 `NavigationBar` 改为液态玻璃底部胶囊，并与宽屏顶部胶囊共享同一模板。四个 tab 的顺序为：**主视图 → 空 tab → 空 tab → `/app/menu`**，即 `主视图` 在最左，`/app/menu` 在最右。两个空 tab 可以点击并显示选中态，但不跳转页面、不改变业务路由或当前目的地；空 tab 的图标、名称与未来用途不定义。
- 中屏保持现有抽屉式两级菜单和 AppBar；窄屏除底栏外保持原菜单路由、返回与业务导航。
- 布局架构 SHALL 收敛为「骨架提供路由出口、布局自建壳」：`Layout` 与各宽/中/窄布局只接收路由出口 `mainArea`，AppBar、一级菜单、二级菜单、窄屏底栏由各自布局自行构建；选中状态与页面标题走派生 Provider，导航动作用共享导航入口，不再由 `Skeleton` 构造菜单成品或透传标题、分组 id、回调。`AppUpdateHost`、`StarPromptHost` 留在骨架层包住 `Layout`，不下沉到单个布局。
- 本变更与此前 `skeleton`、`navigator`、`theme` 等文档冲突时，以本次明确的更新为准；旧文档中已实际过时的说明同步修改。

## Capabilities

### New Capabilities

- `wide-navigation-layout`：宽屏左侧竖排与顶部横排两种布局、AppBar 内的顶部液态玻璃胶囊、横向滚动、主页/设置仅图标、保留 AppBar 按钮与 logo、删除标题文字字段以及 AppBar 高度约束。
- `mobile-liquid-glass-bar`：窄屏液态玻璃底部胶囊、四个 tab 的顺序（主视图 → 空 tab → 空 tab → `/app/menu`）、空 tab 不导航和与宽屏共用模板。

### Modified Capabilities

- `app-skeleton`：宽屏一级导航增加顶部横排模式；窄屏底栏改为四个 tab 的液态玻璃胶囊；顶部横排保留 AppBar 并将一级菜单胶囊放入 AppBar。
- `menu-navigation`：一级菜单顺序与图标约束；二级菜单卡片保留；窄屏底栏位置和空 tab 的导航约束。
- `app-theme`：液态玻璃的允许范围从“弹层与窄屏底栏”扩展到宽屏顶部一级导航；AppBar 高度与保留的按钮、logo 及窗口控制不属于本次主题覆盖。

## Impact

- 主要代码位于 `app/lib/ui/skeleton/layout/`、`app/lib/ui/common/navigator/`、`app/lib/ui/common/layout/app_title_bar.dart`，以及窄屏底栏和设置入口；布局架构重构涉及 `app/lib/ui/skeleton/skeleton.dart`、`layout/layout.dart`、三个布局文件和新增的 `layout/menu/`、`layout/submenu/` 目录，以及 `state/` 中的派生状态与共享导航动作。
- 布局架构调整会移除 `Skeleton` 对菜单成品的构造与透传，`Layout` 只接收 `mainArea`；`menuProvider` 仍是菜单数据来源，`navigationProvider` 仍是选中态唯一写入方；不改变业务路由、窄屏 `/app/menu` 路由与页面内容。
- AppBar 在宽屏两种模式都继续使用可定制组件，顶部横排只删除 `OASX · XXX` 文字字段，不把某一套文字、按钮写死进布局，也不修改 AppBar 高度。Windows 与其他平台的窗口拖拽区域和窗口控制按钮仍由窗口层保留。
- 宽屏模式需要跨进入/离开布局保留，并接入“设置 → 外观”的切换入口；若持久化，使用现有设置状态，不新增存储键。
- 项目锁定 `liquid_glass_widgets 1.31.0`（示例目录为 1.16.1）。该版本的 `GlassTabBar.bottom` 没有横向滚动参数，因此顶部横排的滚动需要在不改变库模板外观和交互的前提下处理；顶部胶囊尺寸需适配 AppBar 固定高度与内容宽度，不能使用原先超出 AppBar 的 102dp 高度。
- 二级菜单卡片是现有 `ThemeSurface` 表面，不属于本次布局删改范围；实现和验证都必须保留。
- 需要回归宽屏两种模式、AppBar 展开按钮/logo/标题字段移除、顶部胶囊尺寸与横向滚动、中屏抽屉与二级卡片、窄屏四 tab、空 tab 不导航，以及 AppBar 既有高度。
- 旧 OpenSpec 文档在本变更中同步更新有冲突的行为描述；覆盖清单与实现验证要求见 design。
