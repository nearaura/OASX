# dsh-Go 通用组件目录

> 来源：`D:/Project/dsh-Go/app/lib/ui/common/`，共 46 个文件、约 60 个公开组件类（含绘制类），另有入口函数、枚举与 mixin（仓库 AGPL-3.0；`sheet_navigator`、`overscroll_forwarder`、`status_dot` 等带 MIT 文件头，逐文件保留 SPDX 与版权声明，并在 `THIRD_PARTY_NOTICES.md` 增记）。
> 含义取自源码文档注释并压缩成一句话，细节以 dsh-Go 源码为准。
> 处置：**并入现有** = 合并进 OASX 已有唯一入口；**迁入** = 按同名文件落到 `app/lib/ui/common/component/`（通用组件子目录）；**复用** = OASX `ui/themes/interaction/` 已有实现，直接 import、不复制；**不迁** = 沿用 OASX 现有实现，不建占位；**延后** = 依赖尚未落地的业务域或数据，先不建空壳。
> 汇总（合计 46）：并入现有 2 个文件、迁入 31 个文件、复用 2 个文件、不迁 2 个文件、延后 9 个文件。后续通用组件数量以本表处置列为准，新增组件先更新本表再实现。
> 落地状态：31 个迁入文件已全部写入 `app/lib/ui/common/component/`（2026-12-20），验收面是 `app/lib/ui/home/component_gallery/` 的六个分类页；复用项与延后项保持表中处置不变。

## 现有 OASX 落点（`theme` 与 `style-system` 变更已合入）

| 文件 | 现有内容 | 对应 dsh-Go |
|---|---|---|
| `ui/common/app_overlay.dart` | `showAppDialog`、`showAppSheet`、`showAppMenu`（已迁 exui 链式写法；外层不画边、不裁切，圆角由 `LiquidSurface` 读取主题 `cardRadius`） | `app_dialog.dart`（`app_sheet.dart` 的弹层机制不采用） |
| `ui/common/feedback.dart` | `showFeedback`（底部/右上、排队、液态玻璃，已迁 exui 链式写法） | `brief_notice.dart` |
| `ui/common/star_project_link.dart` | `openStarProject`（求 star 提示的打开入口） | 既有业务入口函数，不属于组件目录 |
| `ui/common/surfaces/liquid_surface.dart`、`theme_surface.dart`、`theme_background.dart` | `LiquidSurface`、`ThemeSurface`、`ThemeBody`、`ThemeBackground` | 弹层与卡片表面依赖 |
| `ui/common/layout/`、`ui/common/navigator/`、`ui/submenu/` | `AppTitleBar`、独立页/窗口布局；`MainDestination` 路由元数据契约；一级菜单与子菜单树形导航 | 不属于通用组件目录；子菜单界面与树组件归 `ui/submenu/`，一级菜单留在 `ui/common/navigator/` |
| `ui/common/style/style_gap.dart`、`style_animation.dart` | `WidgetGapStyle` / `TextGapStyle` / `ListWidgetGapStyle` / `TextSpanGapStyle`；`StyleAnimation` / `TextStyleAnimation` / `IconStyleAnimation` | `style-system`（exui 版）已合入的 exui 缺口薄适配；属于写法层，不是组件。链式写法主体是 `packages/exui`（`package:exui/exui.dart`），覆盖范围见 `style-system/styled-widget-mapping.md` |
| `ui/common/component/` | （本次迁入的 31 个通用组件） | 通用组件目录：所有「迁入」组件落这里，不放 `ui/common/` 根层；不含入口、外壳、导航与写法层文件 |
| `ui/themes/interaction/pressable.dart`、`ui_trace.dart` | `Pressable`；`UiTrace` / `uiTrace` | 复用：主题层已有实现（`glass.dart` 在用），组件与展示页直接 import，不复制第二份 |

## A. 弹层与提示（10）

