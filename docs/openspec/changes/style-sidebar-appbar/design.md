# Design

> 左上角开合入口按 [动态 Logo 规范](../animated-logo/specs/animated-logo/spec.md) 执行。原展开或收起按钮的位置由一枚双态 Logo 承接。宽屏顶部横排 Logo 到首项的净距与相邻导航项一致。下文记载当前布局方案的演进。

## Context

宽屏当前由 `WideLayout` 在左侧并排渲染两级菜单：`Menu` 的 `compact` 输出 72dp 的 `NavigationRail`，`MenuColumns` 再并排放 `ThemeSurface` 中的二级树。`WideLayout`、`MediumLayout`、`NarrowLayout` 和 `IndependentLayout` 都通过 `AppTitleBar` 显示顶部栏；`AppTitleBar` 接收调用方传入的 `title`、`leading`、`actions`，并在 Windows 下使用 50dp 的自绘标题栏，其他平台使用 `AppBar`。窄屏当前由 `NarrowLayout` 使用 `LiquidSurface.bottomBar` 包裹 Flutter `NavigationBar`，只有“主视图”和“菜单”两个 tab。中屏 `MediumLayout` 用抽屉装两级菜单。

本次只调整导航布局、胶囊材质和与之冲突的文档说明，不改二级菜单树、业务页面、路由历史语义和主题字体系统。真实依赖的 `liquid_glass_widgets` 1.31.0 与示例目录 1.16.1 的 API 差异、截图和当前实现依据已核实记录在本节；它们不替代用户提出的目标视觉。

## 已确认的约束

- 宽屏保留左侧竖排为默认模式，新增顶部横排模式。
- **宽屏左侧竖排和顶部横排都保留 AppBar。** AppBar 左侧的展开/收起按钮和 logo SHALL 保持；顶部横排不再显示应用原先的 `OASX · 首页`、`OASX · 外观` 这类文字字段。AppBar 的高度不因模式切换改变。
- AppBar 的返回、工具、动作仍由调用方按需传入，不得写死为某一组固定内容。顶部横排的新结构是：保留展开/收起按钮和 logo，移除中间的 `OASX · XXX` 文字区，在 logo 右侧放入横向一级菜单液态玻璃胶囊；胶囊不占用整条横向剩余空间，而是按自身内容取合适宽度和高度。
- **AppBar 高度必须与老 OASX 一致，禁止修改。** 现有 `AppTitleBar` 在 Windows 为 `50dp`，其他平台使用各自既有 `toolbarHeight`；本次不修改这些高度，也不因宽屏模式切换覆盖高度。顶部胶囊必须在 AppBar 高度内放置，并采用适合该固定高度的较小胶囊高度和宽度，不能沿用原先 102dp 的大胶囊高度，也不能撑满整条 AppBar。
- 顶部横排的一级菜单顺序为“主页、设置、实例X”；其中“主页”和“设置”只显示图标，不显示文字。实例项显示实例名，实例名位于图标右侧。顶部胶囊不横向铺满 AppBar；实例较多时仍在胶囊内部横向滚动，始终单行、单条胶囊。
- 宽屏左侧竖排保留原有 AppBar 的展开/收起按钮与 logo；主页和实例标签显示在图标下方，设置固定显示在左下角最后位置。
- 实例很多时，顶部胶囊内横向滚动，一直向左或向右滑可以露出左边或右边的实例；始终是单行、单条胶囊。
- 窄屏底栏使用液态玻璃底部胶囊，四个等宽 tab 的顺序固定为：**主视图 → 空 tab → 空 tab → `/app/menu`**。空 tab 可以选中并显示选中态，但不跳转业务路由；`/app/menu` 是最右侧入口。
- 宽屏顶部胶囊和窄屏底栏使用 `liquid_glass_widgets` 的**同一个胶囊模板**，玻璃、圆角、间距、图标与标签、滑动指示器、按压和切换动效必须与库示例库的 demo **一模一样**，不允许自制近似实现或自行改默认参数。例外：宽屏顶部只保留选中项的玻璃指示器，不绘制轨道玻璃和阴影（见“胶囊滚动实现”）。
- 中屏保持现有抽屉式菜单与 AppBar，抽屉底部保留设置项，二级菜单恢复 `ThemeSurface` 卡片并贴住抽屉底部（不留额外底边距）；窄屏除底栏外保持原菜单路由、返回与业务导航。
- 与旧 OpenSpec 文档冲突时，以本轮更新为准；旧文档中已经过时的描述要同步修改，不能只留下新变更文档。

## 对话中确认的要点（最新一轮覆盖前文）

- 宽屏左侧竖排和顶部横排都保留 AppBar；顶部横排保留左侧展开/收起按钮和 logo，删除 AppBar 中间的 `OASX · 首页`、`OASX · 外观` 等文字字段，在 logo 右侧放置横向一级菜单胶囊。
- AppBar 高度必须与老 OASX 一致，禁止修改；不得因宽屏布局模式切换而改变。顶部胶囊使用适合 AppBar 固定高度的较小高度和按内容决定的宽度，不占满整条横向空间，不只是 Windows 的规则。
- 宽屏顶部横排一级菜单顺序为“主页、设置、实例X”；其中“主页”和“设置”只显示图标、不显示文字，实例项显示实例名且实例名位于图标右侧。
- 宽屏左侧竖排保留 AppBar 展开/收起按钮和 logo；主页与实例标签位于图标下方，设置固定位于左下角最后。
- 子菜单的 `ThemeSurface` 卡片不能去掉；宽屏、中屏两种布局中的二级菜单都要保留卡片表面。
- 窄屏底部四个 tab 从左到右固定为：主视图 → 空 tab → 空 tab → `/app/menu`；空 tab 不导航，`/app/menu` 位于最右侧。
- 与旧文档冲突时以本次对话为准；旧 OpenSpec 文档已同步更新，不能再只留下新变更文档。

- 宽屏左侧菜单信息太密集；希望一级菜单改为顶部横排，但左侧竖排仍保留为一种模式。
- 宽屏顶部横排保留原来的 AppBar，而不是新增一层独立于 AppBar 的窗口结构；展开/收起按钮和 logo 保持在 AppBar 左侧，一级菜单胶囊放在 logo 右侧。
- AppBar 中间的 `OASX · XXX` 文字字段删除；不再把标题固定写成 `OASX / OAS1 / 总览`，也不保留该字段的占位区域。
- 不能改动 AppBar 高度，必须和老的 OASX 一致；胶囊只能在这条固定高度的 AppBar 内部适配，不能把 AppBar 撑高。
- “主页”和“设置”只显示图标，不显示文字。
- 宽屏顶部胶囊和窄屏底部胶囊与库的模板必须一模一样；两者必须是同一效果，只是位置和 tab 数量不同。
- 窄屏底栏四个 tab 的位置为：主视图、空 tab、空 tab、`/app/menu`。
- 中屏和窄屏的原有布局保留，窄屏只改底栏。

## 宽屏布局模式

### 模式与状态

宽屏模式放在 `Layout` 之上的骨架状态中，由设置状态或独立的 UI 偏好 Provider 持有；模式值建议定义为 `WideMenuPlacement`（`left` / `top`），默认值为 `left`。切换模式下不改变当前业务目的地、当前实例、二级菜单选择和未提交草稿。窗口从宽屏切到中屏或窄屏时，不把顶部横排应用到中屏、窄屏；回到宽屏后保留原来的宽屏模式偏好。

切换入口放在“设置 → 外观”的布局位置，使用与既有设置页一致的分段或选项控件，不新增独立设置页面。如果设置状态当前没有可直接复用的消费者，可先把模式保存在 `settingsProvider` 同一持久化记录中，不增加另一份存储键。

### 顶部横排结构

宽屏顶部横排继续使用 `AppTitleBar` 所在的同一 AppBar 结构，不新增一条独立的顶部栏。结构从左到右是：

1. 展开/收起菜单按钮，沿用原有行为。
2. logo。
3. 液态玻璃一级导航胶囊，只放一级菜单项。
4. AppBar 剩余空白和窗口拖拽区；Windows 的窗口控制按钮继续由窗口层提供。

