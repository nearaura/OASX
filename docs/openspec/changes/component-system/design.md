# 组件系统设计

## 1 目标与边界

组件系统是主题层之上、业务页面之下的一层可复用界面单元。它只做手写 Flutter 组件，回答三个问题：通用组件放哪、长什么样、怎么写入口。

不做的事：

- 声明式组件：不解析模型或插件输出的 JSON 组件树（dsh-Go 的 `chat/dsh_ui/`、`plugins/view/`、`ui_config` 覆盖都不在范围）。
- 不建组件基类、组件注册表或组件描述协议；可发现性靠目录文件与 `catalog/common-components.md`。
- 不碰状态管理、业务数据、业务页面与主题计算。样式写法归已合入的 `style-system`（exui 链式扩展、`prefer_exui_chain` lint、样式守卫与等价测试）；组件系统不另建样式框架，但通用组件与业务组件的实现必须按该写法编写（见 §6）。

## 2 现状

### 2.1 主题层（已完成，不自建）

`theme` 变更已把主题落到 `app/lib/themes/`（色板、强调色、主题包与校验、存储）与 `app/lib/ui/themes/`（28 个文件：`app_theme.dart`、`glass.dart`、`backdrop.dart`、`motion.dart`、`typography.dart`、`shapes.dart`、`semantic_colors.dart`、`page_transitions.dart`、`sheet_recede.dart`、`theme_reveal.dart`、`interaction/`、`wallpaper/` 等）。组件系统只读取这些令牌与材质，不改写主题。

`ui/themes/interaction/` 已有 `pressable.dart`（`Pressable`）与 `ui_trace.dart`（`UiTrace` / `uiTrace`），被 `ui/themes/glass.dart` 使用。这两个组件属于通用交互能力，但已在主题层落地：组件系统**直接复用**，不复制到 `ui/common/component/`（见 §6、§9）。

### 2.2 `ui/common/` 根下现有 16 个文件

这些文件保持原位，是通用组件层的入口、外壳、导航与写法层；迁入的通用组件不放在这一层，统一进 `ui/common/component/` 子目录（见 §4）。

| 文件 | 现有内容 | 与组件系统的关系 |
|---|---|---|
| `app_overlay.dart` | `showAppDialog`、`showAppSheet`、`showAppMenu`（已迁 exui 链式写法） | 弹层唯一入口，承接 dsh-Go `app_dialog`；`app_sheet` 的弹层机制不采用 |
| `feedback.dart` | `showFeedback`（底部/右上角、排队、液态玻璃，已迁 exui 链式写法） | 轻提示唯一入口，承接 dsh-Go `brief_notice` |
| `star_project_link.dart` | `openStarProject` 等求 star 提示的打开入口 | 既有业务入口函数，不属于通用组件目录 |
| `surfaces/liquid_surface.dart` | `LiquidSurface`、预热与初始化 | 弹层玻璃表面（来自 `theme` 变更，已迁 exui 链式写法） |
| `surfaces/theme_surface.dart` | `ThemeSurface` | 普通卡片表面 |
| `surfaces/theme_background.dart` | `ThemeBody`、`ThemeBackground` | 页面背景与采样源 |
| `layout/app_title_bar.dart` | 桌面标题栏 | 外壳，不属于通用组件目录 |
| `layout/independent_layout.dart`、`layout/window_layout.dart` | 独立页布局、窗口尺寸判定 | 布局基础，不属于通用组件目录 |
| `navigator/menu_data.dart` 等 5 个文件 | 菜单与树形导航 | 路由/菜单，不属于通用组件目录 |
| `style/style_gap.dart` | `WidgetGapStyle`、`TextGapStyle`、`ListWidgetGapStyle`、`TextSpanGapStyle`（手势组合、方向边距、Offstage、TextSpan 缺口等） | `style-system` 已合入；exui 缺口的薄适配，属于写法层，不是组件 |
| `style/style_animation.dart` | `StyleAnimation`、`TextStyleAnimation`、`IconStyleAnimation`（`animate` 作用域与 animated 方法） | `style-system` 已合入；exui 缺口的动画适配，属于写法层，不是组件 |

链式样式主体是 `packages/exui`（上游 exui 1.0.11 + 定点修正），应用经 `package:exui/exui.dart` 使用；`ui/common/style/` 只放上面两个缺口适配文件。

依赖规则已写在 `docs/architecture.md` §2.5：`ui/common/` 只能引本目录、`ui/themes/` 和 `ui/` 外目录（含 `package:exui`、`state/` 等登记的依赖）；业务域之间不互引。守卫是 `app/test/arch/import_direction_test.dart`，本变更不新增第二套守卫。

## 3 分层与组件形态

```text
ui/themes/              主题与令牌：色板、语义色、材质、动效档位、图标、圆角（theme 变更）
    ▲ 只读
packages/exui + ui/common/style/  链式样式：exui（package:exui/exui.dart）+ exui 缺口薄适配（style-system 已合入）
    ▲ 只读
ui/common/              通用组件：弹层、行、状态、反馈、布局动效、图形；不含业务语义
    ▲ 只读
ui/<域>/                业务组件与页面：域内自建；只有去掉业务语义、可跨域复用才上提到 common

ui/home/component_gallery/   组件展示页：只读组件与主题/设置入口，展示态；不属于通用组件目录
```

形态约定：

