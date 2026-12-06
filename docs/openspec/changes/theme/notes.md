# 主题方向讨论记录

日期：2026-12-06

本文记录当前讨论，供后续梳理主题方案使用；尚未形成完整提案、规格或实施计划。当前只记录需求，不修改实现。

## 已确认的方向

- 样式使用 Mix 实现。
- 主题视觉以 dsh-go 为目标，要求实现和它一样的主题效果。不能仅理解为借用主色或做一个相似的配色。
- 保留旧 OASX 的按钮图标。
- 保留旧 OASX 的整体布局和布局间距。
- 保留旧 OASX 的卡片尺寸及卡片之间的间距。

总体方向：在旧 OASX 的布局、尺寸、间距和按钮图标基础上，用 Mix 实现 dsh-go 的主题视觉。

## 参考来源

dsh-go 本地仓库：`D:/Project/dsh-Go`。

### 设计文档

- `docs/design/page-design.md`：页面骨架、导航、间距、圆角、动效与手机/平板布局。
- `docs/design/polish-guide.md`：控件的视觉与交互细节。
- `docs/design/settings-ia.md`：设置页的信息分组和入口。
- `docs/design/rendering.md`：聊天内容与 Markdown 渲染规则。
- `docs/design/theme-packs.md`：主题包字段与行为。

### 实现入口

- `app/lib/ui/theme/`：颜色、字体、形状、材质、动效和主题组装。
- `app/lib/ui/common/`：消费主题参数的页面与控件组件。
- `app/lib/themes/theme_pack.dart`：主题包模型、解析与内置主题。
- `app/lib/themes/theme_pack_validator.dart`：主题包与素材校验。
- `app/lib/themes/theme_library.dart`：主题导入、保存、加载与导出。
- `app/lib/state/appearance_state.dart`、`app/lib/app.dart`：外观选择和全局应用。
- `app/lib/ui/settings/appearance/`：主题编辑与管理界面。

这些是参考入口，不代表 OASX 已决定照搬其目录、状态管理、主题包协议或全部功能。

## 待对照画面确认

- dsh-go 的具体主题、明暗模式及代表页面，需要对照实际画面确定，不能自行选一种当作用户已确认。
- 配色、材质、背景、字体、圆角、控件质感等，需要结合画面逐项梳理。
- 已确认：重构后的对应页面必须保持旧 OASX 的布局、尺寸与间距；dsh-go 的主题参数不能覆盖这些几何约束。
- 圆角、按钮外形、图标尺寸、字体变化带来的排版影响尚未逐项确定。
- “保留旧 OASX 风格”目前明确到按钮图标、布局、尺寸和间距；尚未决定是否还需要单独提供旧版配色主题。
- 是否支持主题包导入导出、编辑器、多套主题及其实施顺序，尚未讨论定稿。

## 旧 OASX 的证据状态

- 已查看用户提供的总览页截图：`outputs/oasx旧截图.png`（实际文件名没有连字符），图像尺寸为 1186 × 793 像素。
- `app/lib-bak/` 保留旧实现，可以核对按钮图标、布局、卡片尺寸与间距。
- 后续应结合旧截图和旧代码确认具体值，不凭印象重新设计，也不将 dsh-go 的聊天页面布局直接套到 OASX。

## 旧总览页的布局与间距基线

以下值来自 `app/lib-bak/` 旧实现，单位为 Flutter 逻辑像素；截图的物理像素不能未经缩放核对直接当作 dp。重构后的对应页面需要保持相同几何关系，改用 Mix 不构成调整间距的理由。

### 页面结构

- `views/layout/desktop.dart`：顶栏之下依次为导航栏、树菜单、占满剩余空间的内容区。
- `views/layout/appbar.dart`：Windows 顶栏声明的首选高度为 50；这是代码配置，不将其直接等同于截图中可见标题栏的实际高度。
- `views/nav/view_nav.dart`：导航栏 `minWidth: 48`，这是最小宽度，不是固定实测宽度；实际宽度还受标签和 NavigationRail 默认布局影响。底部添加、设置按钮区底部 padding 为 10。
- `views/nav/tree_menu_view.dart`：桌面树菜单内容宽 180，卡片 margin 为 0，卡片外底部 padding 为 10。
- `views/overview/overview_view.dart`：横向总览左侧任务列固定宽 300，右侧日志占剩余宽度；不是两列等分。等待卡片通过 Expanded 填满左列剩余高度。