原 AppBar 中间显示 `OASX · 首页`、`OASX · 外观` 等文字字段的标题区不再显示，也不占位；不是把这段文字隐藏成空 Text 后仍保留原来的布局空间。菜单切换不再更新 AppBar 标题字段。Windows 的窗口拖拽与最小化/最大化/关闭按钮继续保留，不属于一级菜单内容。AppBar 高度在所有平台保持既有值；顶部胶囊放在这条固定高度 AppBar 内部，采用适合该高度的较小胶囊高度，宽度按一级菜单内容取合适宽度，不铺满整条顶部。

顶部横排只把一级菜单移到 AppBar 中。二级菜单和主视区仍位于 AppBar 下方：二级菜单保留 `ThemeSurface` 卡片，主视区在其右侧并紧贴卡片（卡片右侧不留额外间距，与竖排布局一致），二级菜单的宽度不再沿用左侧 72dp 一级菜单加 254dp 二级菜单的旧占位。原两级菜单收起按钮在顶部横排中仍然保留并沿用原有操作语义。

### AppBar 可定制与高度

`AppTitleBar` 是可定制组件：`leading`、`actions`、`toolbarHeight` 等仍由调用方提供。本次变更对顶部横排 AppBar 的契约如下：

- 宽屏左侧竖排和顶部横排都显示 `AppTitleBar`；不同的是顶部横排用一级菜单胶囊替换中间的 `OASX · XXX` 标题文字区域。
- 保留展开/收起按钮、logo、窗口拖拽区和其他平台窗口控制；`OASX · XXX` 标题字段不再显示，调用方仍可传入其他 `actions`。
- 不修改 `AppTitleBar` 的默认高度，也不因宽屏模式切换覆盖高度；Windows 自绘标题栏保持 50dp，其他平台保持既有 `toolbarHeight`。
- 顶部胶囊的高度必须小于或适配 AppBar 内部高度，胶囊宽度按菜单内容伸缩，不能撑满整条 AppBar，也不能使用原先超出 AppBar 高度的 102dp 高度。
- 这些规则适用于所有平台，不仅 Windows；其他平台的既有标题栏行为与高度不变。

### 一级菜单顺序与图标

`menuProvider` 统一提供“主页、实例、设置（pinned）”的数据，宽屏顶部横排渲染为“主页、设置、实例X”，宽屏左侧竖排渲染为主页、实例和左下角设置；中屏与窄屏保留各自原顺序。实现方式是在菜单数据中标出 pinned 与布局中按方向排序，不在业务布局中复制菜单数据。

宽屏顶部横排的一级 tab 由菜单数据生成：

- `主页`：只显示图标，不显示文字标签。
- `设置`：只显示图标，不显示文字标签。
- 实例项：按实例列表显示，实例名位于对应图标右侧。

“主页”和“设置”不显示文字是顶部横排胶囊的明确约束；不能因为窄屏菜单页或其他模式仍需要文字，就把文字带入顶部胶囊。列表数据仍提供名称，由顶部横排布局只取图标。

### 胶囊滚动实现

项目实际依赖是 pub 上的 `liquid_glass_widgets 1.31.0`。`GlassTabBar.bottom` 的 tab 行等分且指示器宽度由 `itemCount` 推出，没有 `isScrollable` 或“按内容定宽”的公开参数（`scrollController` 不控制 tab 行的横向滚动），无法做出“每项宽度随内容变化、指示器覆盖选中项”的顶部横排。顶部横排的目标效果必须以库 `GlassTabBar.bottom` 为基准，**复用库的既有实现并做最小定制**，不得用自建近似实现替代。

要求与约束：

- 顶部横排的视觉与手感必须与库 `GlassTabBar.bottom` 一致：玻璃材质、圆角、间距、图标与标签样式、选中指示器的玻璃镜头（白边/高光/折射）、弹簧、jelly 挤压与拉伸、拖动跟手与松手选中、按压回馈、发光、溢出滚动等，都以库的默认实现和默认参数为基线；不要自行改玻璃/动效默认参数，不要用“玻璃指示器 + 简单弹簧”拼一套近似。
- 只允许为满足“每项按内容定宽 + 指示器覆盖选中项 + 可横向滚动”做必要的最小定制；库的其余行为、默认值、交互语义保持不变。
- 宽屏顶部只保留选中项的玻璃指示器，不画整条胶囊玻璃背景；不出现整条胶囊玻璃背景卡片，也不用额外的固定 `GlassSurface` 底。
- 每项宽度：主页/设置只有图标（较窄）；实例项显示胶囊图标 + 实例名（名称越长越宽）；宽度按内容确定并在选中切换时不抖动、不溢出。选中项指示器覆盖该项完整宽度（短项只包图标，长项包图标+名称），静止与移动时都如此。
- 标签字体与 AppBar 语境一致（继承当前 `DefaultTextStyle` 的字体族），只覆盖字号、字色和选中/未选中字重；tab 内容在 tab 框与 bar 高度内居中。
- 顺序固定为 主页 → 设置 → 实例X；高度保持 50（bar 42 + 上下各 4）、水平内边距 12，不撑高 AppBar。
- 项数超出可用宽度时横向滚动；初始选中项应可见；用户主动滑动后不强行跳回选中项；窗口尺寸变化时保留滚动位置并重算可滚动范围。
- 不要做的事：不改 AppBar 高度与既有结构；不加整条玻璃背景；不给主页/设置加文字；不自行调整库的玻璃/动效默认参数；不用自建近似实现替换库的既有交互与动效。

宽屏顶部的 `TopGlassTabStrip` 只移植 1.31.0 中 `TabBarBottomLayout`、`BottomBarTabItem`、`TabIndicator`、`TabDragGestureMixin` 和 `LensContentWarp` 用到的分支，以及原版玻璃托盘所用的 `LiquidStretch` 无锚点分支。源码旁保留上游 MIT 许可；不 fork 整库、不改依赖、不把底部安全区、按钮和 PlatformView 路径带进顶部。仍直接使用库的 `AnimatedGlassIndicator`、`JellyClipper`、弹簧、`IndicatorJellyBuilder`、`GlassGlow`、主题解析和折射 shader。

- 一组内容宽度和物理偏移共同驱动 tab 布局、点击命中、拖动定位、镜头和前后景遮罩。取两种字重中更大的测量宽度，避免切换时重新排版；拖动弹簧按物理中心运动，镜头宽度在相邻项之间插值。
- 无溢出时用原版的按下选中和横向拖选；有溢出时，从选中镜头按下才认作拖选，其它项的横拖交给滚动视口，点击在松手确认。只有首次挂载定位初始选中项，之后由滚动视口维持偏移并随尺寸更新范围。
- 不绘制底层托盘，但保留原版按压、边缘回弹、发光和两层折射的顺序。顶部镜头常驻是需求特例：原版的 lift 仍驱动膨胀、前景放大、遮罩和内容折射；只有镜头的可见性不随 lift 归零。窄屏继续直接用 `GlassTabBar.bottom`。
- 顶部贴着窗口上沿，拖动中的 lift、jelly 和按压形变叠加后，镜头会超过 50 dp 的绘制范围。按每帧的按压缩放和位移计算镜头纵向空间，仅约束会越界的镜头几何；玻璃、前后景遮罩和内容折射共用约束后的几何。保留横向动效、原版弹簧和未越界的膨胀，不改变 AppBar 高度。高级档的内容折射纹理也使用同一纵向绘制范围，不沿用底栏固定的上下采样余量；否则 Impeller 在窗口上沿裁切输入，前景像素与镜头坐标会错位。

## 窄屏液态玻璃底栏

### 组件与视觉

窄屏底栏使用 `liquid_glass_widgets` 的 `GlassTabBar.bottom`，参考：