- 一个可显示单元就是一个组件：页面、弹层、卡片、行、图标、动效绘制都算。
- 普通组件是不可变 Widget 类或返回 Widget 的顶层函数，只读入参，不 watch 业务 provider。
- 弹层、提示、确认这类有副作用的交互只有函数入口，命名 `show*` / `confirm*`，返回 `Future<T?>`；组件内部不自己调 `showDialog` / `showModalBottomSheet`。
- 状态与回调由调用方传入（`value`、`onTap`、`builder`）；`ui/common/` 不 import 任何业务域 `ui/<域>/`，展示型组件不自持业务状态。
- 组件的界面样式用 exui 链式写法（`package:exui/exui.dart`）表达；`prefer_exui_chain` 支持范围内的原生构造要改成链式，exui 缺口用 `ui/common/style/` 薄适配，范围外的参数组合可保留原生；详见 §6。
- 展示页是组件的消费者，不是组件目录的一部分：它只陈列 `ui/common/component/`、`ui/themes/interaction/` 的复用组件与现有入口，并为每个组件列出可用状态；展示页本身按 `ui/home/` 普通页面处理。

## 4 落点：文件、重要类与含义

迁入后的目标结构（`*` 为本次迁入/新增，未标为现有）：

```text
app/lib/ui/common/
├─ app_overlay.dart              showAppDialog / showAppSheet / showAppMenu（现有，扩展）
├─ feedback.dart                 showFeedback（现有，扩展）
├─ star_project_link.dart        （现有，非通用组件）
├─ component/                  * 通用组件目录：迁入的 31 个组件全放这里，不散落到根层
│  ├─ sheet_navigator.dart      * SheetNavigator / SheetNavigatorState
│  ├─ sheet_title_bar.dart      * SheetTitleBar / SheetIconButton / SheetSectionLabel
│  ├─ undo_notice_window.dart   * UndoNoticeIntent / UndoNoticeLease / publishAfterUndoNotice
│  ├─ discard_guard.dart        * DiscardGuard（去掉 SheetDragHolds 依赖，只拦返回/手势/通知弹回）
│  ├─ risk_notice.dart          * RiskLevel / RiskNotice / RiskChoice /
│  │                              confirmRisk / RiskNoticeSheet / SilenceToggle
│  ├─ empty_view.dart           * EmptyView
│  ├─ status_dot.dart           * StatusTone / StatusDot
│  ├─ status_chip.dart          * StatusChip / AnimatedStatusDot
│  ├─ progress_halo.dart        * ProgressHalo
│  ├─ smooth_size.dart          * SmoothSize
│  ├─ read_list_status.dart     * readListStatusText / readListHeading
│  ├─ capsule_chip.dart         * CapsuleChoiceChip
│  ├─ segmented_pill.dart       * SegmentedPill / PillSegment
│  ├─ search_capsule.dart       * SearchCapsule / SearchCapsuleButton
│  ├─ list_page_row.dart        * ListPageRow / ListPageCard
│  ├─ row_marks.dart            * RowCheck / RowExpandArrow
│  ├─ breadcrumb_row.dart       * BreadcrumbRow / BreadcrumbCapsule
│  ├─ tile_grid.dart            * TileGrid / FeatureCard
│  ├─ overview_card.dart        * OverviewCard / OverviewFooter / OverviewGlyph / OverviewChevron
│  ├─ page_hero.dart            * PageHero / HeroStat
│  ├─ bleed.dart                * Bleed
│  ├─ edge_fade.dart            * HorizontalEdgeFade / EdgeFadeScrollBehavior / RenderHorizontalEdgeFade
│  ├─ scroll_edge_fade.dart     * ScrollEdgeFade
│  ├─ overscroll_forwarder.dart * OverscrollForwarder
│  ├─ side_insets.dart          * sideInsetOf / sideInsetFor / SideSafeArea / MirroredSideInsets
│  ├─ expand_reveal.dart        * ExpandReveal
│  ├─ fade_in.dart              * FadeSlideIn / FadeInList
│  ├─ fluid_bits.dart           * HoldLift / DrawnCheck / FluidTextSwap / FluidFadeIn /
│  │                              RollingCount / QuietArc
│  ├─ keyboard_motion.dart      * EasedKeyboardInset
│  ├─ display_image.dart        * imageForDisplay
│  └─ third_party_licenses.dart * registerThirdPartyLicenses（内容按 OASX 依赖与 THIRD_PARTY_NOTICES.md 重写）
├─ style/                        （现有，exui 缺口薄适配；不属于组件目录）
├─ layout/  navigator/  surfaces/（现有，不属于通用组件目录）
├─ （复用，不复制）：ui/themes/interaction/pressable.dart（`Pressable`）、
│   ui/themes/interaction/ui_trace.dart（`UiTrace` / `uiTrace`）
├─ （不迁，沿用 OASX 现有实现）：app_sheet.dart（拖把手/标题行/分组）、
│   sheet_dismissal.dart（退出方式与拖拽持有）——弹层机制仍走现有 `showAppSheet`
└─ （延后，不建占位）：ask_ai / feature_tile(+.g) / field_paste /
   streaming_cursor / think_glyph / typing_indicator / tool_glyph / usage_privacy_notice
```

数量盘点（dsh-Go 参照）：`ui/common/` 共 46 个文件；处置基准固定为 **并入现有入口 2**（`app_dialog`、`brief_notice`）+ **迁入 `ui/common/component/` 31** + **复用现有实现 2**（`pressable`、`ui_trace`，位于 `ui/themes/interaction/`）+ **不迁、沿用 OASX 2**（`app_sheet`、`sheet_dismissal`）+ **延后 9** = 46。另有 `ui/common/` 根下 16 个现有文件不属组件目录。后续通用组件数量以 `catalog/common-components.md` 的处置列为准，新增组件先更新目录再实现。