| dsh-Go 文件 | 组件 / 符号 | 含义 | OASX 处置与落点 |
|---|---|---|---|
| `app_dialog.dart` | `showAppDialog` | 全 App 弹对话框唯一入口，用法同 `showDialog`；灵动档下弹出略带回弹、收起缩小淡出 | **并入现有** `ui/common/app_overlay.dart` 的 `showAppDialog`（保留签名） |
| `app_sheet.dart` | `showAppSheet`、`SheetDragHandle`、`SheetHeader`、`SheetGroup`、`kSheetGutter` | 底部弹层统一入口（玻璃、退出方式、固定/内容高度默认不同退出钮）；玻璃弹层顶部的拖把手、标题行、分组卡、弹层留白 | **不迁**：弹层机制沿用 OASX 现有 `showAppSheet`（`showModalBottomSheet` + `LiquidSurface.overlay`），不采用 dsh-Go 的 route / 玻璃 / 拖拽持有 / 短屏策略；外壳部件不迁，要二级页时用 `SheetNavigator` |
| `sheet_dismissal.dart` | `SheetDismissal`、`SheetDismissScope`、`SheetDragHolds` | 弹层退出方式（拖把手或明确的关闭键）与“暂不许拖走”的持有者作用域 | **不迁**：依附 dsh-Go 的弹层 route，现有 `showAppSheet` 不产生该 scope；`discard_guard` 迁入时去掉这层依赖 |
| `sheet_navigator.dart` | `SheetNavigator`、`SheetNavigatorState` | 底部弹层内部的页面栈：进二级页 push、选完 pop，弹层本身不动 | **迁入** `ui/common/component/sheet_navigator.dart` |
| `sheet_title_bar.dart` | `SheetTitleBar`、`SheetIconButton`、`SheetSectionLabel` | 弹层标题行（标题＋关闭/操作圆钮）与分组小标题 | **迁入** `ui/common/component/sheet_title_bar.dart` |
| `brief_notice.dart` | `BriefNotice`（`showBriefNotice`/`showUndoNotice`）、`showBriefNotice`、`briefNoticeBar`、`briefNoticeDuration` | 一条简短确认（已复制/已保存），点一下即消，时长按文字长度 1–2 秒；撤销提示按窗口显示 | **并入现有** `ui/common/feedback.dart`（`showFeedback` 唯一入口）：加可选 `action` 与按长度算的时长（700ms + 30ms/字，CJK 按 2 字，钳 1–2s），带 action 直接顶替不排队；撤销窗口交给 `undo_notice_window.dart`，不新建第二个轻提示入口 |
| `undo_notice_window.dart` | `UndoNoticeIntent`、`UndoNoticeLease`、`publishAfterUndoNotice` | 每个 Messenger 只保留一个撤销提示窗口；新窗口顶掉旧窗口时旧计划立即提交 | **迁入** `ui/common/component/undo_notice_window.dart` |
| `discard_guard.dart` | `DiscardGuard` | 编辑页离开保护：有未保存修改时，返回、手势或拖走弹层先问「放弃修改？」 | **迁入** `ui/common/component/discard_guard.dart`（去掉 `SheetDragHolds`，只拦返回/手势/通知弹回） |
| `risk_notice.dart` | `RiskLevel`、`RiskNotice`、`RiskNoticeSheet`、`RiskChoice`、`confirmRisk`、`SilenceToggle` | 扩大 AI 权限类操作前的风险提示：确认弹层、「不再提示」开关、「问 AI」出口 | **迁入** `ui/common/component/risk_notice.dart`（`RiskNotices` 集中文案表不迁，文案由调用方传入 `RiskNotice`） |
| `usage_privacy_notice.dart` | `showUsagePrivacyNotice` | 用量与隐私说明弹层（条款、声明，按平台差异追加说明） | **延后**（OASX 用量/隐私文案与口径未定） |

## B. 行、列表与筛选（9）

