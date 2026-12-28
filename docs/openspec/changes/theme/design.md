# Design

## Context

直接从 `D:/Project/dsh-Go` 复制主题系统源码并改为 OASX 命名，包括模型、主题相关状态、视觉计算和渲染部件；不参照需求重新实现。不使用 Mix。复制实现作为迁移起点，后续按 OASX 的产品职责逐步调整字段与行为。本次排版调整以第 6–9 节为准。保留旧 OASX 几何与图标、限制液态玻璃区域及不提供主题编辑器，仍是明确的产品约束。

## Goals / Non-Goals

建立可切换、可导入主题的统一样式系统。保留现有骨架和 Material 输入、焦点、无障碍行为；不做主题编辑器，不复制 dsh-go 的页面布局；设置页的分组卡片结构按 [add-wallpaper-background](../add-wallpaper-background/design.md) 的「设置 UI」执行。

## Decisions

### 1. 视觉依据

[polish-guide.md](polish-guide.md) 定义 OASX 打磨规范，沿用 dsh-go 的具体配色推导与视觉原则；旧页布局、间距、字号及图标以 [legacy-baseline.md](legacy-baseline.md) 为准；卡片圆角由主题 `cardRadius`（缺省 12）统一提供，模态圆角共用同一令牌。复制范围、命名规则、代码目录和渲染接入见 [code-structure.md](code-structure.md)。

### 2. 能力范围