迁入不以业务消费为前提：31 个组件全部迁入，由展示页陈列并作为验收面；即使暂无业务域使用，也不因“没人用”延后、删除或改成占位。

重要类/函数、含义与耦合接口：

| 组件 | 含义（一句话） | 谁调谁 / 耦合接口 |
|---|---|---|
| `showAppDialog`、`showAppSheet`、`showAppMenu` | 全 App 弹层唯一入口，挂玻璃表面；外层 `Dialog` / `BottomSheet` 只负责定位，不画描边、不裁切圆角 | 内部调 `LiquidSurface.overlay`，表面、阴影和圆角由玻璃层单独绘制，圆角读取主题 `cardRadius`（缺省 12）；弹层内容要用内页栈时自己包 `SheetNavigator`；业务域只调这三个函数 |
| `SheetTitleBar`、`SheetIconButton`、`SheetSectionLabel` | 弹层标题行（标题＋关闭/操作圆钮）与分组小标题 | 由弹层内容显式组合；只依赖主题令牌与 exui |
| `SheetNavigator` | 弹层内部页面栈：二级页 push/pop，弹层不动 | 弹层内容用 `SheetNavigator.of(context)` 推/弹子页，弹层外层不参与路由 |
| `showFeedback` | 轻提示唯一入口（窄屏底部、中宽屏右上，排队显示；可选动作与撤销窗口） | 内部用 `Overlay`、`WindowLayout`、`LiquidSurface`；撤销窗口走 `undo_notice_window`；业务域只调它 |
| `UndoNoticeIntent`、`UndoNoticeLease`、`publishAfterUndoNotice` | 每个 Messenger 只保留一个撤销提示窗口，新窗口顶掉旧窗口即提交旧计划 | `showFeedback` 展示撤销条目；操作方领 lease 并在窗口结束时 `commit`/`cancel` |
| `DiscardGuard` | 有未保存修改时，返回/手势/通知弹回先问「放弃修改？」 | 包在编辑页外；只拦返回键、手势与通知弹回，不依赖 dsh-Go 的拖拽持有 |
| `confirmRisk`、`RiskNoticeSheet`、`RiskNotice`、`SilenceToggle` | 扩大 AI 权限类操作前的风险提示与确认 | 调用方传 `RiskNotice`（文案由调用方集中定义，不散落在页面） |
| `EmptyView` | 空态/加载失败/“还没有”的统一形态（图形、标题、说明、至多一个按钮） | 业务域传 `icon`、`title`、`message`、`action`；不内嵌业务判断 |
| `StatusTone`、`StatusDot`、`StatusChip`、`AnimatedStatusDot` | 状态语义枚举、状态圆点、带色点的小胶囊；换状态渐变 | 业务域把自身枚举映射成 `StatusTone` 后传给 `StatusDot`/`StatusChip` |
| `ProgressHalo`、`SmoothSize`、`readListStatusText` / `readListHeading` | 首装进度环、可关动画的尺寸过渡、刷新时不占行的状态文字 | 只依赖 `AppMotion`；不读业务状态 |
| `CapsuleChoiceChip`、`SegmentedPill`、`SearchCapsule`、`SearchCapsuleButton` | 筛选胶囊、分段控件、搜索胶囊（输入/跳转两版） | 受控组件：`value`/`selected` 由调用方持有，变更回调返回 |
| `ListPageRow`、`ListPageCard`、`RowCheck`、`RowExpandArrow` | 列表页统一行与卡片；行尾对勾与展开箭头（光学对齐右缘） | `leading`/`trailing` 接受任意 Widget；dsh-Go 的 `spot` 入参去掉（见 §8），标题与锚点由调用方传 |
| `OptionHoverSurface` | 卡片内单选项的悬停覆盖：只铺满当前选项槽位，其他选项保持底色 | 包在卡片裁剪 `Material` 内，按选项包裹并分配该选项的上下内边距/半行间隙；卡内 `InkWell` 用 `OptionHoverSurface.disablesRowHoverOf(context)` 关闭行级 hover；设置分组、列表卡复用 |
| `BreadcrumbRow`、`BreadcrumbCapsule` | 面包屑横向滚动行，自动滚到当前项 | 调用方传 `items` 与当前下标 |
| `TileGrid`、`FeatureCard` | 两列磁贴网格（同行等高）与功能卡片 | 传 `art`/`icon`、标题、说明、角标；不绑定具体功能目录 |
| `OverviewCard` 系列、`PageHero`、`HeroStat` | 枢纽页概览卡与详情页页头（图形、标题、状态、指标） | 图标/图形、数值与回调都由调用方传 |
| `Bleed`、`ExpandReveal`、`FadeSlideIn`、`FadeInList`、`FluidTextSwap` 等 | 高亮溢出、展开/收起、进场淡入、文字换值等交互与动效包装 | 包住任意 `child`，时长/曲线走 `AppMotion`（关闭动画时直接到终态） |
| `HorizontalEdgeFade`、`ScrollEdgeFade`、`OverscrollForwarder`、`SideSafeArea`、`MirroredSideInsets` | 滚动边缘淡出、嵌套滚动到头让路、左右安全区对称 | 作为滚动/布局包装器使用；不改内容布局 |
| `EasedKeyboardInset`、`imageForDisplay` | 键盘过渡内边距；为 `BoxFit.cover` 生成合适的图片解码尺寸 | 纯工具型组件/函数 |
| `UiTrace`、`uiTrace`、`registerThirdPartyLicenses` | UI 追踪探针（只收尺寸/布尔/固定事件名）与许可注册 | `registerThirdPartyLicenses` 在 `main()` 调一次；探针默认关闭时不挂监听 |

