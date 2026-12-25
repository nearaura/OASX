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
| 日志正文 | 横向 `titleSmall`，竖向 `bodySmall`；重构后统一为同一档，见下 | `component/log/log_widget.dart` |

`config/theme.dart` 使用 Material 3 TextTheme，相关角色没有显式指定字号，并应用 `LatoLato` 与系统中文字体处理。按 Material 2021 字阶展开并逐项核对旧代码后，旧页实际只用到三档字号，以及两处显式例外：登录标题 24、日期时间选择器 16／17。

| 档位 | 对应角色 | 旧页用途 |
|---|---|---|
| `11` | `labelSmall` | 旧页未显式使用（旧调度器小字是 `labelMedium` 12）；现作为受控小字档，仅用于通知卡片小字、角标、时间戳等微标签 |
| `12` | `bodySmall`、`labelMedium` | 说明、元信息、下次运行时间、任务设置按钮、导航入口标签 |
| `14` | `bodyMedium`、`titleSmall`、`labelLarge` | 正文、日志正文（横向）、任务名称、列表行、按钮文字 |
| `16` | `bodyLarge`、`titleMedium` | 页标题、顶栏路径、调度器／运行中／队列中／等待中／日志标题 |
| `20` | 无直接旧角色（取 dsh-go `headlineSmall` 20；老 Material 的 22／24 已分别落到 24） | 卡片／弹层大标题、中间展示档 |
| `24` | `headlineSmall`（老 Material 24） | 页面大标题；旧登录标题显式 24 收进此档 |
| `28` | `headlineMedium`（老 Material 28）；dsh-go `displaySmall` 28 | Hero、欢迎大字 |
| `36` | `displaySmall`（老 Material 36）；dsh-go `displayLarge` 36 | 启动门／空态／安装完成大字 |

Material 2021 的其余档位（`headlineLarge` 32、`displayMedium` 45、`displayLarge` 57，以及 `titleLarge` 22）不进入业务字阶；Material 组件默认带出的样式不在旧页作者指定范围内。令牌固定为 11／12／14／16／20／24／28／36 八档（11 仅 `labelSmall`，主字阶 12／14／16，大字号仅 20／24／28／36），不再新增档位；主题包不得覆盖字号或倍率，只能选择字体族。依赖顺序固定为令牌 → 主题 → 组件 → 页面，不允许跨层写值。

在三档之上按第 8 节吸附到 400／700 后，旧页这些角色实际约为 400（旧版 Lato 只有 Regular，雅黑中文也是常规），700 只用于明确强调。

**Material 2021 与 dsh-go `AppType.textTheme` 字阶对照（迁移取舍依据，采用老 OASX 一列）：**

| 角色 | 老 OASX（Material 2021） | dsh-go `AppType.textTheme` | 差异 |
|---|---|---|---|
| displayLarge / Medium / Small | 57 / 45 / 36，w400，高 1.12–1.22 | 36 / 32 / 28，w300（OASX 改成 w400），高 1.2–1.25 | dsh-go 小很多 |
| headlineLarge / Medium / Small | 32 / 28 / 24，w400，高 1.25–1.33 | 26 / 22 / 20，w600（OASX 改成 w700），高 1.3–1.35 | 字号小 4–6px，但明显加粗 |
| titleLarge / Medium / Small | 22 / 16 / 14，w400 / w500 / w500，高 1.27–1.5 | 18 / 16 / 14，w600→700，高 1.4–1.45 | 字号持平或更小，字重更重 |
| bodyLarge / Medium / Small | 16 / 14 / 12，w400，高 1.5 / 1.43 / 1.33 | 16 / 14 / 12，w400，高 1.65 / 1.55 / 1.5 | 字号相同，行高大约大 8%–13% |
| labelLarge / Medium / Small | 14 / 12 / 11，w500，高 1.43 / 1.33 / 1.45 | 14 / 12 / 11，w600→700 / 700 / 400，高 1.4 / 1.35 / 1.35 | 字号相同，明显更粗 |

取舍：字号与行高按老 OASX（Material 2021）一列；dsh-go 的 15／13／13.5／17 等显式覆盖和 w600／w700 标题层级不进入常用字阶，仅保留 400／700 两档用于明确强调。

**字体族与字重（按老 OASX）：**

- 拉丁主字体回归 Lato Regular（400）与 Lato Bold（700），文件为 `app/assets/fonts/Lato-Regular.ttf`、`app/assets/fonts/Lato-Bold.ttf`，随包发布；原 `app/assets/Lato-Regular.ttf` 已移到 `assets/fonts/`。Lato 采用 SIL Open Font License 1.1。
- 中文沿用系统回退链（旧 `chinese_font_library` 思路）：Windows `Microsoft YaHei`，Apple `PingFang SC`，Android／Linux 使用系统 CJK 回退；不再在 Windows 把拉丁改用 Segoe UI。
- 平台字体表只负责字体族与回退链，不改字号、字重、行高、字距。

**跨布局、跨平台与日志正文约束：**

- 宽屏、中屏、窄屏三种布局必须使用同一组字号、字重、行高和字距；布局不得覆盖标题或正文字号（例如自绘标题栏与 `AppBar` 必须使用同一标题角色），也不得按布局传入不同的 `titleStyle`／`fontSize`。
- Windows、macOS、iOS、Android、Linux、Web 六端必须使用同一套字号、字重、行高和字距；平台差异只允许体现在第 6.3 节的字体族与回退链，不允许某端单独改字号或字重。
- 日志正文不再按横竖屏或布局切换角色：所有布局、方向与平台统一为 `14` 档（旧横向 `titleSmall` 的字号），字重、行高、字距也保持同一角色值。
- 普通文字上限为子菜单字号：子菜单项目前统一 `14` 档，一般情况下正文、列表项、说明、按钮、表单、弹层内容等不得超过子菜单的字体大小；`16` 档只用于页面／区块标题与顶栏标题，不用于普通信息。
- AppBar／标题栏在所有出现标题栏的页面（Skeleton 宽、中、窄布局，Windows 自绘的独立页登录／引导与存储错误页）共用一个标题角色：`16` 档，字号、字重、行高、字距一致；不允许某条路由单独传入 `titleStyle` 或改走另一套 `AppBar` 快照样式。Gate 启动门与非 Windows 整页提示原本不设标题栏，维持原设计，不为凑一致额外添加。
- `legacyPageTheme` 是待逐步删除的过渡层，不得包含任何字体逻辑（`textTheme` 重赋值、`Typography.material2021` 第二套字阶、组件字体重建）；字体唯一真源是设计主题系统。

字体家族统一采用老 OASX 策略：拉丁 Lato Regular／Bold，中文走系统回退链。更换字体族不能自动改变已确认的默认字号与层级。功能树中的字号、密度自定义是另一个能力：若支持，应明确区分用户主动调整与默认基线，具体覆盖优先级尚未确定。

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

旧总览普通 Card 未显式指定 shape，使用 Material 3 默认圆角。当前项目 Flutter SDK 的 material/card.dart 中普通 Card 默认圆角为 12；这项为源码核对值，旧运行环境未完成复现。迁移时核实后以 12 作为默认基线，不改用 dsh-go 的 20。旧页卡片、通用 `GlassSurface(card)`、新组件系统卡片、设置分组卡、中屏抽屉与模态弹窗统一读取主题 `cardRadius`（缺省 12），主题包可覆盖；原旧页固定 12 的 `legacyPageTheme` 兼容覆写已删除。显式设置的任务按钮、参数及服务器表单容器圆角仍为 10，两者不可混同。