| dsh-Go 文件 | 组件 / 符号 | 含义 | OASX 处置与落点 |
|---|---|---|---|
| `list_page_row.dart` | `ListPageRow`、`ListPageCard` | 列表页统一行（左 32 图形位、主/副标题、右元信息或任意尾部、可选箭头，52/64 高）与卡片容器（圆角读取主题 `cardRadius`，缺省 12；行间不画线） | **迁入** `ui/common/component/list_page_row.dart`（去掉 settings 域 `SettingSpot` / `anchorSpot`，改为入参） |
| `row_marks.dart` | `RowCheck`、`RowExpandArrow` | 行尾标记：选中对勾与展开箭头，按笔画光学对齐右缘，不选中也占同宽 | **迁入** `ui/common/component/row_marks.dart` |
| `breadcrumb_row.dart` | `BreadcrumbRow`、`BreadcrumbCapsule` | 一行横向滚动的面包屑胶囊，自动滚到当前项 | **迁入** `ui/common/component/breadcrumb_row.dart` |
| `tile_grid.dart` | `TileGrid`、`FeatureCard` | 两列磁贴网格（列等宽、同行等高）与功能卡片（图形/图标、标题、说明、角标） | **迁入** `ui/common/component/tile_grid.dart` |
| `overview_card.dart` | `OverviewCard`、`OverviewFooter`、`OverviewGlyph`、`OverviewChevron` | 枢纽页概览卡外壳：头像位、标题、副标题、可选分隔线与状态脚注行 | **迁入** `ui/common/component/overview_card.dart` |
| `page_hero.dart` | `PageHero`、`HeroStat` | 详情页页头：图形、标题、一行状态、2–3 个指标 | **迁入** `ui/common/component/page_hero.dart` |
| `search_capsule.dart` | `SearchCapsule`、`SearchCapsuleButton` | iOS 风格搜索胶囊（填充底、无描边，清除键占 44 位）与“点了去别处搜索”的按钮版 | **迁入** `ui/common/component/search_capsule.dart` |
| `segmented_pill.dart` | `SegmentedPill`、`PillSegment` | 胶囊分段控件：等宽分段、滑块跟随、可拖动吸附，文字永远一行；`PillSegment` 可选 icon，icon 段以 label 作语义/tooltip | **迁入** `ui/common/component/segmented_pill.dart`（去掉 dsh-Go `fx/gooey` 依赖，流体高光退化为主题动效） |
| `capsule_chip.dart` | `CapsuleChoiceChip` | 筛选胶囊：未选淡底、选中墨色实心，横向排列间距 8 | **迁入** `ui/common/component/capsule_chip.dart` |

## C. 状态与反馈（9）

| dsh-Go 文件 | 组件 / 符号 | 含义 | OASX 处置与落点 |
|---|---|---|---|
| `status_dot.dart` | `StatusTone`、`StatusDot` | 状态语义枚举（业务枚举映射到此）与状态圆点（busy 呼吸；颜色不是唯一信号，旁边总配文字） | **迁入** `ui/common/component/status_dot.dart` |
| `status_chip.dart` | `StatusChip`、`AnimatedStatusDot` | 带色点的小胶囊（淡彩底、同色相深字，换状态渐变）；圆点渐变版 | **迁入** `ui/common/component/status_chip.dart` |
| `empty_view.dart` | `EmptyView` | 空态/加载失败/“还没有”的唯一设计形态：圆形图形、一行标题、可选说明、至多一个按钮，居中 | **迁入** `ui/common/component/empty_view.dart` |
| `progress_halo.dart` | `ProgressHalo` | 首装解包用的安静进度环：细环＋渐变弧＋缓慢呼吸光；不确定态为旋转短弧 | **迁入** `ui/common/component/progress_halo.dart` |
| `read_list_status.dart` | `readListStatusText`、`readListHeading` | 刷新时放在既有标题/副标题里的安静状态文字，不新增行、不做进度动画 | **迁入** `ui/common/component/read_list_status.dart`（`ReadListStatus` 枚举由 OASX 侧定义，不搬 dsh-Go `state/read_list_cache.dart`） |
| `smooth_size.dart` | `SmoothSize` | 关闭动画时不启动的 `AnimatedSize` 包装 | **迁入** `ui/common/component/smooth_size.dart` |
| `streaming_cursor.dart` | `StreamingCursor` | 流式输出末尾的呼吸竖线光标（`WidgetSpan`，随换行，不破坏选字） | **延后**（随 ai-chat 域） |
| `think_glyph.dart` | `ThinkGlyph` | 思考图标：两道交叉轨道＋中心点，思考中慢转 | **延后**（随 ai-chat 域） |
| `typing_indicator.dart` | `TypingIndicator` | 等待首个 token 的思考光球指示（20 号，一行字高） | **延后**（随 ai-chat 域） |