卡片内选项的悬停反馈按选项独立绘制：`SettingsSection`、`ListPageCard` 的每个选项都用 `OptionHoverSurface` 包裹，只覆盖该选项自己的槽位（含分配到的卡片上下内边距与行间空隙），同一张卡的其他选项保持底色，禁止把覆盖层提升到整张卡片。选项内行只保留按下高亮与点击语义，不再画各自的行级 hover。`OverviewCard` 的头部与 footer 各自是独立点击区，维持各自 InkWell 的悬停；整卡只有一个点击区的 `GlassSurface(onTap:)` / `FeatureCard` 继续沿用整卡 InkWell。

## 5 文件依赖（import 方向）

```text
app_overlay.dart（ui/common 根层，现有）
  ├─ ui/common/surfaces/liquid_surface.dart（现有）
  ├─ package:exui/exui.dart（链式样式），缺口用 ui/common/style/* 适配
  ├─ ui/themes/*（令牌与动效）
  └─ package:flutter/material.dart、package:liquid_glass_widgets（仅 surfaces）
  （不引 app_sheet / sheet_dismissal：弹层机制沿用现有 showAppSheet）
通用组件（ui/common/component/ 各文件）
  ├─ package:exui/exui.dart（链式样式，packages/exui）
  ├─ ui/common/style/{style_gap,style_animation}.dart（exui 缺口薄适配）
  ├─ 同目录其他组件（如 status_chip → status_dot、list_page_row → row_marks、sheet_navigator → smooth_size）
  ├─ ui/themes/*（令牌与 AppMotion）
  └─ ui/themes/interaction/pressable.dart（需要按压反馈时复用，不复制）
ui/common/style/* → package:exui/exui.dart + flutter/widgets（style_gap 另引同目录 style_animation）；不 import 任何组件文件、业务域或 state/
sheet_title_bar.dart → ui/themes/*、package:exui（不依赖 SheetDismissScope）
sheet_navigator.dart → smooth_size.dart、ui/themes/motion.dart
feedback.dart（ui/common 根层）→ surfaces/liquid_surface.dart、layout/window_layout.dart、ui/themes/*
discard_guard.dart → app_overlay.dart、feedback.dart、ui/themes/*（不依赖 sheet_dismissal / SheetDragHolds）
risk_notice.dart → app_overlay.dart（弹层入口）、sheet_title_bar.dart、empty_view.dart、feedback.dart
status_chip.dart → status_dot.dart、ui/themes/*
list_page_row.dart → row_marks.dart、ui/themes/*（去掉 settings 域 SettingSpot，见 §8）
expand_reveal.dart、fade_in.dart、fluid_bits.dart、smooth_size.dart → ui/themes/motion.dart
segmented_pill.dart → 去掉 ui/fx/gooey 依赖后只剩 exui + ui/themes/motion.dart（见 §8）
其余单文件组件 → package:exui/exui.dart +（按需 ui/common/style/*）+ ui/themes/* + flutter/widgets
```

硬约束：

- `ui/common/` 内部可互相引用；对外只允许引 `ui/themes/` 与 `ui/` 外目录（`package:exui`、`ui/` 外的 state/l10n 等，按 `docs/architecture.md` §2.5）。
- `ui/common/` 禁止 import 任何业务域 `ui/<域>/`；展示型通用组件只读入参，业务数据由调用方传入。
- dsh-Go 源文件里引用的业务域类型（`list_page_row` 的 `settings/index/spots.dart`、`segmented_pill` 的 `fx/gooey`）SHALL 改成入参或退化实现，不把对应业务目录搬进 `ui/common/`。
- 需要按压反馈或 UI 追踪时，SHALL 复用 `ui/themes/interaction/pressable.dart`、`ui/themes/interaction/ui_trace.dart`；`ui/common/component/` SHALL NOT 出现同名副本。
- `ui/common/style/` 只放 exui 缺口的薄适配（复用 exui 或原生组件），不放业务组件、不承载组件逻辑；不 import 任何组件文件、`ui/<业务域>/` 或 `state/`。
- `ui/themes/` 禁止 import `ui/common/`；`ui/common/` 不 import `ui/themes/` 之外的主题计算。
- 以上 `ui/` 分层由 `app/test/arch/import_direction_test.dart` 守卫（自动覆盖 `ui/` 一级目录即层）；样式定义位置与依赖边界由 `app/test/arch/style_boundary_test.dart` 守卫。

## 6 与样式系统（style-system）的关系

`style-system` 已合入（PR #14，exui 版），组件系统按它当前的规则编写，不另定样式写法：