| 分区 | 内容 |
|---|---|
| 配色 | 明暗／系统；预设／自定义色相／壁纸取色；强调色与中性色推导、对比度约束 |
| 语义色 | 正文、次要文字、边框、链接、成功、警告、危险、信息；气泡、输入框、代码块及语法高亮 |
| 材质 | glass、paper、flat、outlined；透明度、模糊、描边、高光和阴影 |
| 背景 | 图片、动图、渐变、光晕、程序化纹理；仅作主题参数，不另建背景子系统 |
| 排版与形状 | UI／阅读／标题／代码字体，圆角与角型；旧页默认字号层级与几何值保持基线 |
| 组件 | 顶栏、卡片、状态标签、任务、日志、表单、图表；聊天气泡、输入框、发送键、代码块、角色标签 |
| 空态与动效 | 新对话主视觉、问候与建议卡；按压、切换、展开，遵循系统减少动画设置。页面切换转场不在主题范围，见 [骨架的页面切换转场](../skeleton/design.md#5-动效与反馈) |

普通 glass 是磨砂材质，不是液态玻璃。液态玻璃只作用于所有弹层的容器表面、窄屏底部导航栏（`GlassTabBar.bottom`）和宽屏顶部横排一级导航胶囊；宽屏顶部胶囊与窄屏底栏使用同一个 `liquid_glass_widgets` 模板并保持库 demo 的玻璃、指示器、按压与切换效果一致。弹层中的每个按钮不再各套一层。普通页面、任务卡、日志、桌面导航（除宽屏顶部一级导航胶囊）等不得使用液态玻璃。宽屏左侧与顶部横排都保留 AppBar；顶部横排删除 `OASX · XXX` 标题文字字段并在 logo 右侧放入按内容定宽的胶囊，所有模式的 AppBar 高度均保持既有值，不在本次主题覆盖内。玻璃参数随同一主题配色变化，避免另起一套颜色与字号。

### 3. 配色与覆盖顺序

默认使用暮紫预设：浅色主色 `#755D9F`、背景 `#F3EEFC → #F9F6FB`、面色 `#F5F2FC`；深色主色 `#BAA7DE`。默认模式跟随系统，配色可在设置中切换。雾蓝保留为中性色推导基准。

沿用 dsh-go 的生效顺序：

- 未启用主题包时，使用当前选择的预设、自定义色或壁纸色。
- 启用主题包后，由包内配色、材质及其缺省规则决定外观；上一次普通配色、自定义色和壁纸色均不参与包的解析。同一个包不能因启用前选了不同配色而产生不同结果。
- 启用主题包时保留上一次普通配色的设置，供退出包后恢复；保留设置不等于让它继续生效。选择预设、自定义色或壁纸色时退出主题包。
- 明暗模式独立于上述选择；普通材质设置不能覆盖已启用包的材质。

六套预设使用 dsh-go 的具体色阶；主题包按其种子色、显式覆盖及推导规则生成颜色，不能只搬显式颜色而遗漏缺省推导。对比度调整沿用 dsh-go 的 OKLCH 规则；正文与底面至少 4.5:1，强调色／必要控件边界与底面至少 3:1，透明表面验证合成色。具体规则见 polish-guide.md。

主题包不得覆盖旧页布局尺寸、间距和默认字号层级。字体家族可变，但需要核对换行与内容密度；新聊天页面的排版参数不强套到旧业务页。卡片、中屏抽屉和模态弹窗（对话框、菜单、底部弹层）的圆角统一读取主题 `cardRadius`（缺省 12），主题包可覆盖；原旧 OASX 卡片固定 12 的兼容覆写已删除。`LiquidSurface` 的缺省圆角同样跟随 `cardRadius`；`AppShape.xl` 的 28 只用于输入条（composer）和最外层容器。卡片与模态圆角由主题控制，其他旧版几何约束不受主题参数覆盖；显式控件保留 10。颜色和材质可由主题控制。图标保留旧映射。

### 4. 主题包与外观设置

采用 dsh-go schema 1 的配色、表面、排版、形状、组件、空态六分区，字段类型、枚举、默认值、函数签名与解析行为以原实现为起点，排版分区按第 7 节收窄。保留纸墨书卷、竹韵青瓷、极夜终端、落樱手账、琥珀咖啡馆，以及默认玻璃主题。品牌内容替换为 OASX，旧页布局、间距与文字层级遵守前述基线。

主题包包含配置与引用的图片／字体。字段、枚举、数值范围、素材规则与包结构按 dsh-go 校验，禁止路径穿越。安装完成后才切换；失败保留当前主题并显示原因。只允许继承内置主题，导出时展开继承。OASX 新增业务令牌独立声明；旧页布局、间距和字号层级不得通过包覆盖，卡片圆角由 `cardRadius` 主题形状令牌统一控制。

外观设置提供模式、配色、材质和主题包选择及导入导出；子菜单图标样式入口及本轮只作用于子菜单的范围见 [submenu 设计](../submenu/design.md#submenu-icon-style)，子菜单独立填充度见 [submenu 设计](../submenu/design.md#submenu-surface-settings)。自定义壁纸展开后提供卡片填充程度。卡片填充程度按浅／深分别保存，默认跟随当前主题；它属于外观偏好，存在 `ui.appearance` 的 `cardFillLight` / `cardFillDark`，不随壁纸删除或更换消失，也不写入 `ui.wallpaper`。拖动时只更新草稿，松手才写入；调整后只覆盖卡片填充透明度，不改描边、圆角或主题包的其它材质参数。自定义色相滑杆也遵守同一写入节奏，拖动中不改外观设置、松手才提交。壁纸取色只在平台提供系统强调色时出现，系统颜色变化后刷新。不做 JSON 编辑、字段编辑或主题制作工作室。

### 5. 复制与保留规则

复制范围内的类、主题相关状态、字段、枚举、函数及默认行为原则上保留，包括暂时没有调用的部分。已明确的 OASX 产品决策可以调整复制实现，本次例外为第 7 节的字段退役与字体应用暂停、第 8 节的两档字重，以及本节下段的页面切换转场。不得以没有主题编辑器、聊天页未实现或当前只需部分颜色为理由删减模型、元数据、复制方法、颜色令牌 API、相等判断、序列化或渲染能力。

不提供主题编辑器入口，不代表删除主题系统里可供编辑器使用的通用能力。品牌文字和素材改为 OASX；旧页布局与字号约束在对应页面和部件消费处落实，不通过改变模型类型、默认值或解析规则实现。必要的平台适配保持原功能语义，具体落点见 code-structure.md。

页面切换转场是明确的例外：不复制 dsh-go 的 `AppPageTransitionsBuilder`、`CardOrigin` 及其横向推入、边缘跟手、预测返回和卡片展开；OASX 页面切换采用 [骨架的页面切换转场](../skeleton/design.md#5-动效与反馈)。主题只保留时长、曲线和减少动效令牌；`ui/themes/page_transitions.dart` 是 OASX 自研的无、翻转、淡入淡出和共享轴实现，样式由外观设置里的「页面切换动画」选择，具体行为归骨架规范。

### 6. 字体的平台差异

#### 6.1 背景：旧实现把字体交给了系统

旧实现在 `lib-bak/config/theme.dart:38-51` 用一份**全空的** `TextTheme`，只 `.apply(fontFamily: 'LatoLato')`，再交给 `useSystemChineseFont(brightness)`。展开后是"Material 2021 字阶 + Lato 负责拉丁 + 系统负责中文"：字号字重全部来自 Material 默认，字体家族只覆盖了拉丁，中文落到 `chinese_font_library` 的回退链（`system-font` → `sans-serif` → 苹果系 → 小米系 → `Microsoft YaHei`）。

当时观感没问题，是因为它**没有要求统一**：Lato 只有 Regular 一档，中文由各平台自己给，差异被"反正每台机器都长自己那样"掩盖掉了。代价则是：界面上从来没有一个确定的字体，同一份代码在 Windows 是雅黑、在 MIUI 是 MiSans、在 Mac 是苹方，没人能说出"OASX 用的是哪套字"。

迁移到主题包后，这个隐式链暴露成缺陷：`legacy_theme.dart` 建基底时没有中文回退链，`wide.dart` 又把它覆盖成 `['sans-serif']`，中文于是落到 Skia 的平台兜底。子菜单与正文不一致还涉及第 9 节的组件字体快照，具体字重匹配需用渲染结果核验。

#### 6.2 现象：`system` 不指向同一个字体

`system` 的含义是"让平台自己挑"，六端挑出来的结果不同：

| 平台 | UI 正文字体 | 中文 |
|---|---|---|
| Windows | Segoe UI | Microsoft YaHei；受系统语言影响，日文环境可能取 Meiryo／Yu Gothic |
| macOS | SF Pro（San Francisco） | PingFang SC |
| iOS | SF Pro | PingFang SC |
| Android | Roboto | AOSP 为 Noto Sans CJK SC；国产 ROM 换成 MiSans／OPPO Sans／vivo Sans／HarmonyOS Sans |
| Linux | 由 fontconfig 决定，常见 DejaVu Sans／Cantarell／Ubuntu | Noto Sans CJK；未安装时中文显示为方框 |
| Web | Flutter 引擎自带 Roboto，不跟随操作系统 | 由 Flutter Web 引擎的字体回退服务选择并加载中文字体 |

由此产生三条约束：

- **同主题不可能各端同观感。** 字面大小、行高、可用字重都不同，某一端的截图不能当作其他端的验收依据；平台验证按各端分别记录。
- **字体可用字重随平台与字体而变。** 本次由应用主动统一到 400／700 两档，规则见第 8 节。Flutter 可以表达其他字重，最终字形取决于字体资源及后端匹配。
- **Web 使用引擎字体回退。** 默认 Roboto 与中文回退字体由 Flutter Web 的字体加载机制处理，需要单独验证资源请求与离线行为。

因为目标是"OASX 有自己的字体"，而不是"各处跟随系统"，这个现象本身就是待解决的问题，不是可以接受的前提。

#### 6.3 决策：六端显式声明

六端全部显式声明族名，不依赖 `system` 的隐式解析；声明后系统缺失该族时才走回退链。按第 8.2 节决定，UI 拉丁主字体统一为随包的 **Lato**（Regular 400／Bold 700），中文沿用系统回退链，不再让各平台拉丁字体不同。

| 平台 | UI 拉丁族 | 中文回退链 | 等宽链 |
|---|---|---|---|
| Windows | `Lato` | `Microsoft YaHei` → `SimSun` | `JetBrainsMono` → `Consolas` → `Microsoft YaHei` |
| macOS | `Lato` | `PingFang SC` → `Hiragino Sans GB` → `Songti SC` | `JetBrainsMono` → `Menlo` → `PingFang SC` |
| iOS | `Lato` | `PingFang SC` → `Hiragino Sans GB` | `JetBrainsMono` → `Menlo` → `PingFang SC` |
| Android | `Lato` | `Noto Sans CJK SC` → `Source Han Sans SC` → `sans-serif` | `JetBrainsMono` → `monospace` |
| Linux | `Lato` | `Noto Sans CJK SC` → `WenQuanYi Zen Hei` → `sans-serif` | `JetBrainsMono` → `DejaVu Sans Mono` |
| Web | `Lato` | 使用 Flutter Web 引擎默认中文回退 | 打包的 `JetBrainsMono`，中文使用引擎回退 |

几点说明：

- **Lato 随包发布。** `app/assets/fonts/Lato-Regular.ttf`（400）与 `Lato-Bold.ttf`（700），SIL Open Font License 1.1；六端含 Web 都从资源包加载，不依赖本机安装。旧 `app/assets/Lato-Regular.ttf` 已移入 `assets/fonts/`。
- **中文显式声明。** 原生端显式给出中文回退链，让有雅黑／苹方／Noto 的机器落到同一套字形；厂商自带字体不参与判断，跨端不靠 ROM 默认。
- **等宽固定打包。** 中文回退只补注释里的汉字，代码与日志数字保持等宽；Web 中文由引擎回退。
- **平台表不改字号。** 字体族／回退链之外的 platform 差异一律不允许，字号、字重、行高、字距见第 8 节。

**声明不等于保证。** 族名不存在时系统静默回退，所以这张表的实际效果是"在具备该字体的设备上统一"；Lato 与 JetBrainsMono 随包加载不受此影响，中文仍需按平台验证回退结果。

#### 6.4 Windows 字体安装记录（2026-12-13）

从注册表 `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts` 读取已安装族：

- 存在 `Segoe UI`、`Microsoft YaHei`、`Microsoft YaHei UI`、`Consolas`。
- 缺失 `Roboto`、`Noto Sans CJK SC`、`PingFang SC`、`Menlo`。

注册表记录只证明字体安装情况。应用仅请求 Regular（400）与 Bold（700），实际中文渲染效果在 Windows 运行验收。
iOS、Android、Linux、Web 未实测；Android 可用本机 MuMu 模拟器（x86 镜像）补一次，iOS／macOS 无环境。

### 7. 令牌范围：11 → 4

#### 7.1 背景：这 11 个字段原本为谁设计

dsh-go 的主题包里，排版是 4 个选字角色加 7 个数值令牌：`readingScale`、`readingLineHeight`、`headingScale`、`readingLetterSpacing`、`headingLetterSpacing`、`headingWeight`、`codeScale`。

这套设计服务于它自己的场景：**以长文聊天为主的产品**。倍率、行高、字距直接影响长时间阅读的舒适度，而 dsh-go 没有独立的"阅读设置"面板，所以这些参数被放进主题包，让一套主题同时表达配色和阅读手感。

OASX 的情况不同：页面是任务台、日志、表单和列表，主要动作是扫读和操作，不是连续阅读；字号层级另有约束——`legacy-baseline.md` 规定旧业务页保持既有字号，主题不得改动。换句话说，这套系统里"怎么排版"已经有人负责了。

#### 7.2 问题：7 个数值令牌在本仓库没有落点

复制过来之后，这 7 个字段处于三种无效状态：

1. **没有消费者。** 全仓只有 `themed_content.dart` 的三个示例组件读 `readingScale`／`readingLineHeight`／`codeScale`，而这三个组件没有任何业务页面引用。等于定义了、也解析了，但界面上没人用。
2. **一旦接入就违反基线。** 若把它们映射进全局 `TextTheme`，旧页字号、行高立刻改变，正是 `legacy-baseline.md` 禁止的。
3. **与统一字重策略重复。** `headingWeight` 允许 300–900，本次应用统一只使用 400／700，标题层级由字阶负责。

本次将数值排版职责收回应用字阶，移除主题包中的对应参数。

#### 7.3 决策：只保留 4 个选字角色

`ThemeTypographySpec` 只保留 4 个选字字段：

| 字段 | 默认 | 说明 |
|---|---|---|
| `uiFont` | `system` | 整个界面的默认字体 |
| `readingFont` | `system` | 正文、聊天内容 |
| `headingFont` | `system` | 标题 |
| `codeFont` | `JetBrainsMono` | 代码 |

以下 7 个字段从模型、序列化与校验中全部移除：`readingScale`、`readingLineHeight`、`headingScale`、`readingLetterSpacing`、`headingLetterSpacing`、`headingWeight`、`codeScale`。

排版职责划分如下。

| 问题 | 由谁回答 |
|---|---|
| 这套主题用哪套字？ | 主题包（4 个选字角色） |
| 这一层文字多大、行距多少？ | 字阶与 `legacy-baseline.md`（基线） |
| 聊天页想调大字号、放松行距？ | 后续的阅读偏好设置，不进主题包 |

最后一条是明确的边界：阅读舒适度是**用户偏好**，同一个人换主题时不该重置它；而主题是**外观选择**。dsh-go 把两者塞进同一个包，是因为它没有单独的偏好入口；OASX 有外观设置，就应该分开。等聊天页真正需要时再加"阅读"分组，用设置项表达，改 schema 不会重来。

这是 OASX 逐步调整 dsh-go schema 的第一步。第 4、5 节的复制保留规则对本节明确列出的调整让位，后续字段变化逐项说明用途、兼容行为与消费者迁移。

#### 7.4 后果与兼容

- **旧包能读。** 已导出的 JSON 仍带那 7 个键，解析时列入"已退役键"跳过，其余未知键仍按原规则报错；导出不再写入，也不做反向补写。旧包导入后按统一字阶渲染，再导出时丢弃退役参数。原先受标题倍率、字距或字重影响的外观允许随此决策变化。
- **阶段内不应用。** 4 个选字字段照常解析、随包存取，但当前不参与渲染：`applyThemePackTypography` 保留签名、直接返回入参，界面字体由 6.3 的平台表提供，包括旧页、弹层、阅读与代码样式。后续启用字体角色时，统一修改各角色消费者并验证。
- **内置主题需要清理。** `paper` 的 `headingWeight: 600`、`amber-cafe` 的 700 等取值随字段一起删除；所有引用退役字段的样式计算、示例组件和测试同步移除对应读取，删除后标题使用基底字阶及第 8 节的字重规则。

### 8. 两档字重

全应用只有 400 与 700 两个可用档位，吸附规则：**500 及以下归 400，600 及以上归 700**。

600 是应用选择的分界，用于保留原有常规与强调文字的分组。此规则独立于具体字体的中间字重匹配。

吸附统一各平台请求的字重，具体视觉粗细仍受字体影响。Segoe UI 等多字重字体也只请求 400／700。

实施覆盖 `TextTheme`、组件主题、`AppType` 样式工厂及业务中显式指定的静态字重。只变换根 `TextTheme` 无法覆盖局部 `TextStyle`，需搜索并同步替换局部 100–900 档位。保留原本未指定的字重以继续继承。主题切换动画中的字重插值沿用 Flutter 行为。

副作用需要接受：Material 2021 的 display／headline 默认是 w400，吸附后标题不会自动变粗，层级只靠字号与颜色——与旧版观感一致。若要求标题统一变粗，在 `app_theme.dart` 给 display／headline 显式写 `w700`，不改吸附规则。

### 8.1 字号令牌与跨端一致

**真源顺序固定为：令牌 → 主题 → 组件 → 页面／部件。** 每一层只能引用上一层，不得跨层写死字号或另起一套值。令牌在 `AppType` 里声明：`fontSizeCaption=11`、`fontSizeSmall=12`、`fontSizeBody=14`、`fontSizeTitle=16`、`fontSizeHeadline=20`、`fontSizePageTitle=24`、`fontSizeHero=28`、`fontSizeDisplay=36`，字重 `weightRegular=400`、`weightBold=700`；`AppType.textTheme` 只能由令牌组合，`buildLightTheme`／`buildDarkTheme` 和组件主题只能读角色，页面只能读主题或组件角色。

业务界面字号令牌为 **11／12／14／16／20／24／28／36** 八档：`caption 11` 仅用于 `labelSmall`（通知卡片小字、角标、时间戳等微标签）；`small 12` = `bodySmall`／`labelMedium`；`body 14` = `bodyMedium`／`titleSmall`／`labelLarge`；`title 16` = `bodyLarge`／`titleMedium`；`headline 20` = `headlineSmall`／`titleLarge`；`pageTitle 24` = `headlineMedium`（页面大标题；旧登录标题 24 收进此档）；`hero 28` = `headlineLarge`／`displaySmall`／`displayMedium`；`display 36` = `displayLarge`。旧页其余档位（32／45／57）不进入业务字阶；旧页只核对过两处显式例外：登录标题 24／粗体、日期时间选择器 16／17。Material 2021 的 `labelSmall` 11 在旧业务页未显式使用（旧调度器「下次运行」小字是 `labelMedium` 12），现作为受控小字档仅留给 `labelSmall`。角色字重统一 400，700 只用于明确强调。核对明细见 [legacy-baseline.md](legacy-baseline.md)。

主题包不得改变字号：只能选择字体族，不能覆盖字号或提供倍率字段；旧包里的 `readingScale`／`headingScale` 等数值字段按第 7 节退役忽略、导出丢弃，任何字号都必须来自上面的固定令牌。

以下三条是硬约束：

1. **布局一致。** 宽屏、中屏、窄屏必须使用同一组字号、字重、行高和字距。布局层不得覆盖标题或正文字号；自绘标题栏与 `AppBar` 必须共用同一个标题角色，不得像当前 `wide.dart` 那样单独传 `TextStyle(fontSize: 16)` 或只让一处走组件主题快照。
2. **平台一致。** Windows、macOS、iOS、Android、Linux、Web 必须使用同一套字号、字重、行高和字距。平台差异只允许来自第 6.3 节的字体族与回退链，任何端都不得单独缩放字号或改字重。
3. **日志正文一致。** 日志正文在所有布局（宽／中／窄）、所有方向与所有平台统一为同一角色，字号固定 `14` 档；不得沿用旧实现按横竖屏在 14 与 12 之间切换，也不得因按钮或组件主题快照改变字重和字距。
4. **普通文字不超过子菜单字号。** 子菜单项目前统一为 `14` 档；一般情况下正文、列表项、说明、按钮、表单、弹层内容等不得超过子菜单的字体大小（`14` 档）。`16` 档只用于页面／区块标题与顶栏标题，不用于普通信息文字。

验收时用同一套基准文本在三种布局、动态文字缩放与明暗主题下比对，再按平台验证字体族与回退；字号、字重、行高或字距随布局、方向或系统变化即为不通过。

### 8.2 字体回归老 OASX 与单一字体入口

字体族按老 OASX：UI 拉丁主字体为 Lato Regular（400）与 Lato Bold（700），文件位于 `app/assets/fonts/Lato-Regular.ttf`、`Lato-Bold.ttf`（OFL 1.1），随包发布；中文沿用旧 `chinese_font_library` 思路的系统回退链（Windows `Microsoft YaHei`、Apple `PingFang SC`、Android／Linux 系统 CJK 回退）。平台字体表只声明字体族与回退链，不再把 Windows 拉丁改成 Segoe UI，也不改字号、字重、行高、字距。

**单一字体接口。** 现状把 dsh-go 的 `AppType.textTheme` 与老的 `Typography.material2021`（经 `legacyPageTheme`）变成两套赋值，加上 `app_theme.dart` 的组件字体快照，同一界面按来源出现两套字号／字重，必须收口为一个入口：

- `AppType`（`typography.dart`）是唯一字体与字阶定义、也是唯一装配入口；`AppType.textTheme` 是唯一角色表，业务页面、组件主题、`legacyPageTheme` 只能读它，不得再生成第二套 `TextTheme`。
- `buildLightTheme`／`buildDarkTheme` 直接以 `AppType.textTheme` 为基底，叠加字体族、颜色与两档字重；删除 `legacyPageTheme` 里用 `Typography.material2021` 重新生成 TextTheme 的分支，以及只覆盖部分样式的临时重建逻辑。
- 组件主题（AppBar、按钮、Chip、Dialog、ListTile、SnackBar、Tooltip、Badge、PopupMenu、SearchBar、TabBar、NavigationBar 等）必须在最终 TextTheme 确定后从它派生，或直接继承 `Theme.textTheme`；禁止在 `app_theme.dart` 固化 fontSize／height／fontWeight 快照，也不允许业务页面再写 11／12／14／16／20／24／28／36 以外的常用字号覆盖。
- 主题包的四个字体角色接口（第 7 节）继续保留解析与存取；渲染阶段仍暂不应用。单一入口不删除这部分能力。

字号采用 8.1 的 `11／12／14／16／20／24／28／36` 令牌（11 仅 `labelSmall`），对照表与旧页例外见 [legacy-baseline.md](legacy-baseline.md)。标题栏所有路由统一使用 `16` 档同一标题角色，详见第 8.1 节与 legacy-baseline.md。

**`legacyPageTheme` 是待删除的过渡层，不承载字体。** 真源只有设计主题系统（`AppType` + `buildLightTheme`／`buildDarkTheme`），不是多一个中间层。`legacyPageTheme` 里与字体有关的代码（重新生成 `TextTheme`、基于 `Typography.material2021` 的第二套字阶、重建按钮／SnackBar／Tooltip／Badge 字体的辅助函数）已经删除，不得再补回任何 `textTheme`、字号、字重、行高、字体族或组件字体重建逻辑。剩余的非字体旧页约束（透明背景、图标尺寸、导航轨透明）只作临时兼容，后续逐项迁回设计主题系统并逐步删除 `legacyPageTheme` 本身。

### 9. 组件主题中的字体快照

`app_theme.dart` 在构建主题时把 `textTheme.labelLarge` 等**值**写入 `textButtonTheme`、`snackBarTheme`、`tooltipTheme`、`badgeTheme`、`elevatedButtonTheme`、`filledButtonTheme`、`appBarTheme.titleTextStyle` 等 `textStyle`。这些字体快照会脱离最终 `TextTheme` 独立生效，导致同一界面出现两套字体；不能在 `legacyPageTheme` 里再重建一份字体来对冲。

组件允许继承默认字体时，移除组件主题里重复设置的字体属性。需要自定义字号等参数时，在最终主题的 `textTheme` 确定后由它派生对应组件样式，并保留颜色、状态与几何设置，不自建另一套字体值。普通 `TextStyle` 和 `WidgetStateProperty` 无法自动读取后来替换的 `ThemeData.textTheme`。核对所有显式 `textStyle` 与 `titleTextStyle`，包括 outlinedButton、appBar、chip、dialog、listTile、popupMenu、searchBar 等。

测试通过实际组件验证普通页与旧页中的字体族、回退链及最终字重，并覆盖明暗切换和主题包切换。保留必要的自定义字号时不得超出 11／12／14／16／20／24／28／36 令牌与子菜单上限规则。

## Risks / Trade-offs

- 液态玻璃在不同渲染后端表现不同：六平台分别验证；不支持的渲染路径使用同配色的普通磨砂表面，保留可用操作。
- 透明度影响可读性：校验实际合成色，文字阅读区优先保证对比度。
- 主题包涉及文件与字体：先校验后安装；Web 使用浏览器存储，不复用 dart:io 路径。

## Migration Plan

先复制 dsh-go 主题系统并完成命名及必要平台适配，再替换现有主题实现和 Mix 接入，最后接入页面、液态玻璃并核对旧版基线。暂未接入的聊天样式与空态等主题实现完整保留，不在本变更实现聊天业务。原有验证只说明旧实现的结果，不能作为复制迁移已经完成的证据。

## 已知偏差

当前代码仍含 Mix 接入和自行重写的模型、状态及配色实现；字段类型、默认值、函数与 dsh-go 尚有差异，不能视为已完成复制迁移。

**主题包没有完全接管渲染来源，尚未与 dsh-go 对齐。** dsh-go 在选包时也保留普通配色设置，区别在于有效配色优先从包生成。OASX 当前仍向主题解析传入普通配色与壁纸色：壁纸色可以覆盖包的种子色，未指定种子色的包会使用先前预设兜底，中性色另有与预设及包 id 耦合的特判。界面还继续显示普通材质设置，不能据此判断包当前生效的材质。

修复应隔离普通主题与主题包的生效来源，并保留普通选择的恢复能力；不能通过清空历史选择代替。对照依据为 dsh-go 的 `AppearanceController.selectThemePack`、`accentProvider` 和 `AppAccent.fromThemePack`；对应代码位置及实施方案维护在 code-structure.md。此处记录的是未修复的实现偏差，不是允许偏离 dsh-go 的设计决定。

**页面切换转场已替换。** 当前实现提供 OASX 的无、翻转、淡入淡出和共享轴，默认选中淡入淡出，不再使用 dsh-go 的横向推入、上一页左移变暗、边缘跟手、预测返回钩子和 `CardOrigin` 卡片展开；外观设置里提供样式选择，见 [骨架的页面切换转场](../skeleton/design.md#5-动效与反馈)。