## D. 布局、滚动与动效（10）

| dsh-Go 文件 | 组件 / 符号 | 含义 | OASX 处置与落点 |
|---|---|---|---|
| `pressable.dart` | `Pressable` | 可点内容的按压缩放（0.97）回弹，滚动中延迟出现，不越过 1 | **复用** `ui/themes/interaction/pressable.dart`（已存在、`glass.dart` 在用），不复制；组件与展示页直接 import |
| `bleed.dart` | `Bleed` | 让一行的点按高亮比内容左右各宽出指定值，内容本身仍贴列边 | **迁入** `ui/common/component/bleed.dart` |
| `edge_fade.dart` | `HorizontalEdgeFade`、`EdgeFadeScrollBehavior`、`RenderHorizontalEdgeFade` | 横向滚动区两端还有内容时淡出 24；给 Markdown 横向滚动统一套用 | **迁入** `ui/common/component/edge_fade.dart` |
| `scroll_edge_fade.dart` | `ScrollEdgeFade` | 弹层滚动体上下边缘的柔和淡出（有内容可滚时才出现） | **迁入** `ui/common/component/scroll_edge_fade.dart` |
| `overscroll_forwarder.dart` | `OverscrollForwarder` | 嵌套纵向滚动到头后，把剩余拖动交给外层列表 | **迁入** `ui/common/component/overscroll_forwarder.dart` |
| `side_insets.dart` | `sideInsetOf`、`sideInsetFor`、`SideSafeArea`、`MirroredSideInsets` | 左右系统安全区对称处理（取左右较大值），横屏/挖孔下内容仍居中 | **迁入** `ui/common/component/side_insets.dart`；删掉 `import 'dart:io'` 与 `Platform.operatingSystem == 'ohos'` 分支（OASX 不支持鸿蒙，`import_direction_test` 规则 4 禁止 `ui/` 引 `dart:io`） |
| `expand_reveal.dart` | `ExpandReveal` | 展开/收起：高度从上往下长＋内容淡入，收起先淡出再收高，完全收起才移除子树 | **迁入** `ui/common/component/expand_reveal.dart` |
| `fade_in.dart` | `FadeSlideIn`、`FadeInList` | 首次出现淡入并上移 8，兄弟项按 30ms 错开（最多 8 项），每组只播一次 | **迁入** `ui/common/component/fade_in.dart` |
| `fluid_bits.dart` | `HoldLift`、`DrawnCheck`、`FluidTextSwap`、`FluidFadeIn`、`RollingCount`、`QuietArc` | 灵动档小动效：长按抬起、描线对勾、文字交叉淡变、数字滚动（支持 `%` 后缀）、安静弧线；标准档退化为普通 Widget | **迁入** `ui/common/component/fluid_bits.dart` |
| `keyboard_motion.dart` | `EasedKeyboardInset` | 键盘弹出/收起的过渡内边距 | **迁入** `ui/common/component/keyboard_motion.dart` |

## E. 图片、图形与系统（8）