- 链式写法主体是本地 `packages/exui`（上游 exui 1.0.11 源码 + 定点修复），应用经 `package:exui/exui.dart` 使用；覆盖范围是 styled_widget 0.4.1 全部 82 项必需能力，加上选定的 exui 基础补充（`Container`、`ClipPath`、`IntrinsicWidth`、`IntrinsicHeight`、`Hero`）。映射表是 `docs/openspec/changes/style-system/styled-widget-mapping.md`。
- exui 缺口由 `ui/common/style/` 做最小适配或定点修正：`style_gap.dart`（`WidgetGapStyle` / `TextGapStyle` / `ListWidgetGapStyle` / `TextSpanGapStyle`：方向边距、Offstage、ClipRect、手势组合、TextSpan 等缺口）与 `style_animation.dart`（`StyleAnimation` / `TextStyleAnimation` / `IconStyleAnimation`：`animate(duration, curve)` 作用域与 animated 方法）。
- 通用组件、业务组件与 `ui/common/surfaces/` 的界面代码 SHALL 使用 exui 链式写法（如 `.paddingAll(...)` / `.paddingSymmetric(...)` / `.opacity(...)` / `.align(...)` / `.clipRRect(...)` / `.decoratedBox(...)`，列表用 `.row` / `.column` / `.stack` / `.toWrap`，文字连续调用 `.fontSize(...)` / `.fontWeight(...)` / `.textColor(...)` 等）。
- `packages/style_lints` 的 `prefer_exui_chain` 只对已完整实现、通过等价测试且参数在支持范围内的原生构造报告（warning，`flutter analyze --no-fatal-infos` 违规即失败）；范围外的参数组合（如可空 child、命名构造）、业务/材质组件（`ThemeSurface`、`GlassSurface`、`LiquidSurface`）、布局占位、同名自定义类型放行。原组件构造在 `ui/common/style/` 适配内部、`ui/themes/`、`packages/exui` 内属正常实现。
- 文字/`TextSpan`/`Icon` 链式方法只改明确指定的属性，保留其余属性与连续调用；`TextSpan` 原 `TextStyle` 用法不变。
- 组件迁入或新增时：先查映射表；支持范围内但 exui 行为有缺口 → 在 `ui/common/style/` 补薄适配或修 `packages/exui`，在 `app/test/ui/common/style/` 补与原写法对照的等价测试，更新映射表并同步 `prefer_exui_chain` 条件；范围外 → 保留原生构造并在映射表登记缺口，不硬改。
- 样式约束的落点：`prefer_exui_chain`（`flutter analyze --no-fatal-infos`）、`app/test/arch/style_boundary_test.dart`（扩展定义位置与样式库依赖边界）、`app/test/ui/common/style/`（`exui_mapping_test.dart`、`style_contract_test.dart`、`style_coverage_test.dart`、`style_gap_test.dart`），以及 CI `analyze` job 里的 `packages/style_lints` 测试。组件系统复用这套，不重复造守卫。
- 与组件系统的分层顺序：`ui/themes/`（令牌/主题实现）→ `packages/exui` + `ui/common/style/`（样式写法）→ `ui/common/`（通用组件）→ `ui/<域>/`（业务组件）；页面和组件都从 `package:exui/exui.dart` 取链式写法，样式适配不承载组件逻辑。
- 按压反馈与 UI 追踪不另建：通用组件需要时直接 `import 'package:oasx/ui/themes/interaction/pressable.dart'`（`Pressable`）或 `ui_trace.dart`（`UiTrace` / `uiTrace`）。这两份实现已在主题层落地并被 `ui/themes/glass.dart` 使用，复制到 `ui/common/component/` 会产生两份同名实现且主题层仍用旧副本；`ui/themes/` 反向 import `ui/common/` 会被 `import_direction_test` 判违规，所以归属只能是主题层。

## 7 与现有入口的合并规则

| dsh-Go 来源 | OASX 落点 | 规则 |
|---|---|---|
| `app_dialog.dart` 的 `showAppDialog` | `ui/common/app_overlay.dart` | 在现有 `showAppDialog` 上补齐 dsh-Go 语义（灵动档弹出/收起形态、barrier 颜色），签名保持兼容，不新增第二个对话框入口 |
| `app_sheet.dart` 的 `showAppSheet` | `ui/common/app_overlay.dart` | **沿用现有实现**（`showModalBottomSheet` + `LiquidSurface.overlay`），不采用 dsh-Go 的 `_AppSheetRoute` / `_SheetGlass` / `_HeldSheetDrag` / 短屏高度策略；`app_sheet.dart` 与 `sheet_dismissal.dart` 不迁、不建占位。弹层内容要二级页时自己包 `SheetNavigator` |
| `brief_notice.dart` 的 `showBriefNotice` / `showUndoNotice` | `ui/common/feedback.dart` | `showFeedback` 是唯一轻提示入口：新增可选 `action`（label + 回调）与按长度算的时长（`700ms + 30ms/字`，CJK 按 2 字，钳在 1–2s）；带 action 的提示直接顶替当前提示，不排队；撤销窗口交给 `undo_notice_window.dart`（同一 Messenger 只一个窗口，新窗口顶掉旧窗口即提交旧计划），不新建第二个 SnackBar 封装 |
| `pressable.dart` / `ui_trace.dart` | `ui/themes/interaction/` | **复用现有实现**，不迁入 `component/`、不复制；组件与展示页直接 import 该目录 |
| `app_sheet` 里的玻璃表面调用 | `surfaces/liquid_surface.dart` | 复用 `theme` 变更已提供的 `LiquidSurface.overlay`，组件不另起采样或半透明面 |

`style-system` 已把 `app_overlay.dart`、`feedback.dart`、`surfaces/`、`navigator/` 等现有文件迁成 exui 链式写法（如 `.paddingAll(...)`、`.decoratedBox(...)`、文字的 `.textColor(...)` 等，具体方法以映射表为准）。并入 dsh-Go 代码时按映射表改成链式写法；范围外的参数组合可保留原生构造并在映射表登记缺口；现有文件里已有的链式写法不动。

## 8 迁入方式与命名

