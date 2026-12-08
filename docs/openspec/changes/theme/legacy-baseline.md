# 旧 OASX 视觉基线

临时迁移对照：主题开发完成、数值落实到实现及验证后删除本文件，并清理引用；不得因此删除已落实的视觉约束。

重构后的对应页面保持以下默认布局、间距、图标和文字层级。参考图：`outputs/oasx旧截图.png`；新设计参考：`docs/assets/figma/light_mode.svg`、`light_mode_glass.svg`。

## 旧总览页的布局与间距基线

以下值来自 `app/lib-bak/` 旧实现，单位为 Flutter 逻辑像素；截图的物理像素不能未经缩放核对直接当作 dp。重构后的对应页面需要保持相同几何关系，复制 dsh-go 的主题实现不构成调整间距的理由。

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
- 在对应页面与部件中保留这些几何参数；主题视觉变化时仍保持几何基线一致。
- 卡片圆角、Divider 高度与厚度、按钮默认最小宽度、触控区域、导航栏实际宽度等部分来自 Flutter 默认值，旧代码没有全部写死。迁移时需要对照旧运行画面核实，不能直接采用复制来的主题或新控件的默认值并宣称一致。
- 截图确认的是总览页，不代表其他页面的间距已全部核实；其他对应页面继续以旧实现为准逐页核对。
- 后续验证在相同窗口大小、显示缩放和文字缩放下对照旧截图，检查卡片边界、列宽、按钮位置与内容密度；本轮仅核实旧代码与参考图，未运行新旧界面对比。

## 旧 OASX 的文字层级基线

已核对总览页相关旧代码的样式角色：

| 内容 | 旧文字样式 | 来源（相对 `app/lib-bak/`） |
|---|---|---|
| 顶栏路径文字 | `titleMedium` | `views/layout/title.dart` |
| 调度器、运行中、队列中、等待中标题 | `titleMedium` | `views/overview/overview_view.dart` |
| 日志工具栏标题 | `titleMedium` | `component/log/log_widget.dart` |
| 任务名称 | `labelLarge` | `views/overview/taskitem_view.dart` |
| 下次运行时间 | `labelMedium` | 同上 |
| 任务设置按钮文字 | `bodySmall` | 同上 |
| 导航入口标签（正常列表分支） | `labelMedium` | `views/nav/view_nav.dart` |
| 日志正文 | 横向 `titleSmall`，竖向 `bodySmall` | `component/log/log_widget.dart` |

`config/theme.dart` 使用 Material 3 TextTheme，相关角色没有显式指定字号，并应用 `LatoLato` 与系统中文字体处理。因此这里只确认角色及相互层级，不把某版 Flutter 的默认字号当成已实测值。迁移时还需核实旧运行环境下的字号、字重、行高和字体回退，在接入复制来的主题后保持对应排版效果。

字体家族是否更换仍待讨论，但更换不能自动改变已确认的默认字号与层级。功能树中的字号、密度自定义是另一个能力：若支持，应明确区分用户主动调整与默认基线，具体覆盖优先级尚未确定。

## 从 skeleton 迁入的旧版样式参考

以下资料从 `skeleton/design.md` 迁入，集中由 theme 维护。与上文重叠的总览、日志数值合并到上文，下面保留其他页面及全局参考。旧配色仅作历史记录，不代表新版默认配色；尺寸和文字层级沿用已确认的旧版基线。

| 位置 | 旧版取值 | 源码 |
|---|---|---|
| 全局配色 | Material 3。明暗主题共用种子色 `#6750A4`。页面与导航轨浅色背景 `#FFFBFF`，深色背景 `#313033`。 | [全局主题](../../../../app/lib-bak/config/theme.dart#L34) |
| 全局字体 | `Lato-Regular.ttf`，注册名 `LatoLato`。原生端通过 `useSystemChineseFont` 处理中文，Web 使用 `sans-serif` 回退。 | [字体策略](../../../../app/lib-bak/config/theme.dart#L79) |
| 桌面骨架 | 初始窗口 `1200 × 800`，Windows 自绘标题栏高 `50`，二级树菜单宽 `180`。 | [窗口](../../../../app/lib-bak/service/window_service.dart#L18) · [标题栏](../../../../app/lib-bak/views/layout/appbar.dart#L30) · [树菜单](../../../../app/lib-bak/views/nav/tree_menu_view.dart#L25) |
| 参数表单 | 内容最大宽 `700`，外层左右及底部内边距 `10`，容器圆角 `10`，单项底部间距 `8`。 | [参数容器](../../../../app/lib-bak/views/args/args_view.dart#L28) · [参数行](../../../../app/lib-bak/views/args/args_view.dart#L104) |
| 登录表单 | 标题字号 `24`、粗体。左右留白 `20`，首字段上方 `5`，后续字段上方各 `20`，提交按钮上方 `40`。 | [登录标题与表单](../../../../app/lib-bak/views/login/login_view.dart#L63) |
| 设置页 | 主题和语言分组内边距 `5`，部分入口最小宽 `180`。语言选择器圆角 `10`、最大高 `40`。 | [设置分组](../../../../app/lib-bak/views/settings/settings_view.dart#L15) · [语言选择器](../../../../app/lib-bak/views/settings/settings_view.dart#L80) |
| 后端管理页 | 内容左右内边距 `10`、纵向项间距 `6`，表单容器圆角 `10`。 | [页面间距](../../../../app/lib-bak/views/server/server_view.dart#L36) · [表单容器](../../../../app/lib-bak/views/server/server_view.dart#L95) |


## 卡片圆角补充

旧总览普通 Card 未显式指定 shape，使用 Material 3 默认圆角。当前项目 Flutter SDK 的 material/card.dart 中普通 Card 默认圆角为 12；这项为源码核对值，旧运行环境未完成复现。迁移时核实后固定，不改用 dsh-go 的 20。显式设置的任务按钮、参数及服务器表单容器圆角为 10，两者不可混同。