### 卡片与内容尺寸

| 部位 | 旧实现的明确值 | 来源（相对 `app/lib-bak/`） |
|---|---|---|
| 调度器、运行中、队列中、等待中卡片 | margin 左 10、上 0、右 10、下 10；相邻卡片纵向间隔 10 | `views/overview/overview_view.dart` |
| 任务卡片可用宽度 | 300 宽任务列扣除左右 margin 后为 280 | 同上 |
| 调度器内容 | 高 48，左右 padding 各 8 | 同上 |
| 运行中卡片内容 | 上、左、右 padding 各 8，底部 0；高度随内容 | 同上 |
| 队列中卡片内容 | 上、左、右 padding 各 8，底部 0；内部列表高 140，不是整张卡片高 140 | 同上 |
| 等待中卡片内容 | 四边 padding 各 8，列表填充剩余空间 | 同上 |
| 任务行 | 行底部 padding 10；名称与时间纵向排列，设置按钮靠右 | `views/overview/taskitem_view.dart` |
| 任务设置按钮 | padding 0；约束最大宽 100、最大高 30；圆角 10。最大宽不是固定宽 | 同上 |
| 日志整体 | 横向总览右侧 margin 10；与任务卡片之间的横向间隔由任务卡片右 margin 10 提供 | `views/overview/overview_view.dart` |
| 日志工具栏卡片、日志内容卡片 | margin 仅底部 10；工具栏与正文间隔 10 | `component/log/log_widget.dart` |
| 日志工具栏 | 外层高度约束 48，内部 padding 8 | 同上 |
| 日志正文 | 内容 padding 10，每条日志上下 padding 各 1 | 同上 |

竖向总览另有既有规则：调度器、运行中、队列中、等待中、日志依次排列；等待卡片外层最大高 200，日志外层最大高 500，日志外 margin 左、上、右各 10。来源同为 `views/overview/overview_view.dart`。当前截图只证明桌面横向画面，竖向效果尚未对照截图。

### 必须保留的图标

| 用途 | 旧图标及明确尺寸 |
|---|---|
| 首页、脚本入口 | `Icons.home_rounded`、`Icons.play_circle` |
| 添加、全局设置 | `Icons.add`、`Icons.settings` |
| 调度启停 | `Icons.power_settings_new_rounded` |
| 日志自动滚动 | `Icons.flash_on` / `Icons.flash_off`，20 |
| 日志复制 | `Icons.content_copy_rounded`，18 |
| 日志清空 | `Icons.delete_outlined`，20 |
| 日志折叠（其他启用此功能的界面） | `Icons.expand_more` / `Icons.expand_less`，20 |

来源：`views/nav/view_nav.dart`、`views/overview/overview_view.dart`、`component/log/log_widget.dart`。未显式指定尺寸的图标不能擅自记成已核实的固定尺寸。

### 重构后的落实要求

- 对应总览页保持上述布局顺序、固定列宽、伸缩关系、卡片宽度、内外边距及工具栏尺寸；不套用 dsh-go 的页面留白或卡片间距。
- 用 Mix 表达这些几何参数；主题视觉变化时仍保持几何基线一致。
- 卡片圆角、Divider 高度与厚度、按钮默认最小宽度、触控区域、导航栏实际宽度等部分来自 Flutter 默认值，旧代码没有全部写死。迁移时需要对照旧运行画面核实，不能直接采用 Mix 或新控件的默认值并宣称一致。
- 截图确认的是总览页，不代表其他页面的间距已全部核实；其他对应页面继续以旧实现为准逐页核对。
- 后续验证在相同窗口大小、显示缩放和文字缩放下对照旧截图，检查卡片边界、列宽、按钮位置与内容密度；本轮仅核实旧代码与参考图，未运行新旧界面对比。

## 当前工作边界

先梳理和记录，暂不修改代码，不开始主题实现，不将未确认项写成既定决策。