- 按 dsh-Go 的源文件与类名迁入，一个文件对应一个文件（例外见 §4/§7：`app_sheet`、`sheet_dismissal` 不迁；`pressable`、`ui_trace` 复用）；带 `Dsh` / `DshUi` 前缀的按 `theme` 变更规则改 `Oasx` 前缀（`ui/common/` 里现有组件多数没有前缀，保持原名）。
- 许可：dsh-Go 仓库是 **AGPL-3.0**，其中 `sheet_navigator.dart`、`overscroll_forwarder.dart`、`status_dot.dart`（以及延后的 `streaming_cursor` / `think_glyph` / `tool_glyph`）带 MIT 文件头。复制时逐文件保留 SPDX 与版权声明，并在 `THIRD_PARTY_NOTICES.md` 增记本次迁入的通用组件与基准提交（现有条目只记了 theme 与 logs 两处）。
- 去掉业务耦合：引用 dsh-Go `state/`、业务模型、特定文案的地方改为入参或回调。具体：`list_page_row.dart` 去掉 `SettingSpot` / `anchorSpot`（settings 域），`segmented_pill.dart` 去掉 `fx/gooey`（流体高光退化为主题动效），`discard_guard.dart` 去掉 `SheetDragHolds`（只保留返回/手势/通知弹回拦截），`read_list_status.dart` 的状态枚举由 OASX 侧定义（放 `state/` 或组件自带枚举，二者择一并在目录登记）。
- 文案：本变更不接入 l10n。OASX `ui/` 现在全部是硬编码中文（`app/lib/l10n/` 只有 `String.tr()` 扩展，`context.l10n` 不存在），组件里的 dsh-Go 词条直接落成中文字面量或入参；将来统一接 l10n 时再批量替换，不在本次逐条建词条。
- `ui/` 下的文件不得 import `dart:io`（`app/test/arch/import_direction_test.dart` 规则 4；Web 上没有 `dart:io`，平台能力要走 `lib/themes`/`lib/service` 的条件导出）。两个源文件受影响，迁入时就改掉，不留到 `flutter test test/arch` 报错：`side_insets.dart` 的 `Platform.operatingSystem == 'ohos'` 分支整个删除（OASX 不支持鸿蒙）；`third_party_licenses.dart` 的 `Platform.operatingSystem` 兜底改用 `defaultTargetPlatform`（`package:flutter/foundation.dart`）或已有的 `os` 入参。
- `third_party_licenses.dart` 按「迁入 + 改内容」处理：保留 `registerThirdPartyLicenses({String? os})` 的注册入口形状，内容按 OASX 自己的依赖与 `THIRD_PARTY_NOTICES.md` 重写，删掉 dsh-Go 的 HAP / WebRTC / `assets/licenses/*.md` 分支（OASX 没有这些资产），并在 `main()` 调用一次。
- 按 `docs/openspec/changes/style-system/styled-widget-mapping.md` 把 dsh-Go 的嵌套样式改成 exui 链式写法（`.paddingAll(...)` / `.paddingSymmetric(...)` / `.decoratedBox(decoration: ...)` / `.opacity(...)` / `.align(...)` / `.clipRRect(...)`，列表用 `.row` / `.column` / `.stack` / `.toWrap`，文字连续调用 `.fontSize(...)` / `.fontWeight(...)` / `.textColor(...)` 等）；支持范围外的参数组合保留原生构造并在映射表登记缺口。
- exui 缺口（如 `animate` 作用域、部分手势组合与 `TextSpan`）用 `ui/common/style/` 的 `StyleAnimation` / `WidgetGapStyle` 等薄适配；新增缺口先补适配（或修 `packages/exui`）、在 `app/test/ui/common/style/` 补等价测试、更新映射表并同步 `prefer_exui_chain` 条件，再在组件里用。
- 生成物（如 `feature_tile_shapes.g.dart`）不手改，改输入后重生成；本变更对应项延后，暂不迁。
- 每迁完一组就同步 `catalog/common-components.md` 的处置与落点列（spec 的「调整组件处置」场景），不留给收尾统一补。
- 每次只迁一组文件，按 `docs/architecture.md` §10 与 `style-system` 的验证矩阵验证：`cd app && dart format --output=none --set-exit-if-changed lib test && flutter test test/arch && flutter test test/ui/common/style && flutter analyze --no-fatal-infos && flutter test`；组件行为测试放 `app/test/ui/common/`，样式等价测试放 `app/test/ui/common/style/`，均与 `app/lib/ui/common/` 同路径。若动了 `ui/common/style/`、`packages/exui` 或 `packages/style_lints`，按 `style-system` 验证矩阵补跑对应包检查（`packages/style_lints` 的 `dart format` / `dart analyze` / `dart test`，`packages/exui` 的 `flutter analyze --no-fatal-infos`）。

## 9 被否方案

- **组件注册表 / 声明式 schema**：与“不做声明式组件”冲突，还要维护解析器与预算校验；组件本来就是普通 Dart 代码，不需要按 type 查表。
- **全部写成顶层函数**：Flutter 的 `const`、`Key`、`InheritedWidget` 与 dsh-Go 现有代码形态都是类，全改成函数会把复制工作变成重写；只在 `show*`/`confirm*` 入口保留函数形态。
- **业务组件全部搬进 `ui/common/`**：会把业务语义和生产方状态带进底层，违反 `docs/architecture.md` §2.5 依赖方向。
- **一次迁完 46 个文件**：其中 9 个依赖尚未落地的业务域（聊天流式、功能目录、剪贴板通道、隐私文案），先建占位只会变成空壳；目录里标为延后，依赖就绪时再迁。
- **采用 dsh-Go 的整套弹层 route（`_AppSheetRoute` + `SheetDragHolds` + 短屏高度策略）**：会用 300+ 行替换现有 20 行的 `showAppSheet`，换来拖拽持有与内页栈；OASX 目前只有一个调用点、也没有"拖走前先问"的页面，先用现有入口 + `SheetNavigator`，出现真实需求再议。
- **把 `pressable` / `ui_trace` 再复制一份到 `component/`**：会得到两份同名实现，主题层继续用旧副本，修 bug 改错文件；而 `ui/themes/` 反向 import `ui/common/` 又被分层守卫拦住，所以归属只能是主题层、组件复用。
- **组件里另写一套样式工具或绕过 exui 链式写法**：`style-system` 已合入，`prefer_exui_chain` 会拦住支持范围内还写原生构造的代码；缺口只能补在 `ui/common/style/` 或 `packages/exui`，并配映射表、等价测试与 lint 条件，不搞第二套。