| dsh-Go 文件 | 组件 / 符号 | 含义 | OASX 处置与落点 |
|---|---|---|---|
| `display_image.dart` | `imageForDisplay` | 按显示尺寸为 `BoxFit.cover` 生成解码目标，裁剪轴不拉伸变糊 | **迁入** `ui/common/component/display_image.dart` |
| `feature_tile.dart` | `FeatureTile`、`TilePalette`、`TilePainter`、`GlassTint` | 九个头部功能的大图形，跟随主题色与 8 个 identity 色相；`GlassTint` 把玻璃图形换算到目标强调色 | **延后**（随 OASX 功能目录与图形定稿） |
| `feature_tile_shapes.g.dart` | `FeatureKind`、`TileTone`、`TileShape`、`TileLayer`、`TileArt`、`DuotoneTiles`、`GeometricTiles` | 由 `tool/make_feature_tiles.py` 从 SVG 生成的功能图形数据（生成物，不手改） | **延后**（随 `feature_tile`） |
| `tool_glyph.dart` | `ToolGlyphs`、`ToolGlyph` | DSH 工具名到视觉类别、图标、默认中文动词的映射，及工具类别小图标块 | **延后**（随 ai-chat 与 OASX 工具目录） |
| `ui_trace.dart` | `UiTrace`、`uiTrace` | UI 交互/性能追踪探针，只收尺寸、布尔与固定事件名，不碰文本、路径和凭据 | **复用** `ui/themes/interaction/ui_trace.dart`（已存在，含 `OASX_UI_TRACE` / `OASX_UI_NO_BLUR`），不复制 |
| `third_party_licenses.dart` | `registerThirdPartyLicenses` | 在 `main()` 注册随包发布的第三方代码、素材与库许可，供许可页列出 | **迁入** `ui/common/component/third_party_licenses.dart`，但内容按 OASX 依赖与 `THIRD_PARTY_NOTICES.md` 重写：删掉 dsh-Go 的 HAP / WebRTC / `assets/licenses/*.md` 分支与 `import 'dart:io'`，OS 判断改用 `defaultTargetPlatform` 或调用方传入的 `os` 参数，`main()` 调一次 |
| `field_paste.dart` | `FieldPaste`（mixin） | 输入框粘贴：Android 读系统剪贴板，鸿蒙走自带粘贴授权读取并提示失败原因 | **延后**（OASX 剪贴板通道与鸿蒙支持落地后） |
| `ask_ai.dart` | `askAi`、`askAiQuestion`、`AskAiButton`、`AskAiLink` | 「问 AI」入口：页顶栏玻璃圆钮与弹层底部文字键，把问题带回对话输入条 | **延后**（随 ai-chat / ai-assistant 域） |

## 迁入时的适配点

- 去掉业务耦合：dsh-Go 版本中出现 `state/`、业务模型或固定文案的地方改为入参或回调。具体：`list_page_row` 去掉 settings 域的 `SettingSpot` / `anchorSpot`，`segmented_pill` 去掉 `fx/gooey` 依赖（退化为主题动效），`discard_guard` 去掉 `SheetDragHolds`，`read_list_status` 的状态枚举由 OASX 侧定义。
- 文案：本变更不接 l10n。OASX `ui/` 现在是硬编码中文（`app/lib/l10n/` 只有 `String.tr()` 扩展，没有 `context.l10n`），dsh-Go 的词条直接落成中文字面量或入参，将来统一接 l10n 再替换。
- 许可：dsh-Go 仓库为 AGPL-3.0，`sheet_navigator`、`overscroll_forwarder`、`status_dot` 等文件带 MIT 头；逐文件保留 SPDX 与版权，并在 `THIRD_PARTY_NOTICES.md` 增记本次迁入项与基准提交。
- 只读 `ui/themes/` 的令牌与 `AppMotion` 档位；颜色、圆角、时长不另写常量。
- 样式写法按已合入的 `style-system` 用 exui 链式方法（`package:exui/exui.dart`）：把 dsh-Go 的 `Padding(...)` / `DecoratedBox(...)` / 文字样式等按映射表改成 `.paddingAll(...)` / `.paddingSymmetric(...)` / `.decoratedBox(decoration: ...)` / `.opacity(...)` / `.align(...)` / `.clipRRect(...)` / `.textColor(...)` 等，列表用 `.row` / `.column` / `.stack` / `.toWrap`。`prefer_exui_chain` 支持范围内的原生构造改用链式；范围外的参数组合、业务/材质组件、布局占位、同名自定义类型放行，可保留原生构造并在映射表登记缺口。
- exui 缺口（`animate` 作用域、部分手势组合、`TextSpan` 属性等）用 `ui/common/style/` 的 `StyleAnimation` / `WidgetGapStyle` 等薄适配，或修 `packages/exui`；先补适配、等价测试（`app/test/ui/common/style/`）、映射表登记与 lint 条件，再在组件中使用；不另建样式框架或令牌。
- 文件与类名保持 dsh-Go 原名（`Dsh` 前缀按 `theme` 变更规则改 `Oasx`），方便对照源码与后续同步修复。
- 每迁完一组同步本表的处置与落点列；`feature_tile_shapes.g.dart` 这类生成物不手改，迁入时连生成工具说明一起保留。