- [glass_tab_bar_bottom_demo.dart](D:/Project/glass/liquid_glass_widgets/example/lib/demos/glass_tab_bar_bottom_demo.dart)
- [main.dart](D:/Project/glass/liquid_glass_widgets/example/lib/main.dart#L140-L200)

目标是 demo 的底部悬浮液态玻璃胶囊、图标加文字、选中胶囊指示器、按压与切换的物理感，**要求与库 demo 一模一样**，以 demo 的模板和默认玻璃参数作为验收基线，不自行改成“近似”效果。宽屏顶部胶囊与窄屏底栏使用同一液态玻璃胶囊模板：视觉、玻璃、弹簧、按压、指示器动效和交互反馈必须完全一致，不能一边用库模板、一边自制近似实现。demo 的 `extraButton`、右侧菜单按钮和 demo 自身的 tab 内容不引入窄屏底栏。

### 四个 tab 的位置

窄屏底栏固定四个等宽 tab，顺序为：

1. `主视图`：原有行为，回到最近主视图业务目的地。
2. 空 tab。
3. 空 tab。
4. `/app/menu`：原有菜单入口，进入窄屏一级菜单路由 `/app/menu`。

空 tab 是稳定存在的 tab 项，可被点击并显示选中态。点击空 tab 不改变当前业务页、不改路由、不改当前实例/任务。由于 `GlassTabBar.bottom` 的选中索引本身是导航状态，需要区分“底栏视觉选中索引”和“业务路由”；空 tab 选中时只改变底栏视觉，不跳转。实现时不能把空 tab 的选中索引直接喂给依赖索引的路由跳转逻辑。

空 tab 当前不定义图标、文字和最终用途。排版上仍按四个等宽位置占位，暂不隐藏；如果后续觉得空位占空间，再讨论默认隐藏空 tab 的独立小变更。

### 菜单页、二级菜单与返回

底栏变材质和 tab 顺序不改变窄屏菜单路由。`/app/menu`、`/app/menu/<分组>` 的进入、返回按钮和“返回最近业务目的地”沿用现有 `NarrowLayout` / `Skeleton` 逻辑。二级菜单页保留返回按钮；底栏视觉选中项需在进入菜单页时与当前路由匹配。`/app/menu` 入口移到最右侧后，它是最右侧的菜单入口；底栏最左侧的 `主视图` 负责返回最近业务目的地，中间两个空 tab 不导航。

## 已核实依据

- 截图中宽屏左侧竖排保留 AppBar（菜单按钮、logo、标题与窗口控制）；顶部横排截图暴露过顶部胶囊被 50dp 标题栏裁切、胶囊只覆盖左侧一小段且 AppBar 标题文字占位的问题。目标结构是在同一个 AppBar 内保留左展开按钮和 logo，删除 `OASX · XXX` 标题字段，在 logo 右侧放按内容定宽、适中高度的液态玻璃一级菜单胶囊；不再使用 AppBar 下方额外的 102dp 顶部胶囊层。
- 用户指定的示例目录当前为 `liquid_glass_widgets 1.16.1`，示例文件中 `GlassTabBar.bottom` 见 [glass_tab_bar_bottom_demo.dart](D:/Project/glass/liquid_glass_widgets/example/lib/demos/glass_tab_bar_bottom_demo.dart) 与 [main.dart](D:/Project/glass/liquid_glass_widgets/example/lib/main.dart#L140-L200)。
- 当前应用锁定的是 pub 上的 `liquid_glass_widgets 1.31.0`（见 `app/pubspec.lock`）；`GlassTabBar.bottom` 的公开参数没有 `isScrollable` 或横向 `ScrollController`，其 tab 布局是等分胶囊宽度，不能直接满足“实例很多时横向滚动”的要求。
- 当前实现中宽屏由 `WideLayout` + `MenuColumns` 实现，窄屏已由 `NarrowLayout` + `GlassTabBar.bottom` 替换旧 `NavigationBar`，中屏由 `MediumLayout` + `Drawer` 实现；`menuProvider` 统一输出主页、实例、设置（pinned）。
- 现有 `app/lib/ui/common/navigator/menu_view.dart` 的 `Menu(compact: true)` 对 `pinned` 项使用 rail 的 `trailing` 区域，普通模式则用可伸展列表加底部设置项；中屏抽屉沿用普通模式，因此设置也固定在抽屉底部。`MenuColumns` 的非 compact 分支恢复 `ThemeSurface` 二级菜单卡片，中屏和窄屏不因本次布局调整丢失二级菜单表面。宽屏顶部不沿用置底排序，仍按主页、设置、实例排列。
- `AppTitleBar` 的 `title`、`leading`、`actions` 均为构造参数，可由调用方定制；其高度在 Windows 为 `50`，其他平台为传入的 `toolbarHeight`（默认 `kToolbarHeight`）。本轮不修改该文件中的高度。
- 窗口拖拽区和窗口按钮实现已存在，位置是 `app/lib/ui/common/layout/app_title_bar.dart` 的 `_WindowDragArea`、`_WindowControls`、`_CaptionButton`；当前实现已将窗口层暴露为同文件公共 `WindowDragArea` / `WindowControls`，顶部横排与 `AppTitleBar` 共用，不复制按钮逻辑、不改变 50dp 窗口层高度，也不引入新的 `platform/` 依赖。
- `docs/architecture.md` 已同步更新“液态玻璃范围”“窄屏底栏四 tab 顺序”和“宽屏默认左侧、可切换顶部横排”的描述；实施时继续确保代码与该架构文档及 OpenSpec 一致。
- 相关旧文档（`skeleton`、`navigator`、`theme`、`add-wallpaper-background`）已按本轮要求更新；仅剩这些旧变更自身在 `openspec validate --strict` 下的超长需求警告和主规范尚未归档的提示，不改变本变更的语义。

## 冲突与覆盖表

本变更的新要求优先；下列旧文档描述已在新文档中同步更新，残余的旧变更说明以本表为准。

| 文档 | 旧描述 | 本变更要求 |
| --- | --- | --- |
| `docs/openspec/changes/skeleton/design.md` | 宽屏固定从左到右为菜单、二级菜单、主视区 | 宽屏默认仍为左侧竖排；新增顶部横排模式，一级菜单变为顶部液态玻璃胶囊，二级菜单和主视区在其下方 |
| `docs/openspec/changes/skeleton/design.md` | 宽屏左上角按钮同时展开或收起两级菜单；画面顶部始终是固定内容的 AppBar | 宽屏左侧竖排和顶部横排都保留原 AppBar、展开/收起按钮与 logo；顶部横排删除 `OASX · XXX` 标题字段，并在 logo 右侧放入按内容定宽、适合 AppBar 固定高度的液态玻璃一级菜单胶囊（骨架文档已同步补充） |
| `docs/openspec/changes/skeleton/design.md` | 窄屏底栏左侧是主视图、右侧是菜单 | 窄屏底栏为四个等宽 tab：主视图、空 tab、空 tab、`/app/menu`；`/app/menu` 在最右侧（skeleton 文档已同步） |
| `docs/openspec/changes/navigator/proposal.md` / `design.md` / `specs/menu-navigation/spec.md` | 一级菜单顺序为“主页、实例、底部设置”；窄屏底栏只有主视图、菜单两个入口 | 宽屏顶部一级顺序为“主页、设置、实例X”，宽屏左侧保留主页、实例、左下角设置；宽屏顶部主页/设置仅图标且实例名在图标右侧；窄屏四个 tab 为主视图、空 tab、空 tab、`/app/menu`，`/app/menu` 在最右侧（navigator 文档已同步） |
| `docs/openspec/changes/theme/specs/app-theme/spec.md` / `design.md` | 液态玻璃只用于弹层和窄屏底部导航 | 液态玻璃胶囊扩展到宽屏顶部一级导航，并与窄屏底栏共用同一库模板；其他区域仍禁止 |
| `docs/openspec/changes/theme/design.md` | 始终有标题栏，标题栏在所有布局沿用同一标题角色 | 宽屏左侧竖排和顶部横排都保留 AppBar；顶部横排删除 `OASX · XXX` 标题字段并在 logo 右侧放一级菜单胶囊；其他模式继续使用同一标题角色。本次不修改 AppBar 高度（theme 文档已同步补充） |
| `docs/openspec/changes/add-wallpaper-background/design.md` | “各骨架 AppBar 透明、壁纸连续” | 宽屏顶部横排继续使用透明 AppBar，AppBar 内保留按钮、logo 和一级菜单胶囊；壁纸连续显示 |

## 验证与缺口

- 本轮实现状态：OpenSpec 文档、代码和 widget/integration 测试均已修改；Windows 真实集成测试覆盖布局切换、顶部胶囊滚动、窄屏四 tab 和窗口拖拽。Android/Web 实机验证仍未覆盖，不能把 Windows 结果当成跨平台结果。
- 实现时至少需要覆盖：
  - 默认左侧竖排，左侧竖排显示 AppBar、原有菜单展开/收起按钮和 logo；切换顶部横排保留业务目的地，顶部横排继续显示 AppBar、展开/收起按钮和 logo；中屏抽屉和 AppBar 不变。
  - 顶部横排 AppBar 中 `OASX · XXX` 标题文字不再出现且不保留占位；一级菜单胶囊位于 logo 右侧，顶部横排顺序为“主页、设置、实例X”；主页、设置只有图标，没有文字标签；实例项带实例名，且实例名位于图标右侧。
  - 顶部胶囊宽度按内容取合适值，不铺满整条 AppBar；高度适合 AppBar 固定高度，不把 AppBar 撑高；Windows、Android、Web 等平台沿用同一规则。
  - 左侧竖排主页和实例标签位于图标下方，设置固定在左下角最后。
  - 实例很多时胶囊内横向滚动可看到隐藏实例，仍为单行单胶囊；选中项可见，真实拖动后滚动偏移改变。
  - 顶部胶囊与窄屏底栏使用同一液态玻璃模板、同一组库参数，不出现自制近似样式。
  - 宽屏左侧和顶部横排都继续渲染 AppBar；除顶部横排移除标题文字字段外，其他可定制内容按传入值显示；AppBar 高度保持既有值，不在任何模式下改变。
  - 二级菜单在两个宽屏模式和中屏中都保留 `ThemeSurface` 卡片，不被顶部菜单或主视区覆盖、删除。
  - 窄屏四个等宽 tab 的顺序为主视图、空 tab、空 tab、`/app/menu`；空 tab 可选中但不改变业务路由或目的地；`/app/menu` 最右侧入口沿用原路由。
- `GlassTabBar.bottom` 没有 tab 行滚动参数，顶部用应用内的原版局部移植接入横向滚动，见「胶囊滚动实现」。
- Windows 的拖拽和窗口按钮需要回归；在 Windows、Android、Web 实际运行并记录平台结果，拿不到设备时附实际命令输出。

### 现有测试/代码核对结论

- `AppTitleBar` 的公开构造参数已经支持 `title`、`leading`、`actions`、`toolbarHeight`、`titleSpacing`、`transparent`；现有 `app/test/ui/common/app_title_bar_test.dart` 已覆盖 Windows 自绘标题栏的拖拽和窗口按钮、非 Windows AppBar 分支。实现只需保持该契约和高度。
- `settingsProvider` 当前通过 `persist` 持久化在 `AppearancePreferences.themeMode = ui.theme_mode` 的 JSON 中；`app/test/themes/appearance_state_test.dart` 已覆盖旧纯字符串值、`glassRenderMode`、`pageTransitionStyle` 的恢复和旧值回落。新增宽屏模式字段沿用此处，不新建存储键。
- 窄屏当前由 `NarrowLayout` 使用 `LiquidSurface.bottomBar` 包 `NavigationBar`；`app/test/page_skeleton_test.dart`、`app/test/ui/skeleton/language_switch_test.dart` 都有对 `NavigationBar` / `NavigationDestination` 的断言，实现替换底栏时必须同步迁移这些断言，否则会保留旧实现的回归。
- 中屏现有 `app/test/page_skeleton_test.dart` 已覆盖 `Drawer`、`LiquidSurface`、菜单选择后关闭抽屉和 AppBar 标题；宽屏已有收起菜单后隐藏 `#primary-menu`/`#secondary-menu` 的回归。
- 目前没有 `app/test/ui/common/navigator/` 或 `app/test/ui/common/layout/` 子目录；测试应复用上述现有文件或在 `app/test/ui/common/` 下新增明确的单文件，不依赖不存在的目录。

## 布局架构重构（Skeleton → Layout → 各布局）

> 本节文件树及聚合状态表是历史方案。当前状态位置、订阅与导航约束见[状态设计](../../../design/state-architecture.md#5-现有骨架状态位置)。

### 现状问题

`skeleton.dart:118–147` 直接构造一级/二级菜单成品（`Menu`、`SubMenu` 闭包）并连同 `title`、`submenuTitle`、`groupId`、`narrowPage`、`openMenu`、`returnToMain` 一起传给 `Layout`，`Layout` 再原样分发给三个布局。注入的是按某一种壳做好的成品，不是原料：

- 宽屏顶部模式用不上 `menu`，在 `wide.dart` 里另造 `WideTopNavigation`；
- 窄屏两个菜单成品都用不上，一级菜单是 `/app/menu` 路由页；
- 各布局为了自己的壳再包一层（`MenuColumns`、`ThemeSurface`、`Drawer`、`AppTitleBar` 插槽）；
- `wide.dart:74–94` 自己 `watch(navigationProvider)` 并拼业务路径，布局反向耦合路由；
- `AppUpdateHost` / `StarPromptHost` 被当作 `mainArea` 的外层包装塞给布局，而不是留在骨架层。

### 目标原则

1. **`mainArea` 是唯一入参**：它是 `AutoRouter` 的 child（路由出口）。布局只负责把它摆进壳里；页面切换由路由完成，布局不创建也不选择页面。
2. **壳由布局自己建**：AppBar、一级菜单、二级菜单、窄屏底栏的形态、层级和包裹关系归各自布局；上层不再构造或注入菜单 widget。
3. **状态由派生 Provider 提供**：一级选中分组、当前页面标题、窄屏路由页态由 provider 从 `navigationProvider` / 当前路由 / l10n 派生，布局和菜单组件自行 `watch`；不再传 `title`、`submenuTitle`、`groupId`、`narrowPage`。
4. **动作走共享导航入口**：`open(path)`、`browse(primaryId)`、`openMenu()`、`returnToMain()` 收在一个共享导航动作对象里（建议 `ShellNavigation` / `shellNavigationProvider`），并承载「一级 id → 业务路径」的映射；布局和菜单组件直接调用，不传 `VoidCallback`，不自行拼路径、不直接接触 router。
5. **跨布局行为留在骨架层**：`AppUpdateHost`、`StarPromptHost` 包在 `Layout` 外层（`_MainFrame` 中），不下沉进某个布局，避免宽/中/窄切换时重建计时器与状态；`menuOpen` 由当前路由是否属于 `/app/menu*` 派生，不再依赖窄屏页面枚举。
6. **菜单实现按职责收进 `layout/menu/`、`layout/submenu/`**：只依赖本目录、`layout/` 共享件、`ui/common/`、`ui/themes/`、状态与动作；两目录互不引用，规则由 `app/test/arch/menu_boundary_test.dart`、`submenu_boundary_test.dart` 守卫；共享件放 `layout/` 或 `ui/common/`。现有 `ui/common/navigator/menu_view.dart` 中的 `Menu` 保留为纯展示组件（供窄屏 `/app/menu` 路由页继续使用），`layout/menu/` 只放布局侧的壳与组合，避免 `common/` 反向引用 `skeleton/`。

### 目标文件结构

```text
app/lib/ui/
├── skeleton/
│   ├── skeleton.dart                    # Skeleton、_MainFrame：取路由出口 mainArea，包 AppUpdateHost / StarPromptHost，交给 Layout，保留非窄屏 /menu* 回退守卫
│   ├── shell_navigation.dart            # ShellNavigation：open/browse/openPrimary/openMenu/returnToMain 与转场方向
│   └── layout/
│       ├── layout.dart                  # Layout：按 WindowLayout 选 Wide/Medium/Narrow，仅转发 mainArea；同步 windowLayoutProvider
│       ├── layout_shell_state_provider.dart # windowLayoutProvider + layoutShellStateProvider：组合 Share/Screen/Platform 状态
│       ├── wide.dart                    # WideLayout：仅 mainArea；AppBar、一级菜单、二级菜单、主视区布局
│       ├── medium.dart                  # MediumLayout：仅 mainArea；AppBar + Drawer 两级菜单
│       ├── narrow.dart                  # NarrowLayout：仅 mainArea；AppBar + 液态玻璃四 tab 底栏
│       ├── glass_capsule.dart           # 顶部胶囊与窄屏底栏共用的库模板参数
│       ├── menu/                        # 一级菜单：menu.dart 是唯一入口
│       │   ├── menu.dart                # SkeletonMenu + buildMenu(screen)
│       │   ├── wide_menu.dart           # WideMenu：left 走 72dp rail，top 返回 WideTopNavigation
│       │   ├── medium_menu.dart         # MediumMenu：抽屉一级菜单列表
│       │   ├── narrow.dart              # NarrowMenu：窄屏整页一级菜单
│       │   └── wide_top_navigation.dart # WideTopNavigation：顶部一级菜单胶囊
│       ├── submenu/                     # 二级菜单：submenu.dart 是唯一入口
│       │   ├── submenu.dart             # SkeletonSubmenu + buildSubmenu(screen)
│       │   ├── wide_submenu.dart        # WideSubmenu：SubMenu（外层由布局包 ThemeSurface）
│       │   ├── medium_submenu.dart      # MediumSubmenu：SubMenu，选完关闭抽屉
│       │   └── narrow_submenu.dart      # NarrowSubmenu：SubMenu
│       └── appbar/                      # AppBar：appbar.dart 是唯一入口，保留高度定制接口
│           ├── appbar.dart              # SkeletonAppBar：统一入口，接收 title/leading/actions/content/toolbarHeight/titleSpacing/transparent
│           ├── appbar_state.dart        # AppBarState + appBarStateProvider：路由感知标题（不含 OASX 前缀）
│           ├── wide_appbar.dart         # WideAppBar：实例前缀 / 顶部胶囊 / 展开收起按钮
│           ├── medium_appbar.dart       # MediumAppBar：OASX · 标题 / 抽屉按钮
│           └── narrow_appbar.dart       # NarrowAppBar：主视图标题 / 菜单页标题 / 返回按钮
├── common/
│   └── layout/app_title_bar.dart        # AppTitleBar：泛型顶栏插槽，不感知菜单（标题栏高度是组件常量，不是状态）
└── state/navigation_state.dart          # 现有 navigationProvider（骨架状态见下节 state/skeleton/）
```

### 主要类与职责

| 文件 | 类 / 对象 | 职责（一句话） |
| --- | --- | --- |
| `skeleton/skeleton.dart` | `Skeleton`、`_MainFrame` | 取 `AutoRouter` child 作为 `mainArea`，包 `AppUpdateHost` / `StarPromptHost`，交给 `Layout`；保留非窄屏 `/app/menu*` 回退守卫 |
| `skeleton/shell_navigation.dart` | `ShellNavigation` | 统一导航动作：`open` / `browse` / `openPrimary` / `openMenu` / `returnToMain` 及转场方向 |
| `skeleton/layout/layout.dart` | `Layout` | 按窗口尺寸分发 `WideLayout` / `MediumLayout` / `NarrowLayout`，只传 `mainArea` |
| `skeleton/layout/wide.dart` | `WideLayout` | 宽屏壳：自建 `SkeletonAppBar`、一级菜单（左 rail 或顶胶囊）、二级菜单卡片，并把 `mainArea` 摆到剩余区域 |
| `skeleton/layout/medium.dart` | `MediumLayout` | 中屏壳：自建 `SkeletonAppBar` 与 `Drawer` 两级菜单，并把 `mainArea` 放进 body |
| `skeleton/layout/narrow.dart` | `NarrowLayout` | 窄屏壳：自建 `SkeletonAppBar` 与液态玻璃底栏四 tab，并把 `mainArea` 放进 body |
| `skeleton/layout/appbar/appbar.dart` | `SkeletonAppBar` | AppBar 唯一入口，按屏幕返回 `WideAppBar` / `MediumAppBar` / `NarrowAppBar`，保留高度定制接口 |
| `skeleton/layout/appbar/appbar_state.dart` | `AppBarState` / `appBarStateProvider` | 路由感知的页面标题（菜单页/分组页/业务页），不含 `OASX` 前缀 |
| `skeleton/layout/menu/menu.dart` | `SkeletonMenu` / `buildMenu` | 一级菜单唯一入口，按屏幕返回 `WideMenu` / `MediumMenu` / `NarrowMenu` |
| `skeleton/layout/menu/wide_menu.dart` | `WideMenu` | `left` 走 `Menu(compact: true)` rail，`top` 返回 `WideTopNavigation` |
| `skeleton/layout/menu/wide_top_navigation.dart` | `WideTopNavigation` | 顶部横排一级菜单胶囊（主页/设置仅图标、实例名在右侧、横向滚动） |
| `skeleton/layout/submenu/submenu.dart` | `SkeletonSubmenu` / `buildSubmenu` | 二级菜单唯一入口，按屏幕返回 `WideSubmenu` / `MediumSubmenu` / `NarrowSubmenu` |
| `state/navigation_state.dart` | `navigationProvider` | 增加 `isMenuRoute`、`menuSection` 与 `openMenuRoute`，供共享状态与标题派生使用 |
| `state/skeleton/share_state.dart` | `ShareState` | 所有屏幕/平台共用的派生状态：`active`、`selectedGroupId`、`returnPath`、`isMenuRoute`、`menuSection`（`pageTitle` 不放这里，归 `AppBarState`） |
| `state/skeleton/screen/screen_base_state.dart` | `ScreenBaseState` | 屏幕状态基类；宽/中/窄各写一个子类 |
| `state/skeleton/screen/wide_screen_state.dart` | `WideScreenState` | 宽屏运行时状态：`menusVisible`、`submenuWidth`（含 `wideScreenStateProvider`），不保存菜单位置。 |
| `state/skeleton/screen/medium_screen_state.dart` | `MediumScreenState` | 中屏特有状态；当前无额外字段，仅作为屏幕类型占位 |
| `state/skeleton/screen/narrow_screen_state.dart` | `NarrowScreenState` | 窄屏特有状态：`emptyTab`（`NarrowEmptyTab?`，空 tab 视觉选中） |
| `state/skeleton/platform/platform_base_state.dart` | `PlatformBaseState` | 平台状态基类；声明各平台壳差异（如 `usesCustomWindowChrome`） |
| `state/skeleton/platform/*_platform_state.dart` | `WindowsPlatformState`、`MacosPlatformState`、`LinuxPlatformState`、`AndroidPlatformState`、`IosPlatformState`、`WebPlatformState` | 六个平台各自实现，provider 在 `platform_state_provider.dart`；`AppTitleBar` 的 50dp / `kToolbarHeight` 是组件常量，不放进平台状态 |
| `state/skeleton/layout_shell_state.dart` | `LayoutShellState` | 最终状态组合：`ShareState share` + `ScreenBaseState screen` + `PlatformBaseState platform` |

### 耦合接口与文件依赖

```text
Skeleton._MainFrame
  └─ AppUpdateHost(menuOpen: 路由属于 /menu*)
       └─ StarPromptHost(menuOpen: 同上)
            └─ Layout(mainArea: AutoRouter child)          # 唯一入参
                 ├─ WideLayout(mainArea)
                 │    ├─ SkeletonAppBar（WideAppBar：展开按钮 + 标题/顶胶囊）
                 │    ├─ SkeletonMenu（left rail / top 胶囊）    # 读 ShareState、调 ShellNavigation
                 │    ├─ SkeletonSubmenu（SubMenu）        # 读 ShareState、调 ShellNavigation
                 │    └─ mainArea                             # 放在右侧/下方剩余区域
                 ├─ MediumLayout(mainArea)
                 │    ├─ SkeletonAppBar（MediumAppBar：抽屉按钮）
                 │    ├─ Drawer > LiquidSurface.overlay > MenuColumns(SkeletonMenu, SkeletonSubmenu)
                 │    └─ mainArea
                 └─ NarrowLayout(mainArea)
                      ├─ SkeletonAppBar（NarrowAppBar：标题 / 返回按钮）
                      ├─ GlassTabBar.bottom（四个等宽 tab，空 tab 用 NarrowScreenState）
                      └─ mainArea（/menu、/menu/<分组> 为路由页，内部仍用 Menu / SubMenu）
```

- `Skeleton` 不再 import/构造 `Menu`、`SubMenu`，不再拼 `OASX · xxx` 标题；只 watch 路由与必要的导航数据。
- `Layout` 不再读 `settingsProvider`，不再持有 `_menusVisible`；菜单位置只由 `settingsProvider` 保存，宽屏布局、AppBar 和菜单直接订阅设置。`WideScreenState` 只保存宽屏菜单的显隐和宽度，切换位置不会重置这两项，`_emptyTab` 归 `NarrowScreenState`；`MediumLayout` 无额外状态。
- `layout/menu/` 依赖：`menuProvider`、`ShareState`（`shareStateProvider`）、`ShellNavigation`、`glass_capsule.dart`、`ui/common/navigator/menu_view.dart`（复用展示项）；`wide_top_navigation.dart` 仍依赖 `liquid_glass_widgets` 公开 API。
- `layout/submenu/` 依赖：`subMenuProvider` / `ui/submenu/menu_view.dart` 的 `SubMenu`、`ThemeSurface`、`ShellNavigation`；不依赖 `layout/menu/`。
- 布局不 import `app_router.dart`，不调 `AutoRouter`，不拼业务路径；路由层仍由 `ui/skeleton/router/` 负责。
- `AppUpdateHost` / `StarPromptHost` 仍归 `ui/skeleton/`，不 import 任何布局或菜单组件。

### 状态分层（`app/lib/state/skeleton/`）

> 下文保留原布局重构方案作对照；现已移除 `LayoutShellState` 聚合层，保留六端状态类和 `AppBarState`。以[状态设计](../../../design/state-architecture.md#6-骨架状态与导航目标)为准。

```text
app/lib/state/skeleton/
├── share_state.dart                     # ShareState：共享状态（所有屏幕、平台共有）
├── layout_shell_state.dart              # LayoutShellState：组合 share + screen + platform 的最终状态
├── screen/
│   ├── screen_base_state.dart           # ScreenBaseState：屏幕状态基类（sealed）
│   ├── wide_screen_state.dart           # WideScreenState
│   ├── medium_screen_state.dart         # MediumScreenState
│   └── narrow_screen_state.dart         # NarrowScreenState
└── platform/
    ├── platform_base_state.dart         # PlatformBaseState：平台状态基类
    ├── windows_platform_state.dart      # WindowsPlatformState
    ├── macos_platform_state.dart        # MacosPlatformState
    ├── linux_platform_state.dart        # LinuxPlatformState
    ├── android_platform_state.dart      # AndroidPlatformState
    ├── ios_platform_state.dart          # IosPlatformState
    └── web_platform_state.dart          # WebPlatformState
```

- **三组状态并列，不互相继承**：`ShareState` 是共享状态；`ScreenBaseState` 及宽/中/窄三个子类描述屏幕布局特有状态；`PlatformBaseState` 及六个平台子类描述平台壳差异（当前只有 `usesCustomWindowChrome`）。每个屏幕、每个平台从对应基类派生自己的实现。
- **`LayoutShellState` 用组合**：字段为 `ShareState share`、`ScreenBaseState screen`、`PlatformBaseState platform`，一次只持有一种屏幕状态和一种平台状态；不写成 `LayoutShellState extends ScreenBaseState`，避免带出用不到的兄弟状态。
- **`ShareState` 是派生值**：由 `navigationProvider` 派生（`shareStateProvider`），包含 `active`、`selectedGroupId`、`returnPath`、`isMenuRoute`、`menuSection`，并暴露 `selectedSubMenuId`、`instanceId` getter。页面标题不放这里，由 `AppBarState` / `appBarStateProvider` 从 `ShareState` + 主菜单数据 + l10n 派生；导航动作另放 `ShellNavigation`，不塞进状态数据类。
- **标题栏高度是常量，不是状态**：Windows 自绘标题栏 50dp 是 `app_title_bar.dart` 的 `kAppTitleBarDesktopHeight`，其他平台的 `toolbarHeight` / `kToolbarHeight` 也是组件常量；`PlatformBaseState` 不承载 `titleBarHeight` 之类尺寸数值。
- **分层约束**：`state/` 不 import `ui/`，所以屏幕状态基类不引用 `WindowLayout`（在 `ui/common/layout/window_layout.dart`）；按窗口尺寸选择宽/中/窄屏幕类型在 `ui/` 侧（`Layout`）完成。

### 迁移步骤

1. 状态收敛按[骨架状态与导航目标](../../../design/state-architecture.md#6-骨架状态与导航目标)执行：保留六端平台类及仍有用途的布局状态，移除 `LayoutShellState`；共享导航动作解析一级菜单默认页，`navigationProvider` 继续作为唯一写入入口。
2. 在 `layout/menu/`、`layout/submenu/` 落地布局侧菜单组件；现有 `MenuColumns` 可在迁移完成后删除，避免两份两列排版。
3. 收敛 `Layout` 入参为 `mainArea`，逐个改造 `WideLayout`、`MediumLayout`、`NarrowLayout` 自建壳并删除 `title`、`submenuTitle`、`groupId`、`narrowPage`、`menu`、`submenu`、回调参数；`wide.dart` 的 `select()` 映射移入共享导航动作。
4. `skeleton.dart` 改为只传 `mainArea` 并把 `AppUpdateHost` / `StarPromptHost` 移到 `Layout` 外层；删除窄屏页面枚举透传。
5. 迁移测试（`page_skeleton_test.dart`、`sidebar_appbar_windows_test.dart` 及菜单相关测试）并确认 `test/arch/menu_boundary_test.dart`、`submenu_boundary_test.dart`、`import_direction_test.dart` 通过。

## 代码落点

> 下表“布局架构重构”小节中已确认的入参收敛（`mainArea` 唯一入参、布局自建壳、状态/动作走 Provider）优先于下表旧描述；涉及行以重构后的目标结构为准。

### 文件与类清单

| 文件（路径相对 `app/lib/`） | 类型 | 新增/修改 | 职责与依赖 |
| --- | --- | --- | --- |
| `state/settings_state.dart` | 现有 `AppSettings`、`SettingsController`；新增枚举 `WideMenuPlacement`（建议，值 `left`、`top`） | 修改 | 在现有 `ui.theme_mode` 记录中增加宽屏模式字段，默认 `left`；用 `persist` 读回，解码未知值回落 `left`；设置页写入、`WideLayout` 读取。不新增存储键、不改 `store/` 门面 |
| `ui/settings/appearance_page.dart` | 现有 `AppearancePage` | 修改 | 在现有“外观”分组中加入“宽屏菜单布局”设置行，使用已有 `SettingsTile` + `showAppMenu`；调用 `SettingsController` 写入模式 |
| `ui/skeleton/layout/layout.dart` | 现有 `Layout`、`_LayoutState` | 修改 | 入参收敛为 `mainArea`；按 `WindowLayout.forSize` 分发 `WideLayout` / `MediumLayout` / `NarrowLayout`，不再读 `settingsProvider`、不再持有 `_menusVisible`；保留 `LiquidGlassScope`、`ThemeBackdrop` 与 `_mainAreaKey` 保活 |
| `ui/skeleton/layout/wide.dart` | 现有 `WideLayout` | 修改 | 入参只有 `mainArea`；从设置读取菜单位置，从 `WideScreenState` 读取 `menusVisible` 和 `submenuWidth`，自建 `SkeletonAppBar`、`SkeletonMenu`、`SkeletonSubmenu` 与拖拽手柄；`select()` 的 id→路径映射移入 `ShellNavigation.openPrimary` |
| `ui/skeleton/layout/medium.dart` | 现有 `MediumLayout` | 修改 | 入参只有 `mainArea`；自建 `SkeletonAppBar`、`Drawer` 与 `MenuColumns(SkeletonMenu, SkeletonSubmenu)`；`MediumSubmenu` 选完关闭抽屉 |
| `ui/skeleton/layout/narrow.dart` | 现有 `NarrowLayout` | 修改 | 入参只有 `mainArea`；自建 `SkeletonAppBar` 与四 tab `GlassTabBar.bottom`；空 tab 状态用 `NarrowScreenState`（`NarrowEmptyTab`），页态由 `ShareState` 路由字段派生 |
| `ui/skeleton/layout/menu/` | `SkeletonMenu`、`WideMenu`、`MediumMenu`、`NarrowMenu`、`WideTopNavigation` | 新增 | `menu.dart` 为唯一入口；读 `ShareState` 与菜单数据、调 `ShellNavigation`；不得引用 `layout/submenu/` |
| `ui/skeleton/layout/submenu/` | `SkeletonSubmenu`、`WideSubmenu`、`MediumSubmenu`、`NarrowSubmenu` | 新增 | `submenu.dart` 为唯一入口；复用 `SubMenu`，读 `ShareState`、调 `ShellNavigation`；不得引用 `layout/menu/` |
| `ui/skeleton/layout/appbar/` | `SkeletonAppBar`、`AppBarState`、`WideAppBar`、`MediumAppBar`、`NarrowAppBar` | 新增 | `appbar.dart` 为唯一入口，保留 `title`/`leading`/`actions`/`content`/`toolbarHeight`/`titleSpacing`/`transparent` 定制参数；`appbar_state.dart` 派发页面标题 |
| `ui/skeleton/shell_navigation.dart` | `ShellNavigation`、`shellNavigationProvider` | 新增 | 统一导航动作与转场方向；布局与菜单组件直接调用 |
| `ui/skeleton/layout/menu/wide_top_navigation.dart`（建议新文件） | 新 `WideTopNavigation`；可拆出私有 `_ScrollableGlassCapsule` | 新增 | 用 `menuProvider` 生成一级菜单项，主页/设置只传 `GlassTab` 的 icon 不传 label，实例在 `GlassTab.icon` 内使用图标+右侧实例名自定义内容；胶囊放在 AppBar 的 logo 右侧，宽度按内容取合适值，不用整行宽度，高度适配 AppBar 固定高度；同时承载横向滚动；点击调 `openMenuDefault(id)`，一次更新默认二级项和主视区路径。依赖 `liquid_glass_widgets` 公开 API、`menuProvider`、`ShareState`（`shareStateProvider`）、语言刷新 |
| `ui/skeleton/layout/glass_capsule.dart`（已有） | `OasxGlassCapsule` 常量袋 | 新增（保留） | 统一宽屏顶部与窄屏底栏的库模板参数、默认玻璃/指示器/间距常量及可滚动承载；不引入第二套自绘玻璃。宽屏顶部使用 AppBar 内适中高度，不再沿用 102dp 大胶囊高度；窄屏底栏保持库模板高度 |
| `ui/common/layout/app_title_bar.dart` | 现有 `AppTitleBar`；私有 `_WindowDragArea`、`_WindowControls`、`_CaptionButton` | 按实现需要改为公共实现 | 保持 `leading`、`actions` 和既有高度（Windows 50，其他平台传入 `toolbarHeight`/默认 `kToolbarHeight`）；宽屏顶部横排也使用同一 `AppTitleBar`，保留 `leading` 展开按钮和 logo，隐藏/删除 `title` 文字字段，并在 logo 右侧提供顶部菜单插槽。窗口拖拽和按钮原本就在 `ui/common/layout/app_title_bar.dart` 内；公开 `_WindowDragArea`/`_WindowControls` 或拆出同目录公共组件供 `AppTitleBar` 与顶部横排复用，保留现有 key、行为与固定高度，不在 `skeleton` 中复制按钮逻辑 |
| `ui/common/navigator/menu_data.dart` | 现有 `menuProvider` 返回的 `MenuItem` 记录 | 修改 | 统一生成主页、实例、设置（`settings` 为 `pinned`）数据；宽屏顶部按主页、设置、实例X 排序，宽屏左侧与中/窄屏保留设置最后或左下角；布局从记录读取 icon/label，顶部胶囊对主页/设置忽略 label；`Menu(compact: true)` 将 pinned 项固定在 rail 底部，不能让设置丢失或跑到错误位置 |
| `ui/skeleton/skeleton.dart` | 现有 `_MainFrame` | 修改 | 只提供路由出口 `mainArea`（`AutoRouter` child）给 `Layout`；不再构造 `Menu`/`SubMenu`、不再拼 `title`/`submenuTitle`、不再透传 `NarrowPage` 与回调；`AppUpdateHost`/`StarPromptHost` 移到 `Layout` 外层，`menuOpen` 由路由是否属于 `/app/menu*` 派生 |
| `ui/common/navigator/menu_view.dart` | 现有 `Menu`、`SubMenu` | 视实现需要微调 | 二级菜单树不动；`Menu(compact: true)` 的 `NavigationRail` 用于左侧竖排，但需处理 `pinned`/设置顺序兼容（设置位于第二位后仍可见、可选中），不能把 `pinned` 当成“隐藏到 trailing 后再不可见” |

### 依赖链与数据流（布局架构重构前）

```text
settingsProvider(AppSettings.wideMenuPlacement) ──> Layout
WindowLayout.forSize(MediaQuery.size) ────────────> Layout
                          Layout
              ┌───────────┼─────────────────────────┐
              ▼           ▼                         ▼
        WideLayout    MediumLayout              NarrowLayout
        (mode)        (Drawer + AppBar)         (AppBar + GlassTabBar.bottom)
        │
        ├─ left: AppTitleBar + MenuColumns(compact) + Menu(NavigationRail)
        ├─ left: AppTitleBar(leading + logo + title + actions) + MenuColumns(compact) + Menu(NavigationRail)
        └─ top:  AppTitleBar(leading + logo + WideTopNavigation 胶囊 + actions) — 无 OASX·XXX 标题字段
                 + SubMenu 卡片 + mainArea

menuProvider ──> WideTopNavigation / Menu / MenuPage
                    └─> (统一一级顺序、图标、实例名)
navigationProvider ──> selected primaryMenuId / selected secondaryMenuId
                    └─> 选中态只读；用户选择回调调用 browse/路由
Skeleton._MainFrame ─> Layout(menu, submenu, mainArea, callbacks)
                    └─> openMenu('/menu') / returnToMain(returnPath)
```

> 上图为布局架构重构落地前的实现；落地后以“布局架构重构”小节的目标结构为准：`Layout(mainArea)` 唯一入参，状态走派生 Provider，动作走共享导航入口，菜单壳归各布局与 `layout/menu/`、`layout/submenu/`。

依赖方向保持单向：状态层（`settingsProvider`、`navigationProvider`、`menuProvider`）不 import 布局/设置页；`Layout` 依赖 `WideLayout`/`NarrowLayout`；`WideLayout` 依赖 `wide_top_navigation`、`AppTitleBar`、`MenuColumns`；`WideTopNavigation` 依赖公开 `liquid_glass_widgets` API 和菜单 Provider；`NarrowLayout` 依赖公开 `liquid_glass_widgets` API 和回调。不把业务路由逻辑写进胶囊组件，不把存储访问绕过 `store` 门面。

注意现有 `app/test/arch/import_direction_test.dart` 把 `ui/common/layout/app_title_bar.dart` 作为 `common/` 层：它可以引用 `themes/`，但不能反向引用 `skeleton/` 或业务域。窗口拖拽与最小化/最大化/关闭按钮本来就在 `ui/common/layout/app_title_bar.dart`，只是以私有类存在；顶部横排不需要复制也不能绕过分层，只需把其中的窗口控件改为同文件公共类或拆成同目录公共组件，供 `skeleton/` 的顶部横排直接引用，保持 `ui/skeleton → ui/common → ui/themes` 的分层，不新增逆向 import 白名单。`app/lib/ui/settings/appearance_page.dart` 已在业务域层，可引用 `state/settings_state.dart`；设置状态只持有模式数据，不反向引用 UI。

### 流程原理

1. 启动/恢复：`SettingsController` 从现有 `ui.theme_mode` 记录恢复 `AppSettings`，缺省为 `left`；`Layout` 只按 `WindowLayout` 比例选择宽/中/窄，`WideLayout` 自己读取并应用宽屏模式。
2. 用户切模式：`AppearancePage` 的 `SettingsTile` → `SettingsController.setWideMenuPlacement` → `settingsProvider` 更新 → `WideLayout` 重建；业务路由、`navigationProvider.active`、二级菜单选择、草稿均不重置。`AppSettings` 新增字段时所有复制构造（包括 `setThemeMode`、`setGlassRenderMode`、`setPageTransitionStyle`）必须保留它，不能只在设置宽屏模式时保留、其他写入时丢失。
3. 顶部横排渲染：`WideLayout` 仍使用 `AppTitleBar`，保留左侧展开按钮和 logo，删除 `OASX · XXX` 标题文字字段；在 logo 右侧放 `WideTopNavigation`，宽度按内容取合适值，高度适配固定 AppBar，不占满整行也不撑高 AppBar。`menuProvider` 在顶部按“主页、设置、实例X”排序，将前两项构造成仅 icon 的 tab，实例使用带 icon 与右侧实例名的自定义 `GlassTab.icon`；库模板胶囊给出玻璃与滑动指示器；横向滚动只移动可视窗口，不改变网格/单行；点击一级菜单用与左侧竖排相同的 `openMenuDefault(id)`，由统一导航状态驱动 `MainArea`，详见 [navigator](../navigator/design.md)。`pinned` 在顶部胶囊不使用 `trailing` 逻辑，避免沿用左侧竖排的设置置底行为。
4. 左侧竖排/中屏：现有 `WideLayout` 左侧分支、`MediumLayout` 的抽屉与 `AppTitleBar` 不换实现；宽屏左侧保留展开/收起按钮和 logo，中屏不读取宽屏顶部模式。`Menu(compact: true)` 的 `pinned`/`trailing` 固定设置于 rail 底部，保持设置可见、可点击、选中态正确；左侧主页/实例标签保持在图标下方。
5. 窄屏：`NarrowLayout` 从当前路由派生页态：主视图页对应 tab 0，`/app/menu` 或 `/app/menu/<分组>` 对应 tab 3；`GlassTabBar.bottom` 的点击通过共享导航动作执行：0→`returnToMain`，2 个空 tab 仅更新本地视觉选中、不发路由，3→`openMenu`；`/app/menu` 路由、`AppTitleBar` 返回和 `returnPath` 保留。进入菜单页后，视觉选中应落到 tab 3；回到业务页后回到 tab 0。
6. 窗口比例变化：`Layout` 依 `WindowLayout` 切到对应布局，宽屏模式偏好保留；从顶部横排切中/窄屏时中/窄结构不使用该模式；回到宽屏恢复原模式。

### 测试落点与现有代码对照

- 宽/中/窄骨架集成用例：现有 `app/test/page_skeleton_test.dart`（已有 1440×900、1200×800、820×900、390×844、`primary-menu`/`secondary-menu`、宽屏收起菜单、中屏抽屉、窄屏路由断言）；新增或扩展用例放这里或 `app/test/ui/skeleton/`。
- 窄屏路由与语言切换：现有 `app/test/ui/skeleton/language_switch_test.dart`；它引用 `NavigationDestination`、`NavigationBar`，实现时需同步改为新胶囊的 finder，不能保留旧 `NavigationBar` 断言。
- AppBar 可定制与 Windows 高度/窗口按钮：现有 `app/test/ui/common/app_title_bar_test.dart`（已测 `AppTitleBar`、窗口 drag/min/max/close、非 Windows `AppBar`）；在 `app/test/ui/common/` 扩展自定义 title/actions 与高度断言即可，无需为 `layout` 单独新建目录。
- 设置持久化：现有 `app/test/themes/appearance_state_test.dart` 覆盖 `settingsProvider`、`AppearancePreferences.themeMode`、旧值回落；新增 wide placement 的默认值、持久化、未知值回落测试放这里；`app/test/support/settings_test_support.dart` 的 `TestSettingsController` 默认 `AppSettings()` 自动得到 `left`。设置行使用既有 `SettingsTile` + `showAppMenu`，可参照 `app/test/page_skeleton_test.dart` 中“页面切换动画”的点击/选单测试。
- 一级菜单顺序/图标：当前没有独立的 `app/test/ui/common/navigator/` 目录；使用既有骨架/集成测试断言 `menuProvider` 顺序与顶部胶囊图标/label，或在 `app/test/ui/common/` 新增轻量测试，不建立仅在设计里存在但实际找不到的目录说明。
- 已确认 1.31.0 的公开 API 无法改变等宽布局与拖选几何；顶部改用应用内原版局部移植，窄屏底栏不变。
- `menuProvider` 目前返回 `MenuItem` 记录（`id`、`label`、`icon`、`pinned`），无独立显式排序字段；`Menu(compact: true)` 使用 `!pinned` 项做 `NavigationRailDestination`，而 `MenuColumns.compact` 将 `menu` 放到 72dp 宽列。左侧竖排设置保持 `pinned` 并固定到 rail 底部；宽屏顶部渲染时单独按主页、设置、实例排序，不能把设置顺序全局改到实例之前而丢失左下角语义。
- `ui/settings/appearance_page.dart` 现有“外观”分组已有模式、玻璃渲染、页面切换动画等 `SettingsTile`；可使用同一 `showAppMenu` 与 `SettingsTile` 模式新增宽屏布局行，无需新增弹层入口或存储键。
- 本轮已核对 Flutter 3.50.1 / Dart 3.14.0 可用；未运行 `flutter analyze` 或 `flutter test`，因为尚未改应用代码。实施后应按上面的命令运行并记录结果。


## 代码质量管理体系

| 检查面 | 命令或规则 | 挂载方式 |
| --- | --- | --- |
| 格式化 | `cd app && dart format --output=none --set-exit-if-changed lib test` | 本地与 CI |
| 静态分析 | `cd app && flutter analyze --no-fatal-infos` | CI 的 lint 项 |
| 持久化回归 | `cd app && flutter test test/themes/appearance_state_test.dart`；宽屏模式默认值与未知值回落 | CI 测试汇总门 |
| 宽屏模式与图标 | `cd app && flutter test test/page_skeleton_test.dart test/ui/skeleton`；断言默认左侧、顶部横排顺序、主页/设置仅图标、切换后业务目的地不变 | CI 测试汇总门 |
| 顶部胶囊横滚 | `cd app && flutter test test/page_skeleton_test.dart test/ui/skeleton`；实例超出宽度时横向滚动可露出隐藏实例 | CI 测试汇总门 |
| AppBar 显示与可定制 | `cd app && flutter test test/ui/common/app_title_bar_test.dart test/page_skeleton_test.dart`；宽屏顶部横排保留 AppBar、展开按钮和 logo，删除 `OASX · XXX` 标题文字字段，logo 右侧为按内容定宽且适配固定高度的胶囊；其他模式按传入内容渲染；AppBar 高度不变 | CI 测试汇总门 |
| 窄屏四 tab | `cd app && flutter test test/page_skeleton_test.dart`；四个等宽 tab 顺序为主视图、空 tab、空 tab、`/app/menu`；空 tab 选中不导航 | CI 测试汇总门 |
| 一级菜单顺序单一来源 | `cd app && flutter test test/page_skeleton_test.dart` 或新增 `app/test/ui/common/navigator_menu_order_test.dart`；断言 `menuProvider` 顺序及宽屏、窄屏共用同一序列 | CI 测试汇总门 |
| 液态玻璃边界 | `cd app && flutter test test/arch` 与 `modal_surface_boundary_test.dart`；检查允许区域与新增胶囊入口，新增画面断言放既有骨架测试 | CI 测试汇总门 |
| 全量回归 | `cd app && flutter test` | CI |
| 实机视觉 | Windows、Android、Web 实际打开宽屏两种模式、窄屏底栏、AppBar 可定制场景，对照 demo 检查玻璃、指示器、滚动、选中态、窗口按钮与高度 | 人工记录，写入 `docs/testing/`；拿不到设备时附实际命令与输出 |

新变更不要求生成物检查；若实现改动生成路由，按仓库既有 `build_runner` 流程运行并由 CI 检查工作区漂移。

## Open Questions

- 顶部横排模式切换入口最终放在“外观”的具体分组中，还是后续单独做一个“布局”小节；初版按“设置 → 外观”记录。无论放哪个分组，控件和持久化逻辑沿用 `AppSettings`，不新增另一份设置源。
- `WideMenuPlacement` 字段名和设置项文案属实现细节；写进 `ui.theme_mode` 现有 JSON 的约定需在实施时保持旧值兼容。
- 空 tab 以后是否默认隐藏，还是永远作为占位；本变更先实现为可见空 tab。
- 宽屏顶部横排的胶囊高度、宽度和圆角数值在实现时按 AppBar 实际固定高度标定；胶囊始终在 AppBar 内部适配，不为它预留 AppBar 外的额外垂直层，也不改变 AppBar 高度。
- 顶部横排窗口控制如何共享 `AppTitleBar` 的 `_WindowDragArea` / `_WindowControls`：它们原本就在 `ui/common/layout/app_title_bar.dart`，只需决定改为同文件公共类还是拆到同目录公共文件；不要复制按钮逻辑，也不要改变 50dp/既有高度。保持 `AppTitleBar` 现有公开 API、Windows 50dp 高度和拖拽/最大化/关闭行为，且保留 `window-drag-area`、`window-minimize`、`window-maximize`、`window-close` keys 以复用现有回归测试。