## 10 验证

文档阶段（本变更）：

- 对照 OpenSpec 结构检查 `proposal.md`、`design.md`、`tasks.md`、`specs/common-components/spec.md` 齐全，`spec` 含 SHALL 与 Scenario（`openspec` CLI 未安装时人工核对）。
- 目录完整性：`catalog/common-components.md` 覆盖 dsh-Go `ui/common/` 全部 46 个文件，处置合计必须等于 46（并入现有 2 + 迁入 `ui/common/component/` 31 + 复用 2 + 不迁 2 + 延后 9）；`catalog/business-components.md` 覆盖 `ui/` 41 个业务域与 `common`（共 42 个一级目录）。
- 展示页覆盖：§11.1 的对照表里，31 个迁入组件、2 个复用组件与 3 类现有入口各自至少出现在一个分类页，没有"无页可去"的组件。
- 迁入以展示页与守卫为验收面，不以业务调用为准：`cd app && flutter test test/arch` 通过（含 `ui/` 不引 `dart:io`）、展示页覆盖表对账通过，即算迁入完成；不要求任何业务域先消费这些组件。
- 轻提示边界：`flutter test test/arch/feedback_boundary_test.dart` 必须通过；`lib/` 中除唯一入口 `ui/common/feedback.dart` 和带 `feedback-boundary: allow-undo` 标记的撤销窗口外，不得直接调用原生 `SnackBar` / `Get.snackbar`。
- 展示页对齐：`design.md` §11、`specs/component-gallery/spec.md` 与 `tasks.md` §4 的目录、类、主题切换入口和依赖方向一致。
- 与 `style-system` 的接口核对（以合入后的 exui 版为准）：`packages/exui` 本地依赖与 `package:exui/exui.dart`、`ui/common/style/` 仅 `style_gap.dart` / `style_animation.dart` 两个缺口适配、`packages/style_lints` 的 `prefer_exui_chain`、映射表 `style-system/styled-widget-mapping.md`、守卫与测试路径（`test/arch/style_boundary_test.dart`、`test/ui/common/style/`）均已写进 design.md §6。

实现阶段（tasks.md 勾选时）：

- 每组组件的验证命令与结果写进 PR 正文，未运行的写「未运行」与原因；样式相关命令沿用 `style-system` 验证矩阵（`flutter test test/arch`、`flutter test test/ui/common/style`、`flutter analyze --no-fatal-infos`）。

## 11 组件展示页（component-gallery）

展示页是组件的“陈列室”，不是组件目录的一部分。它放在 `app/lib/ui/home/component_gallery/`，按分类拆成六个 Page，**全量覆盖**：31 个迁入 `ui/common/component/` 的组件、2 个复用组件（`ui/themes/interaction/` 的 `Pressable`、`UiTrace`）、`ui/common/` 现有唯一入口（`showFeedback`、`showAppDialog` / `showAppSheet` / `showAppMenu`）与表面（`LiquidSurface`、`ThemeSurface`），并提供外观模式与配色的切换入口。六个分类页直接作为 home 二级菜单「组件」分组的条目，不另设单页入口。没有“无页可去”的组件：新增组件先补分类页再合并。

### 11.1 结构树与重要类

```text
app/lib/ui/home/component_gallery/
├─ component_showcase_section.dart    ComponentShowcaseSection / ComponentStateRow（分组容器、状态行）
├─ component_theme_bar.dart           ComponentThemeBar（外观模式/配色切换入口）
├─ component_basics_view.dart         ComponentBasicsView（状态、胶囊、分段、面包屑、搜索）
├─ component_rows_view.dart           ComponentRowsView（行、卡片、标记、磁贴、概览、页头、列表状态文字）
├─ component_feedback_view.dart       ComponentFeedbackView（空态、进度环、尺寸过渡、轻提示与撤销、弹层入口与标题栏、弹层内页栈、放弃修改）
├─ component_layout_view.dart         ComponentLayoutView（折叠、淡入、高亮溢出、边缘淡出、嵌套滚动、安全区、键盘内边距）
├─ component_motion_view.dart         ComponentMotionView（按压、灵动动效、图片显示）
└─ component_risk_view.dart           ComponentRiskView（风险提示与确认、静默开关、许可页入口、UI 追踪）
```

覆盖表（验收清单，逐项对照）：

| 分类页 | 必须陈列的组件 |
|---|---|
| `ComponentBasicsView` | `StatusDot`（各 `StatusTone`）、`StatusChip`、`AnimatedStatusDot`、`CapsuleChoiceChip`、`SegmentedPill` / `PillSegment`、`BreadcrumbRow` / `BreadcrumbCapsule`、`SearchCapsule` / `SearchCapsuleButton`、`RowCheck` / `RowExpandArrow` |
| `ComponentRowsView` | `ListPageRow` / `ListPageCard`（含 `OptionHoverSurface` 单选项悬停）、`RowCheck` / `RowExpandArrow`、`TileGrid` / `FeatureCard`、`OverviewCard` / `OverviewFooter` / `OverviewGlyph` / `OverviewChevron`、`PageHero` / `HeroStat`、`readListStatusText` / `readListHeading`（current / updating / offline / failed） |
| `ComponentFeedbackView` | `EmptyView`、`ProgressHalo`（0 / 中间 / 满 / 不确定）、`SmoothSize`、`showFeedback`（普通 / 长文案 / 带撤销 / 连续调用排队）、`UndoNoticeIntent` / `UndoNoticeLease`（经撤销提示展示）、`showAppDialog` / `showAppSheet` / `showAppMenu`、`SheetTitleBar` / `SheetIconButton` / `SheetSectionLabel`、`SheetNavigator`（弹层内二级页 push / pop）、`DiscardGuard`（脏表单拦返回） |
| `ComponentLayoutView` | `ExpandReveal`、`FadeSlideIn` / `FadeInList`、`Bleed`、`HorizontalEdgeFade` / `EdgeFadeScrollBehavior` / `ScrollEdgeFade`、`OverscrollForwarder`、`SideSafeArea` / `MirroredSideInsets` / `sideInsetOf` / `sideInsetFor`、`EasedKeyboardInset` |
| `ComponentMotionView` | `Pressable`（复用 `ui/themes/interaction/`）、`HoldLift` / `DrawnCheck` / `FluidTextSwap` / `FluidFadeIn` / `RollingCount` / `QuietArc`、`imageForDisplay`（cover / contain、不同解码尺寸） |
| `ComponentRiskView` | `confirmRisk` / `RiskNoticeSheet` / `RiskNotice` / `SilenceToggle`（各 `RiskLevel`）、`registerThirdPartyLicenses`（许可页入口）、`UiTrace` / `uiTrace`（默认关闭） |
| 共用（`ComponentThemeBar` 与各页页头） | `LiquidSurface` / `ThemeSurface`（材质与令牌色板）、外观模式与配色切换 |

| 类 | 含义（一句话） | 耦合接口 |
|---|---|---|
| `ComponentShowcaseSection` / `ComponentStateRow` | 分组容器与“状态名 + 组件实例”的对齐行，只负责排版 | `children` / `label` / `child` 由调用方传入，不绑定任何组件类型 |
| `ComponentThemeBar` | 外观模式与配色的切换条，调用现有设置入口 | 读 `settingsProvider`、`appearanceProvider`、`accentProvider`；经 `showAppMenu` 选择后调 `ThemeRevealHost.run` + `settingsProvider.notifier.setThemeMode` / `appearanceProvider.notifier.selectPreset` |
| 六个分类页 | 按覆盖表逐组件陈列可用状态（默认/选中/禁用/各语义色/进度值/展开收起/弹层形态） | 各自 `@RoutePage(meta: {MainDestination.metaKey: …})` 注册为 `home` 主菜单下的独立路由，`menu_data.dart` 的 home 二级菜单「组件」分组六项与各页 `path` / `routeMeta.id` 一一对应；直接 import `ui/common/component/`、`ui/themes/interaction/` 与 `ui/common/` 现有入口；状态由页面本地 `setState` 持有，不写回业务 provider |

### 11.2 状态陈列规则

- 每个组件至少展示它的主要状态：`StatusTone` 全枚举与紧凑尺寸；受控组件选中/未选中/禁用；进度类 0/中间/满/不确定；布局类展开/收起、动画前后；弹层类打开后的实际形态。
- 状态用组件自身的入参表达，不为展示页另造“假组件”或专用分支；组件本身保持无业务状态。
- 有副作用的交互（`showFeedback`、弹层、菜单、`confirmRisk`、许可页）以按钮触发真实入口，展示页不复制其实现。
- 覆盖表即验收清单：某组件没有出现在对应分类页，视为该页未完成。

### 11.3 主题切换机制

- 展示页切换主题 SHALL 走现有设置入口：`settingsProvider.notifier.setThemeMode`（外观模式）与 `appearanceProvider.notifier.selectPreset`（配色），并用 `ThemeRevealHost.run` 包住变更以复用现有转场；不直接改 `ThemeData`、不自建主题状态。
- 组件颜色、圆角、材质读 `Theme.of(context)` 与 `ui/themes/` 的 `OasxColors.of(context)`，动效读 `AppMotion.of(context)`；设置变更经 Riverpod 传到 `MaterialApp` 后，展示页与其中所有组件一起重绘，不残留旧配色。
- 切换入口放在 `ComponentThemeBar`，六个分类页共用；组件展示区本身只声明状态，不含任何主题选择控件。

### 11.4 文件依赖

```text
component_theme_bar.dart    → state/settings_state.dart + state/appearance_state.dart + ui/themes/theme_reveal.dart + ui/common/app_overlay.dart
component_showcase_section.dart → package:exui/exui.dart + flutter/material.dart
六个分类页                  → ui/common/component/*（组件）+ ui/themes/interaction/{pressable,ui_trace}.dart（复用）
                            + ui/common/{app_overlay,feedback}.dart（副作用入口）+ ui/common/surfaces/*（材质）
                            + ui/themes/*（令牌、AppIcons、AppMotion）+ component_showcase_section.dart
硬约束：
- 展示页位于 ui/home/，属 ui/<域>/ 一层，可 import ui/common/ 与 ui/themes/，不可被 ui/common/ 反向 import。
- 展示页不 import 业务域内部的 state/ 实现细节；只读 settingsProvider / appearanceProvider / accentProvider 的公开接口。
- 展示页不参与组件迁移目录，不计入 catalog/common-components.md 的落点。
- 新增分类页要在 `menu_data.dart` 的 home 分支「组件」分组加条目，并跑 build_runner 重新生成 `app_router.gr.dart`（生成物不手改）。
```
