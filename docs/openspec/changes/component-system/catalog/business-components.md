# dsh-Go 业务组件清单

> 来源：`D:/Project/dsh-Go/app/lib/ui/<域>/`（仓库 AGPL-3.0，部分文件带 MIT 头；复制代码时逐文件保留 SPDX 与版权，并在 `THIRD_PARTY_NOTICES.md` 登记）。
> 含义取自源码文档注释首句，只做摘录；未写注释的组件只列名字。
> 本清单是各业务域实现时的参照，不是 OASX 必须逐类照搬的验收表。声明式组件（`chat/dsh_ui/`、`plugins/view/` 的 JSON 组件树）不在本清单范围。
> 业务域组件同通用组件一样，按已合入的 `style-system`（exui 链式写法，`package:exui/exui.dart`；缺口薄适配在 `ui/common/style/`）编写界面代码，受 `prefer_exui_chain` 与样式守卫约束。文案按 OASX 现状用中文字面量，不在本次接 l10n。

## 域总览

| 域 | 公开 Widget 类 | 职责 |
|---|---|---|
| `access` | 9 | 系统能力接入：挑选要让应用使用的能力、逐项开启引导与汇总，以及手机模式相关入口。 |
| `account` | 9 | DeepSeek 账号：账号资料、钱包、充值与退出，以及 API Key 区块。 |
| `agents` | 12 | 子代理与团队：代理头像/行、子代理树、血缘摘要、标题槽位与团队页。 |
| `bots` | 44 | DS Bot 与群聊：机器人列表与详情、房间/群聊会话、审批、记忆、安装与工作文件夹。 |
| `chat` | 152 | AI 对话：聊天页、消息与气泡、输入条、工具/思考过程行、各类卡片、Markdown/代码/diff/Mermaid 渲染、媒体查看、用量与 Dock。其中 `dsh_ui/` 是声明式组件（OASX 不迁）。 |
| `common` | 60 | 通用组件：见 `catalog/common-components.md`，此处不重复列。 |
| `community` | 4 | 社区：社区页、插件行、群组行与群组弹层。 |
| `companion` | 30 | 伙伴：伙伴对话与气泡、语音、记忆、任务、名册、房间舞台与人物设定。 |
| `cordis` | 3 | Cordis 动态插件：插件页、插件行与详情弹层。 |
| `engine` | 13 | 本机引擎：状态环、启停操作、实时日志、诊断导出、Linux 分区与重置提示。 |
| `engine_settings` | 42 | 引擎设置：按 schema 生成的字段行、字段弹层、分组/折叠与各命名空间设置页。 |
| `features` | 29 | 全部功能与工具页：功能目录、定时任务、作业输出、技能、会话导出、预设编辑与权限页。 |
| `files` | 10 | 文件与工作区浏览：文件页、路径、面包屑、搜索字段、文件表与条目行。 |
| `forum` | 27 | 论坛：首页、话题、帖子正文/引用/图片、搜索、通知、头像与分类标签。 |
| `fx` | 14 | 特效绘制：光束、液态玻璃块、金属字、声波环、思考光球与图像生成占位。 |
| `launch` | 8 | 开屏：自定义开屏编辑、预览、覆盖层、背景与标记。 |
| `modes` | 3 | 界面模式切换（原生/网页）：模式键、模式弹层与启动切换。 |
| `notify` | 11 | 通知与后台网络提示：横幅、提示层、药丸与宿主。 |
| `onboarding` | 20 | 首次引导：欢迎、运行位置选择、本机安装、连接、API Key、外观与能力接入步骤。 |
| `pets` | 15 | 桌宠：宠物设置、气泡、预览、选择器、舞台与精灵绘制。 |
| `phone` | 43 | 手机操控设置：主控屏、权限/应用名单、自检、手机技能详情与编辑、操作记录、解锁确认，以及鸿蒙的系统操作页。 |
| `plugins` | 61 | 插件：已安装列表、市场、详情/信任、配置页、插件视图渲染器、原生面板与座位/岛。 |
| `providers` | 22 | 模型渠道：渠道列表/详情/表单、模型选择、模型上下文与订阅渠道登录。 |
| `remote` | 14 | 远程主机：主机列表、配对、SSH 主机表单、网络详情、中继、会话备份与远程网页。 |
| `replay` | 4 | 运行回放：回放列表、回放页、头部与作用域。 |
| `safe_mode` | 7 | 引擎安全模式与救援：失败卡、恢复动作、横幅与设置项。 |
| `session` | 15 | 会话详情：概览、面板、产物、轨迹/改动/进度/上下文/子代理/文件页签与文件预览。 |
| `settings` | 79 | 设置：总览与搜索、各组设置页、主题/外观/壁纸、媒体服务、诊断、后台引导与系统权限。 |
| `share` | 17 | 分享面板：卡片、图片页、链接页、文件页、二维码、模板与开关。 |
| `share_code` | 11 | 分享码：导入、插件/个人资料分享面板、二维码页、校验与预览。 |
| `share_hosted` | 4 | 托管链接：链接列表页、行、设置磁贴与管理入口按钮。 |
| `shell` | 39 | 骨架：主壳、页面框、玻璃圆钮、会话抽屉与列表、搜索页、侧栏与自适应布局。 |
| `speech` | 16 | 语音通话：通话页、状态、计时、字幕、按键与光效。 |
| `star` | 4 | Star 提示：对话框、图片、平衡文本与宿主。 |
| `tavern` | 77 | 酒馆：角色、世界书、预设、正则、脚本、快速回复、会话、草稿、渠道、舞台、Live2D、视觉小说、导入导出、打包与用量。 |
| `terminal` | 7 | 终端：终端页、屏幕、键盘、状态栏与卡片外壳。 |
| `theme` | 11 | 主题渲染部件：背景、玻璃表面、遮盖、转场与动效作用域（OASX 已在 theme 变更迁到 ui/themes/ 与 lib/themes/）。 |
| `update` | 4 | 更新：启动检查、更新弹层、设置磁贴与徽章。 |
| `wallpaper` | 4 | 壁纸：背景、编辑页、预览页与示例聊天。 |
| `web` | 10 | 网页版：网页首页、本地网页屏、WebView 页、模式切换入口与承载壳。 |
| `workshop` | 33 | 创意工坊：浏览/已安装列表、详情、发布表单、草稿与上传、举报与条目行。 |
| `workspace` | 5 | 工作区：目录选择弹层、目录浏览器、切换器与设置页。 |

## access（9）

系统能力接入：挑选要让应用使用的能力、逐项开启引导与汇总，以及手机模式相关入口。

| 组件 | 含义 |
|---|---|
| `AccessHeader` | Top of a step, drawn as `OnboardingHeader` is (52 tile, 22, title, 6, one line), with an optional counter leve… |
| `AccessFeatureRow` | A feature to pick: line icon · name over what it needs · checkbox. |
| `AccessItemTile` | An item with where it stands: 已开启 / 未开启 / 已去设置 / 去设置. |
| `AccessActions` | The buttons under a step: the one thing to do, and under it the quiet ways on in equal halves (or one, full wi… |

无注释的组件：`AccessPickPage`、`AccessSummaryPage`、`AccessWalk`、`PhoneModeSheet`、`AccessItemPage`

## account（9）

DeepSeek 账号：账号资料、钱包、充值与退出，以及 API Key 区块。

| 组件 | 含义 |
|---|---|
| `AccountPage` | 账号: the DeepSeek account of the on-device engine (profile, wallets, top-up, sign-out; the browser sign-in othe… |
| `ApiKeySection` | 「API Key」: the key saved in the app (replace / clear) and, when set, its balance. |
| `ApiKeyTile` | The saved DeepSeek API Key, masked; opens "replace / clear", or the key page when there is none. |
| `AccountAvatar` | Round profile picture; falls back to the name's first character, or a person glyph when only a masked phone/em… |
| `SignInStatus` | Halo, title and one calm sentence for a running (or just finished) sign-in. |
| `SignInActions` | Actions under [SignInStatus]: reopen / copy the link while the browser step is pending, and always a way out. |
| `SignInFailureCard` | Inline, dismissible explanation of the last failed sign-in. |
| `AccountTile` | Settings row for the DeepSeek account: avatar, name and masked contact when signed in, otherwise a sign-in pro… |
| `AccountFacts` | Three plain facts about account sign-in, on the account page and in onboarding. |


## agents（12）

子代理与团队：代理头像/行、子代理树、血缘摘要、标题槽位与团队页。

| 组件 | 含义 |
|---|---|
| `AgentAvatar` | 智能体的头像:按名字固定一只 Libraries.dev 小机器人(形状、颜色跟主题色), 运行中会跳动干活,其余时候是一帧静止画面。「+3」这种余数仍是一个圆里写字。 |
| `AgentRow` | 一个智能体的一行(谱系和团队成员共用):左头像、标题(可带小标签)、 副标题,右边状态胶囊和 ›;不能点的行在 › 的位置留白,胶囊仍在一列。 |
| `SubagentRow` | 谱系里的一行:缩进表示层级。 |
| `SubagentTreeCard` | 一棵谱系:直接下级在前,下级的下级缩进跟在各自下面(都展开;默认委派深度 只有一层,深树很少见)。 |
| `LineageSummary` | The tree's header facts as a quiet one-liner with a state dot. |
| `HeaderLeadSlot` | The left key: [menu] (the drawer), or 「‹ 上级对话」 in a subagent conversation. |
| `HeaderTitleText` | The title pill's first line: a subagent conversation is named by the task its parent gave it (its creation lab… |
| `HeaderTrailingSlot` | The right side: the agents capsule (when there is one), then [trailing] (the model chip) except in a subagent … |
| `HeaderBackKey` | 「‹ 上级对话标题」:回到派出这个子代理的对话。 |
| `HeaderAgentsKey` | The agents capsule: the team (members) when the Agent Teams bundle is on, else the subagents (「N 个子代理」; on a p… |

无注释的组件：`LineageSheet`、`TeamPage`

## bots（44）

DS Bot 与群聊：机器人列表与详情、房间/群聊会话、审批、记忆、安装与工作文件夹。

| 组件 | 含义 |
|---|---|
| `BotAlertsHost` | Draws nothing. |
| `BotAvatar` | Round avatar: the Bot's photo, else a little bot of its own (see [mascot]). |
| `BotMonogram` | The initial on a soft tint of the Bot's color, centered optically. |
| `RoomAvatar` | A group: its first two members, the second over the first's lower right. |
| `BotChatHeader` | Three floating chrome-glass pieces, like the chat's own header: back, a title pill (the face, the name, one li… |
| `BotChatFrame` | The page: the transcript fills the space between the header (floating over it) and the bottom column (cards, e… |
| `BotErrorSlot` | An error over the composer, or nothing. |
| `BotTranscript` | The transcript, newest at the bottom; scrolling up to the oldest row asks for the page before. |
| `BotTimeLine` | 「14:05」 between messages far apart. |
| `BotEventLine` | A quiet centred line: something that happened, not something said. |
| `BotReplyText` | A Bot's words in its own chat: bare full-width Markdown, like the chat's replies; long-press copies or selects… |
| `GroupMessage` | One message in a group: the speaker's face and name on the first of a run, then the text beside the face's col… |
| `BotTypingLine` | 「Writer 正在输入…」 under the last message while a member speaks. |
| `BotUserMessage` | The person's message. |
| `BotQuestionCard` | A question card from `ask_user`: the options as capsules (one or several), an own answer when the Bot allows i… |
| `BotViewCard` | A view card from `show_view` that waits: its text, then the first thing to answer (options, a confirmation or … |
| `BotModelCard` | A Bot that waits for its model before it greets. |
| `CardCloseKey` | The ✕ at the end of a card's title row, the size of the title's icon so the two line up. |
| `BotColorPicker` | A row of round swatches; the picked one wears a ring. |
| `BotRecordPage` | The current part of a Bot's chat in the chat's own list: every tool call and step, read only. |
| `BotFileTextBody` | The Host may return only a prefix; never infer completeness from its length. |
| `BotMentionPicker` | The glass popover over the composer, like the chat's own `@` panel. |
| `MentionKey` | The composer's left key in a group: the same 40 circle as the chat's ＋, so it mirrors the send key; it starts … |
| `BotPendingCard` | Owns pending-answer state for one Host, boot, Bot Session and card. |
| `BotRow` | A Bot: avatar (with a dot while it works), name with a 「主」 tag, its last words or what it is doing, the time a… |
| `RoomRow` | A group chat: members stacked, its name, the last line or who works. |
| `UnreadBadge` | Count of unread messages: a primary capsule, round for one digit. |
| `BotTag` | A small quiet tag after a name (「主」「管理员」). |
| `DsBotDrawerRow` | 「DS Bot · 3 个 Bot」 on the drawer's 44dp row grid, a breathing dot while a Bot works, the unread count otherwis… |
| `DuplicateBotRow` | A copy starts a new Session; it is not a copy of the original conversation. |
| `RoomApprovalAction` | Keeps a group approval and its pending UI on the connection that showed it. |
| `GroupApprovalCard` | A member waiting for the user's approval inside the group. |
| `DsBotUnavailableMessage` | The same connection states as the team home, for a directly opened Bot or room page. |

无注释的组件：`BotChatPage`、`BotDetailsPage`、`BotsPage`、`DsBotInstallCard`、`BotMemoryCard`、`NewBotPage`、`NewRoomSheet`、`RoomChatPage`、`RoomDetailsPage`、`RoomRelayLimitSheet`、`WorkingFolderSheet`

## chat（152）

AI 对话：聊天页、消息与气泡、输入条、工具/思考过程行、各类卡片、Markdown/代码/diff/Mermaid 渲染、媒体查看、用量与 Dock。其中 `dsh_ui/` 是声明式组件（OASX 不迁）。

| 组件 | 含义 |
|---|---|
| `ArtifactPreviewPage` | 一个文件的预览页:图片可缩放,PDF 逐页显示,Markdown 排版显示,文本带行号, 表格固定表头。右上角:分享和更多操作(打开、存到「下载」、复制路径)。 |
| `PreviewNotice` | A file that can't (or can no longer) be shown: a glyph, a line or two, at most one way out. |
| `ImageViewerPage` | 全屏看一张不在工作区里的图片(回复里的网页图片、`data:` 图片):和产物 预览的图片页同一个样子,文件操作只有「保存到相册」。 |
| `BalanceSettingsLine` | 设置 → 模型与密钥里、API Key 下面的一行余额。 |
| `BalanceCard` | 余额卡片:金额、构成、去充值、低余额提醒线。用量弹层和余额弹层共用。 |
| `LowBalanceBanner` | 输入条上方的低余额提示:一颗安静的玻璃胶囊(和输入条上方的活动胶囊同一族),钱包图标 与金额用警示色;右端「去充值」和关闭(本次运行不再出现)。 |
| `ChatHeader` | 聊天顶栏:**没有整条色带**,只有几枚浮动玻璃件; 内容滚到下面时才浮现一层页面色渐隐,与二级页面同一套做法。 |
| `ChatList` | 消息列表:最新在底部,流式时跟随,用户上翻后不打扰。 |
| `ChatScreen` | 聊天页:玻璃顶栏 + 消息列表 + 玻璃输入条。 |
| `Composer` | 输入条:chrome 玻璃 + 28 圆角,1–6 行自动增高,右下角发送 / 停止。 |
| `ChangeDiffPage` | 一组文件的改动:顶上一排文件胶囊,左右滑切换文件;每个文件是带行号的 统一 diff。右上角:换行开关、复制补丁。 |
| `FileDiffPane` | 一个文件的整页 diff:文件头(目录、事实、复制路径)+ 行号栏 + 代码。 |
| `EmptyPrimaryPill` | Tier 1: the empty state's one primary action, a brand-filled pill. |
| `QuietChip` | Tier 2: a quiet chip — [icon], one line of [label], an optional [trailing] chevron. |
| `SuggestionCard` | One suggestion: a tinted glyph badge at the start, and beside it a short title over one line of what it will d… |
| `SuggestionCards` | The suggestions as cards: two equal columns edge to edge with the composer, [SuggestionCardMetrics.gap] apart … |
| `TipLine` | One quiet line under the suggestions: a small bulb and one tip about using DSH Go. |
| `SetupItem` | One of the new chat's options, light: a small glyph, its value and a caret, with no fill until pressed. |
| `ChatEmptyState` | 新对话的空状态:居中偏上,一尾很淡的鲸尾 + 按时段的问候 + 一句短副标题, 下面是几档控件(empty_actions.dart): - 主操作至多一个,只在这一屏自己有出路时出现(连不上引擎:「重新连接」); - … |
| `HeaderScheduleCap` | The title pill's trailing end: a clock key while the conversation has automation tasks, else the pill's own [p… |
| `HeaderScheduleSheet` | The header clock's sheet: [single]'s page, or the conversation's tasks. |
| `ScheduleTaskSheetList` | The conversation's tasks, soonest first; a row opens its page. |
| `ScheduleTaskSheetPage` | One task: its rule, its next runs on this phone's clock (the first with how far off it is), 「立即运行」 and 「管理」. |
| `ComposerModelPill` | The model in a phone's open composer: a plain pill beside the +, the same weight as it, saying what this messa… |
| `ModelChip` | 顶栏右侧的模型胶囊:"✦ V4 Pro · 高 ⌄"。换模型时宽度平滑过渡、文字淡变。 |
| `ManageModelsLink` | 选择模型底部的「管理模型 ›」:居中的文字键,去 设置 › 模型。 |
| `NewChatOptions` | The options row: the agent preset, the permissions and (with folders) the drawer folder this new chat starts w… |
| `OutputPage` | 一段长文本的全文页。 |
| `SecretText` | 用户文本,可识别的凭据遮挡显示;没有凭据时就是一个 [Text]。 |
| `SlashPalette` | 输入框上方的玻璃指令面板:和输入条同宽、同样 28 的圆角,浮在它上方 6。 |
| `StepDetailPage` | 一步的全貌。模型请求按步号找,工具调用(和它的审批)按 callId 找。 |
| `FactsCard` | 一组"名称 — 值"的事实,一块玻璃卡。 |
| `CodeSection` | 带标题、复制键的一块代码井(参数、输出、diff)。[prose] 时铺成普通卡片。 |
| `TrajectoryList` | 轨迹行列表(弹层与会话详情共用)。[total] 是时间轴的长度。 |
| `SpanTile` | 一段:图标、标题 · 摘要、用时,下面一根按真实起止放置的细条。 |
| `SpanGlyph` | 一段的图标块:模型是主色的思考图标(官方 Web 的原子),回复是对话 气泡,工具沿用类别方块,等你是警示色。 |
| `TimelineBar` | 时间轴上的一段:浅色轨道上,从真实起点画到终点;最短 3dp 也看得见。 |
| `TraceUsageFooter` | 弹层底部:输入(含缓存)、缓存命中、输出、首字;单价已知时加估算花费。 |
| `ContextRing` | 输入条里的上下文占用:小环 + 百分比(只画环在静止帧里像加载圈), 点开用量弹层。60% 起环和字一起变色。 |
| `SessionUsageSections` | 上下文窗口 + 本对话 token 两块(用量弹层与对话详情共用)。 |
| `UsageFigure` | 一个数:数字是等宽数字,后面的单位(`K`、`M`、`%`)小一号、次要色。 |
| `ChatDock` | 输入条上方的停靠区:待办在上、目标在下(官方的顺序:Todo、Goal),再往下 是思考胶囊和输入条。两根条各自长出 / 收回;都没有时零高。 |
| `TodoDockSlot` | The todo bar's slot: 0 high without a list. |
| `GoalDockSlot` | The goal bar's slot: 0 high without a goal. |
| `DockGlyph` | 条两端的图形格子([DockMetrics.glyph] 见方,内容居中)。 |
| `DockRow` | 一根条的一行:左图形 · 正文 · 右端件 · 右图形,高 [DockMetrics.height] (随系统字号可以长高)。 |
| `DockProgressLine` | 一根细进度条:3 高的胶囊槽,完成时变成功色;数值变化时平滑走过去。 |
| `DockSlot` | 停靠条的位置:有内容时长出来(内容先让出空间再淡入,从下面那根条的背后 升起),没有时收回去;收回的过程里仍画着最后的内容。节奏和思考胶囊同步 ([AppMotion.standard] / [AppMotion.std… |
| `DockStack` | The docked bars, folded or spread ([dockFoldedProvider]). |
| `GoalBar` | 「⚑ 目标 把登录迁到新接口… ⋯」;暂停时图形换成暂停、目标字淡下去、右边 写「已暂停」,受阻时是警示色的「受阻」。点一下打开目标操作。 |
| `GoalSheet` | 弹层:标题「目标」→ 完整的目标文字 → 一行状态(进行中 · 第 3 / 256 轮; 受阻时下面是原因)→ 一组操作。 |
| `TodoBar` | 「☑ 3/7 · 正在：跑测试 ▰▰▱ ˄」;点一下在原地展开整张清单(完成的淡、进行 中的加粗,和对话详情「进度」页一个样),再点收起。清单最多占屏幕三成高, 多了在卡片里滚动,展开时先滚到正在做的那一项。 |
| `TodoDockRow` | 清单里的一项:图形格和标题行的图形格对齐,正文和标题的字对齐。 |
| `GenerateCapsule` | The mode capsule: a tap opens the parameter sheet, × leaves the mode. |
| `FrameLabel` | 「首帧」 / 「尾帧」 on a reference picture: a small label, radius 8, 6 in from the bottom-left corner. |
| `MediaCardActions` | What the chat lends a card: generate again, or take a picture back into generation mode. |
| `MediaCard` | A generated batch. |
| `MediaCell` | One picture of a batch: a calm box of its shape until it has loaded, then the picture fading in; a tap opens t… |
| `MediaOverlayLabel` | A small label over a picture: 60% black, white text, radius 8, 20 high — readable on any picture, the same in … |
| `MediaMetaLine` | 「AI 生成 · Seedream 5.0 · 1:1 · 约 ¥0.30」: one line; the model's name gives way first when it doesn't fit. |
| `MediaActionRow` | Save · share · regenerate · ⋯, the reply action bar's look. |
| `MediaImageFeedback` | Shared feedback for the card and full-screen image, including small tiles. |
| `MentionChip` | 行内引用签:图标 + 名字,很淡的中性底,和一行文字同高。 |
| `ReferenceText` | 已发送消息的文字:引用画成 [MentionChip],其余照常。 |
| `MentionPicker` | 输入框上方的引用面板:和指令面板同一个玻璃浮层、同样的行解剖。 |
| `AnsiText` | 带 ANSI 着色的可选中文本;按 (text, 色板) 记忆化解析结果。 |
| `CodeBlock` | 代码井:语言标签 + 复制键的标题条 + 横向滚动的高亮代码,可选行号。 |
| `DiffView` | 彩色 diff:增删整行着色,@@ hunk 头浅底,横向滚动。 |
| `LongTextWell` | 代码井里一段可能很长的等宽文本:限高滚动;太长时只排头尾,中间一行 「省略 N 行」,井底一条「查看全部」进全文页。不长的文本和原来一模一样。 |
| `MarkdownReplyScope` | Marks an assistant reply's Markdown drawn under a theme pack: the builders below it take the pack's reply styl… |
| `ListItem` | One list item as a hanging indent: a bullet centred on the first line, or a number right-aligned on its baseli… |
| `MarkdownDisclosure` | `<details><summary>…</summary>…</details>`: a disclosure that starts closed (open with the `open` attribute), … |
| `MarkdownPatterns` | Inline patterns a part of the app lays over every [MarkdownBody] below it (the tavern colours its story's dial… |
| `MarkdownBody` | 助手正文的 Markdown 渲染。 |
| `MarkdownImageScope` | Which session's files a reply's images come from, for Markdown shown outside the chat list (a previewed `.md` … |
| `MarkdownGalleryScope` | A single rendered Markdown body, never the entire chat or another reply. |
| `MarkdownImageFont` | The image-builder callback has no text style argument. |
| `MarkdownImage` | One image in a reply: no wider than the column, its own aspect ratio, rounded like the code wells beside it. |
| `MathFormula` | One formula, or — when it does not parse — its source, muted. |
| `MathSource` | A formula's TeX source in a muted monospace: what a formula that does not parse shows, and what a display form… |
| `MermaidPreviewPage` | 全屏预览一张 Mermaid 图表:可双指缩放;没网或语法有误时一句话说明。 |
| `VoiceWaveform` | 听写中的音量条:5 根圆头竖条,最新的音量从右边进来。最高 24,比两侧 的 36 圆键矮;占发送键左边那个 36 高的小件位。 |
| `VoiceCancelKey` | 听写中替换 ＋ 键的 ✕:同样 36 的圆、同样的淡底,镜像右边的停止键。 |
| `ActivityStripSlot` | 生成中,输入条正上方的一颗玻璃胶囊:鲸尾(游速 = 出字速度)+ 此刻在做 什么 + 一句自述或趣味文案 + 本轮用时,有待办时右端是进度。点一下看本轮 轨迹;长按几秒内换成这一步的用时和估算速度。 |
| `TodoProgress` | `进度 3/5` + 一根 3dp 细条。 |
| `ApprovalCard` | 审批卡:**屏幕上最显眼的东西,但不靠大红色**。 |
| `ArtifactCard` | 一轮结束时的**产物卡**:这一轮交付(`present`)或生成的文件。 |
| `ArtifactTile` | 一个文件一行:缩略图 / 类型图标、文件名、说明(或类型 · 大小),⋯ 操作。 |
| `ArtifactThumb` | 40×40 的文件图标块;图片换成缩略图(取得到时)。 |
| `AssistantMessage` | 助手消息:**无框裸排的全宽正文**,没有头像也没有署名。 |
| `AttachButton` | 40dp round ＋ at the composer's leading edge. |
| `ComposerTray` | Picked-but-unsent attachments, in a strip above the composer's text. |
| `SentAttachments` | Attachments of one user message, right-aligned above its bubble: local bytes while the message is in flight, t… |
| `FileCard` | A file attachment: type badge, name, "PDF · 1.2 MB". |
| `AutoApprovePill` | 「自动允许中 ⓧ」:浮在输入条左上方的警示色小胶囊,和插件胶囊一样高 ([PermissionPillMetrics.height])。 |
| `BackgroundTaskNotice` | A Host-identified tool-jobs inbox message, separate from human prompts. |
| `ChangeCard` | 一轮结束时的**改动卡**:改了哪些文件、各自 +/−,是改动详情页的入口。 |
| `DiffCounts` | 等宽数字的 `+18 −4`;一侧为 0 时省掉那一侧(两侧都为 0 显示 `+0`)。 |
| `ChatCard` | 消息流里的卡片:**同一套解剖**。 |
| `ChatCardFooter` | 卡片的底栏:整行可点,左边主色文字,右边可选的说明 + 箭头。44 高。 |
| `CommandRow` | 斜杠指令的执行记录:指令图标 + 等宽的 `/compact`,下面是 DSH 返回的结果文字。 |
| `GallerySaveButton` | The image viewer's 「保存到相册」 key: a glass round key, the same size as the viewer's close key opposite it, that s… |
| `ImagePager` | A gallery's gesture layer. |
| `ZoomableImage` | Pinch to 8x, double-tap around the touched point to 2.5x and back. |
| `LiveElapsed` | Rebuilds only [builder]'s subtree once per elapsed second since [since] (a Host timestamp; [skew] is device mi… |
| `ReplyActionRow` | Quiet icons under the last reply of a turn: copy, share ([onShare], the share panel), 「朗读」 ([onReadAloud]), br… |
| `MenuSheet` | The sheet every message and picture menu uses: [preview], then each of [groups] as one card (empty groups are … |
| `MenuTextPreview` | A message's first lines, quiet, at the top of its menu. |
| `MenuImagePreview` | A picture's thumbnail and name at the top of its menu. |
| `MessageSelection` | A message's text, selectable where it is: a long-press selects the word under the finger, the handles drag the… |
| `NoticeRow` | 一轮结束时的说明行:出错 / 停止 / 重试 / 输出上限…… 和过程行同一套几何([StreamRow]):图标在 24 的图形列里居中,文字从 32 起。 |
| `ErrorBanner` | `ChatState.error` 的行内横幅:浮在输入条上方,可关闭。 |
| `PermissionPill` | 「⚠ 完全权限 ›」: 34 high, an icon at each end, equal insets. |
| `StripRiskChip` | 「自动允许中」 or 「完全权限」 right of the activity strip while a reply generates, instead of a row of its own above it: a… |
| `PhoneSkillBanner` | Above the composer of the chat a phone task ran in (docs/design/phone-skills.md §6.4): the skill DSH drafted f… |
| `PlusTile` | One attachment tile: a 60 coloured square and its name, the whole tile the tap target. |
| `SessionPermissionPage` | 本对话的权限: the four presets, then what new conversations start with. |
| `QuestionCard` | 提问卡(`ask_user_question`):[ChatCard] 的「提问」语气,与审批卡同一套 解剖;选项是可选中的行(按下缩放),底部一个通栏的「提交」;能拒绝时 与「不回答」左右成对,同审批卡。 |
| `QuestionReplyCard` | Readable answers from the saved tool result; no optimistic user message. |
| `QuoteChip` | 引用片:输入框上方的一行,引号 + 单行省略的引文 + ✕。 |
| `ComposerTrayStack` | What waits above the composer's text, for [Composer.tray]: the quote, then the picked attachments. |
| `ClosingTrayChild` | Keeps the outgoing tray inside [ExpandReveal] until it unmounts the child. |
| `BubbleQuote` | The quote a sent message opens with, at the top of its bubble: a thin bar and up to two quiet lines (secondary… |
| `ReadOnlyBar` | The composer's glass capsule, same height and radius, with one quiet centred line instead of the input. |
| `ScheduleQuestionBody` | The schedule Host sends a warning followed by the complete reviewed task. |
| `StreamPress` | 按压反馈:按下缩到 0.97,松手回到 1(不越过 1)。 |
| `StreamFadeIn` | 第一次出现:淡入 + 上移 8,高度从 0 长到全高,只播一次;[index] 每项晚 30ms(最多 8 项)。[enabled] 为 false 时直接是终态。 |
| `StreamRowFrame` | 一行过程行的外壳:最小 32 高、上下 4、点按高亮向两侧溢出 8。 |
| `StreamLead` | 图形列的一格:24×24,子组件居中。 |
| `StreamChevron` | 行尾的展开箭头:收起朝下,展开朝上,和折叠同一条曲线转。 |
| `StreamThread` | 展开内容:左边一道 1px 细线在图形列中线上(x = 12),内容从文字列起。 |
| `StreamDot` | 动词与摘要之间的间隔点(3dp,竖直居中,两边各 6)。 |
| `ThinkingLabel` | 思考行的标签。思考中一道亮度慢慢扫过文字:只在标签的灰和正文的深之间走, 不换颜色、不位移。 |
| `ThinkingTicker` | 流式思考的实时窗口:一段**连续的文字**,窗口恒高三行,写出来的字从底部 进来,写满一行整段匀速往上滑一行。不拆行、不做逐行动效 —— 相邻两帧不会 各画一份文字叠在一起,读的时候也不用横着找。 |
| `ToolImages` | Tool results use the same session scope as replies, including subagent chats. |
| `ToolDetail` | 工具详情:参数 + 结果,铺在代码井里。按工具类型选渲染: read 行号、edit/write diff、write 新文件代码、bash ANSI 输出。 |
| `ToolGroup` | 连续 ≥ 3 次工具调用:**一行摘要**,"执行 2 条命令 · 读了 3 个文件"。 |
| `TurnFootnote` | 一轮结束后的**回合脚注**:`47 秒 · 12 步 · 约 ¥0.03 · 36 万 tokens · 117 tokens/秒 ›`。 |
| `TurnProcess` | 一轮结束后收起的过程:一行安静的摘要,点开在下面按原样列出思考、 工具调用和中间消息,左边一道细线表示"属于这一轮"([StreamThread])。 |
| `UserBubble` | 用户消息:**右对齐的软气泡**,比页面深一档,像"按进去"的。 |
| `GenerateParamsLine` | 「图像 · 3:4 · 2 张」 under a generation request: the pending line's look (12 icon, small tertiary text), its right… |
| `WhaleTail` | 鲸尾指示器。运行中一刻不停,只是游法和快慢在变: / [level] / 什么时候 / 游法 / 速度 / /---/---/---/---/ / 0 / 等你确认 / 回答 / 第 2 套 / 0.3× / / 1 /… |

无注释的组件：`TrajectorySheet`、`UsageSheet`、`GenerateSheet`、`MediaVideoViewerPage`、`MediaViewerPage`、`MediaDetails`、`ActivityStrip`、`ThinkingPill`、`ToolRow`、`UnknownResultsBanner`

## community（4）

社区：社区页、插件行、群组行与群组弹层。

| 组件 | 含义 |
|---|---|
| `CommunityPluginRow` | A recommended plugin, market-row style: icon, name, the curator's line, and the 获取 capsule. |
| `CommunityGroupRow` | A group or forum link as a hub row: tinted icon, name, one line. |

无注释的组件：`CommunityPage`、`CommunityGroupSheet`

## companion（30）

伙伴：伙伴对话与气泡、语音、记忆、任务、名册、房间舞台与人物设定。

| 组件 | 含义 |
|---|---|
| `CompanionAsk` | The approval or question her session [sessionId] is waiting on, or nothing. |
| `CompanionDeepCards` | The app's cards (approval, question) on the room's deep glass instead of the chat's: the same widgets, in wate… |
| `CompanionActivity` | What she's doing, for the line under her name. |
| `CompanionNamePlate` | Her name and what she's doing: the page's one quiet line of text. |
| `CompanionSpeech` | What she says. |
| `CompanionMyLine` | What the person just said, until she starts answering. |
| `CompanionPill` | A small pill floating over the input: a first-time hint, or something that needs the person elsewhere. |
| `CompanionBondMeter` | How well she knows the person: four small pearls, lit up to the step, and its name. |
| `CompanionInvite` | Her invitation to rest on the cushion, above the input (Pro C452 §6): a quiet card, never spoken, never announ… |
| `CompanionCushionMark` | Her seaweed cushion, small: what the invitation is about, at a glance. |
| `CompanionWater` | The water, for screens without her: same colours as the stage at midday. |
| `CompanionPixelWhale` | The little pixel whale girl the app already ships: on first run and when something failed, she stands in for t… |
| `CompanionWelcome` | First run, and the way back when she couldn't load: a picture, one sentence, one button. |
| `CompanionArriving` | While the stage loads: the same pixel whale, swimming over. |
| `CompanionLog` | The backlog over the room. |
| `CompanionLogTransition` | The log rising over the room, and sinking away again. |
| `CompanionPanelHeader` | The panel's first lines: her name, then how close you are and how she talks. |
| `CompanionSectionNav` | The section's bar: a pill of water glass floating over the bottom edge, one key per page; the page showing sit… |
| `CompanionPanelTiles` | The places people go most, side by side: what she remembers, what you asked her to do, what you talked about, … |
| `CompanionRosterRow` | One of the companions on this phone, in her page's 伙伴 group: her cover (or her initial), her name, a check on … |
| `CompanionTasksPage` | The room passes its shared owner and original source session. |

无注释的组件：`CompanionRoundButton`、`CompanionComposer`、`CompanionDrawerRow`、`CompanionMemoryPage`、`CompanionNoticesPage`、`CompanionPage`、`CompanionPersonaPage`、`CompanionStage`、`CompanionVoicePage`

## cordis（3）

Cordis 动态插件：插件页、插件行与详情弹层。

| 组件 | 含义 |
|---|---|
| `CordisPage` | 「Cordis」: every dynamic plugin on the active host. |
| `CordisPluginRow` | One plugin: status dot, name, purpose, and the status in words. |

无注释的组件：`CordisPluginSheet`

## engine（13）

本机引擎：状态环、启停操作、实时日志、诊断导出、Linux 分区与重置提示。

| 组件 | 含义 |
|---|---|
| `DiagnosticsExportCard` | The two ways out for a diagnostics bundle — 「分享诊断包」 and 「存到「下载」」 — as one card of list rows. |
| `DiagnosticsBundleNote` | [diagnosticsBundleNote], faint, on the card's content column ([inset] from the edge: the card's margin plus 8)… |
| `EngineScreen` | The local engine: a status ring with the versions, start / stop / restart, the live log in a dark terminal car… |
| `EngineActions` | 「启动 · 停止 · 重启」: three equal-width capsules. |
| `EngineStatusChip` | Compact status chip: `● 本机 · 运行中`. |
| `EngineRing` | The engine page's status ring: a thin ring around the DSH mark. |
| `LocalUninstallRow` | The engine page's row under 「重置运行环境」. |
| `LogView` | Live log well: monospace 12/1.5 in the code-well material, pinned to the newest line. |
| `TerminalCard` | A dark terminal card (dark in light mode too): a title row with a quiet count and copy / share, then the live … |
| `ResetPendingNote` | The engine page while a committed reset waits for the app to reopen. |
| `ResetReceiptHost` | Back after a reset was asked for: says how it came out, once. |
| `WorkspaceRecoverySettings` | Local, native-only recovery: available even when DSH's workspace RPC is down. |

无注释的组件：`LinuxSection`

## engine_settings（42）

引擎设置：按 schema 生成的字段行、字段弹层、分组/折叠与各命名空间设置页。

| 组件 | 含义 |
|---|---|
| `BitsetFieldSheet` | Named flags from the actual schema. |
| `EngineSettingsPage` | The generated form of one namespace, live fields only (`settings/describe`); plugins open [PluginConfigPage]. |
| `FieldBadge` | 「已修改」: a quiet tag after a title whose value is the user's own. |
| `FieldHeading` | Title (+ tag) over an optional second line, as every field row starts. |
| `EngineFieldRow` | One field row |
| `DisclosureChevron` | The row chevron of a row that opens in place: the same glyph in the same place, turned a quarter to point down… |
| `ExternalGlyph` | The open-external glyph in a chevron's place: a size smaller (a square reads heavier than a caret), its ink en… |
| `FieldSegmentRow` | A two-to-three-way choice: title and capsule on one line when they fit, otherwise the capsule across the row u… |
| `SegmentLayout` | One layout for every capsule row of a card: when one of them has to put its capsule under the title, they all … |
| `FieldSheetFrame` | Content of a field sheet: title bar, body, the action row; lifted above the keyboard. |
| `SheetActions` | [primary] alone across the row, or the outlined [secondary] on its left at the same width and height. |
| `SheetHelper` | A helper line under a field: the error in the danger colour when there is one, else [helper]; height changes g… |
| `SheetCard` | Card-tier glass around a sheet's main control. |
| `EditorSheetActions` | The action row of a sheet that edits one value: 完成, with 恢复默认 on its left while the value is the user's own ([… |
| `StepKey` | A 44 round key with a 22 glyph: the stepper's − and +. |
| `SchemaColorDot` | A color preview dot. |
| `SchemaColorSwatches` | The preset colours under a color field: two rows of four. |
| `RemoveKey` | The × at the end of an item row; its glyph ends where a chevron would. |
| `SchemaCollapsedGroup` | A collapsed container: a card (or, [nested] in an open one, a run of that card's rows) whose first row is the … |
| `SchemaGroupLabel` | The name of a plain object's fields inside a container's card, where a card's title would be. |
| `SchemaDocumentationSheet` | The page's field descriptions in full, like every field sheet: × and 完成. |
| `SchemaFormScope` | Points the schema fields below at [source]. |
| `SchemaFieldTile` | The rows of one field, driven by its schema; nothing when the namespace or the field is not served. |
| `SchemaFieldView` | [SchemaFieldTile] with its inputs resolved (also used by pages that read the settings themselves). |
| `SecretFieldTile` | A write-only secret: 「已配置 / 未配置」, the sheet to replace or remove it. |
| `SchemaUnsupportedField` | One unsupported item still leaves the rest of the native form available: its title over 「在网页版编辑此项」 (wrapping, … |
| `EngineFormScaffold` | The frame every engine settings page shares: not connected, loading, failed and "this host has none of it" sta… |
| `RemoveItemKey` | Removes an array item: a 48 target ending at the row's end, its ⊖ inked to that end — the trailing edge of 添加 … |

无注释的组件：`EngineSettingsHubPage`、`NumberFieldSheet`、`TextFieldSheet`、`ChoiceOptionRow`、`SecretFieldSheet`、`ListFieldSheet`、`DictFieldSheet`、`GeneralSettingsPage`、`AgentLoopSettingsPage`、`ShellSettingsPage`、`SchemaDocumentationButton`、`SequenceFieldSheet`、`SubagentSettingsPage`、`WebSearchSettingsPage`

## features（29）

全部功能与工具页：功能目录、定时任务、作业输出、技能、会话导出、预设编辑与权限页。

| 组件 | 含义 |
|---|---|
| `FeatureGroupLabel` | A group title over a [TileGrid]: small and faint, on the page's 24 column (with the large title and every grou… |
| `FeatureTileFor` | One feature as a card: its [FeatureTile] when it has one, else its icon on an accent circle; 「网页版」 in the corn… |
| `QuietSpinner` | Loading: a small quiet ring (never a full-screen spinner), optionally with a line of text. |
| `FeatureMessage` | Empty / failed / not-connected message inside a feature page: one glyph, one line, at most one button ([EmptyV… |
| `FeatureOffline` | "Not connected" for pages that need the active host: a spinner while connecting, a retry when the connection f… |
| `FeatureLoading` | Loading inside a feature page: a small quiet ring. |
| `FeatureNote` | Footnote under a group: faint, lined up with the rows' content. |
| `FeatureBlock` | Full-width, start-aligned content inside a [SheetGroup] (whose column centres narrower children). |
| `JobOutputPage` | One job's output, streamed (`job/follow`), with a confirmed stop. |
| `ScheduleDetailPage` | One task: rule, prompt, run history, related conversation, delete. |
| `SkillUseActions` | The skill sheet's footer: 「新对话里用」 (outlined) beside 「在对话里用」 (the one primary), at equal width and height. |
| `ScheduleEditorPage` | Pops with the created or saved task. |
| `WeekdayPicker` | Seven round keys, 一 … 日, spread edge to edge with equal gaps. |
| `IntervalRow` | 「间隔」: a number and its unit. |
| `CronField` | 「高级」: the raw five-field expression, checked as it is typed. |
| `SchedulePreview` | The rule in words and its next three runs in this phone's time, or why it can't be saved. |
| `SelectedMark` | The check at the end of the chosen row. |
| `DayKey` | Round day key (weekday row, month grid): ink when on, faint when off. |

无注释的组件：`AgentPresetsPage`、`AllFeaturesPage`、`JobsPage`、`PermissionPage`、`PhoneSkillReplayDialog`、`ScheduleFilter`、`SchedulesPage`、`SessionExportPage`、`SkillsPage`、`PresetEditMode`、`PresetEditorPage`

## files（10）

文件与工作区浏览：文件页、路径、面包屑、搜索字段、文件表与条目行。

| 组件 | 含义 |
|---|---|
| `FileGlyph` | One row's glyph: a folder, a file kind, or a thumbnail. |
| `WorkspaceFilesPage` | 文件 (list page): large title with the workspace folder as subtitle, then the search field, path capsules and th… |
| `TailPath` | A path on one line that keeps its end: leading folders give way to `…/`. |
| `SheetTable` | Row numbers on the left, the first row pinned as the header, scrolling both ways; a tapped cell shows its full… |
| `WorkspaceBrowser` | Search field, path capsules and the current folder (folders first). |
| `WorkspaceSearchField` | A 44 tall capsule: the magnifier on the left and the clear key on the right each take a mirrored 44 slot, so t… |
| `WorkspaceCrumbs` | Path capsules, 「工作区 › app › lib」: the current level in a heavier weight, parents tappable. |
| `WorkspaceFillRest` | Fills what is left of the viewport, so a short folder still scrolls (and pulls to refresh). |
| `WorkspaceCardSliver` | A list card (the [ListPageCard] look: card glass, radius 20, 4 above and below the rows) whose rows are built … |
| `WorkspaceEntryRow` | One folder entry: glyph, name, size · time; folders end in ›. |


## forum（27）

论坛：首页、话题、帖子正文/引用/图片、搜索、通知、头像与分类标签。

| 组件 | 含义 |
|---|---|
| `ForumAccountSheet` | Signed out: 「登录论坛」. |
| `ForumSettingsSheet` | The forum address (an advanced override of [forumDefaultBaseUrl]). |
| `ForumComposerToolbar` | The composer's bottom row: 图片 · 分享码 on the left, the send button on the right; all 40 tall, [kSheetGutter] fro… |
| `ForumComposeButton` | 「发帖」: the page's one primary control, floating bottom-right. |
| `ForumLinkHost` | Draws nothing. |
| `ForumBlocks` | Draws already-read blocks (quotes nest through it). |
| `ForumQuoteBlock` | `[quote]`: a thin bar, who said it, then their words in quieter type. |
| `ForumImageViewer` | The direct pictures in one post body (quotes and details stay separate). |
| `ForumShareCard` | A dsh-go share link inside a post: what it is and a one-tap 「安装」. |
| `ForumSearchRow` | A hit: the topic's title, the matching words, where and when. |
| `ForumPostTile` | One post: who and when, the body, then like · reply · bookmark · more. |
| `ForumAvatar` | A round avatar: the user's picture over their initial on an identity colour (what shows while it loads, offlin… |
| `ForumAvatarStack` | Up to three overlapping avatars (the topic row's right edge). |
| `ForumCategoryLabel` | The category's colour as a small dot, then its name. |
| `ForumTopicRow` | One topic in a list |
| `ForumListSkeleton` | The quiet stand-in while a list loads: grey bars where rows will be (no shimmer: nothing loops). |
| `ForumListFooter` | The end of a paged list: a small ring while loading, a retry line after a failure, nothing otherwise. |

无注释的组件：`ForumComposerSheet`、`ForumHomePage`、`ForumNotificationsPage`、`ForumNotificationRow`、`ForumPostBody`、`ForumOneboxCard`、`ForumPostImage`、`ForumSearchPage`、`ForumTopicPage`、`ForumCategoryDot`

## fx（14）

特效绘制：光束、液态玻璃块、金属字、声波环、思考光球与图像生成占位。

| 组件 | 含义 |
|---|---|
| `BorderBeam` | 沿边框走的一道光（Libraries.dev Border beam 的移植）。包住 [child]，不改它的布局。 |
| `BotAvatar` | 动态机器人头像（移植自 Libraries.dev Bot avatars）：毛绒或亮面塑料的身体， 会看来看去、眨眼、跳一下的脸；状态跟着 agent 的真实状态走。 |
| `Liquid` | 液态组:组里的 [LiquidItem] 碰到一起会像液体一样融合、分开,文字和图标照常清晰。 |
| `LiquidItem` | A piece of a [Liquid] group (`Liquid.Item`). |
| `ImageGeneration` | 生图占位：图还在生成时，盒子里是一片慢慢翻涌的像素马赛克；图到了，马赛克 一格一格溶解成这张图并停住；再生成时，图碎回像素翻涌，新图再从翻涌里溶出来。 |
| `MetalBadge` | 「新」「New」金属小徽标（metal-fx v2 的 `<MetalBadge>`，Figma 1458:40880 原样）：白色胶囊， 金属盖在上面，文字下面留一块干净的白芯，所以金属只在边上；内侧有白色柔光和细亮边… |
| `MetalFx` | 液态金属环（metal-fx v2 的 `<MetalFx>`）：把 [child] 包成一个金属描边的按钮，环上有 缓慢游走的高光；按下时环像液体一样被手指压弯，松手弹回。 |
| `MetalState` | The clock the three metal widgets share. |
| `MetalText` | 字形里的液态金属（metal-fx v2 的 `<MetalText>`）：文字先按 [color] 画出来，金属按 `strength × metalOpacity` 盖在字形上，字形顶边有一道细亮线。用在页面的主标题… |
| `ThinkingOrb` | 点阵小光球:表示 AI 正在做什么的加载指示。九种状态([OrbState])各是作者手调的一套动画, 两档尺寸([OrbSize])各有自己的点数、点大小和速度。 |
| `OrbFrozenTime` | 把下面所有 [ThinkingOrb] 定在引擎时间 [t] 秒(原样,不乘速度),不再走动。给截图和 测试用(一直在动的光球会让 `pumpAndSettle` 等不完);作者 SwiftUI 版的 `orbFroze… |
| `VoiceBeam` | 随人声从底边升起的彩色光（Libraries.dev 的 Voice / `voice-glow`）。 |
| `VoiceRing` | 会听的光环（Libraries.dev Voice ring 的移植）。 |
| `DistortionWave` | 一道彩色的扭曲波:从触发它的源(按钮、屏幕边缘、头像)出发,把一屏带进另一屏。 |


## launch（8）

开屏：自定义开屏编辑、预览、覆盖层、背景与标记。

| 组件 | 含义 |
|---|---|
| `LaunchLayer` | Where the launch screen goes: over everything in the app (MaterialApp.builder), for as long as [LaunchControll… |
| `LaunchUnder` | The app under the launch screen: built and laid out all along (it keeps its place and its state), but not pain… |
| `LaunchOverlay` | The launch screen over the app, until [LaunchController.gone]. |
| `LaunchBackground` | The launch window's page: flat on Android 12+, the gradient before. |
| `LaunchMark` | The icon at [frame] (with the light crossing it) and the wordmark under it. |
| `CustomLaunchView` | The user's launch screen: the picture on its background, filling the screen or whole and centred. |

无注释的组件：`LaunchEditorPage`、`LaunchPreviewPage`

## modes（3）

界面模式切换（原生/网页）：模式键、模式弹层与启动切换。

| 组件 | 含义 |
|---|---|
| `ModeKey` | The drawer's key to 模式, beside 网页模式. |
| `ModeLaunch` | Opens the startup mode once per launch, before the home shows: until then it draws the backdrop, so a launch i… |

无注释的组件：`ModeSheet`

## notify（11）

通知与后台网络提示：横幅、提示层、药丸与宿主。

| 组件 | 含义 |
|---|---|
| `BackgroundNetHost` | Put it once inside the home route (the home shell does). |
| `BackgroundNetLayer` | The line's slot in the root overlay, just under the chat header. |
| `BackgroundLineSlot` | Where such a line sits in the root overlay, and how it comes and goes. |
| `BackgroundNetPill` | Android's line: why the network was cut, and 「去放行」. |
| `BackgroundLinePill` | One line in a glass capsule: glyph, what happened, maybe an action. |
| `BackgroundPauseHost` | Put it once inside the home route (the home shell does, on HarmonyOS). |
| `BackgroundPauseLayer` | The line's slot in the root overlay, just under the chat header. |
| `ChatAlertHost` | Put it once inside the home route (the home shell does). |
| `AlertBannerLayer` | The banner slot in the root overlay: slides the current banner in from the top, hides it after a few seconds o… |
| `AlertBanner` | One alert as a floating glass card: status glyph, conversation title, one or two lines of what happened. |

无注释的组件：`VoiceModelHost`

## onboarding（20）

首次引导：欢迎、运行位置选择、本机安装、连接、API Key、外观与能力接入步骤。

| 组件 | 含义 |
|---|---|
| `AccessStepPage` | 想让 DSH Go 帮你做哪些事 → 逐项开启 → 汇总. |
| `ApiKeyPage` | DeepSeek API key entry, used by onboarding and by settings ("更换 API Key"). |
| `AppearanceStepPage` | Light or dark and one of the six palettes, the same pickers as 设置 › 主题; on a low-end phone, also whether to st… |
| `ConnectPage` | First-run "connect DeepSeek" step: DeepSeek account sign-in first (no API key needed), the API key as the alte… |
| `LocalInstallPage` | What installing costs and one 「安装」; then the same progress as first run. |
| `OnboardingFlow` | Moves between the first-run pages. |
| `OnboardingProgress` | Where a first-run page sits in the flow; [OnboardingScaffold] draws it as a thin step bar in the top row. |
| `OnboardingScaffold` | Shared frame for the first-run pages: backdrop, safe area, a 440dp reading column centred on tablets, and a co… |
| `OnboardingStepBar` | Thin segmented bar: one segment per step, done ones filled, the current one filling in as the page arrives, th… |
| `OnboardingSwitcher` | Cross-fade between first-run pages with a short horizontal drift: forward, the new page comes from the right a… |
| `OnboardingHeader` | Top of a first-run form step: a soft icon tile, the title, one short line. |
| `OnboardingFact` | One plain fact on a first-run step: a 20dp line icon and a short line. |
| `RuntimeChoiceView` | Two option cards and one 「继续」 |
| `RuntimeOptionCard` | One choice: a 40 glyph tile, title (with an optional 「推荐」 tag) over one line of detail, and a radio mark. |
| `RuntimeSetupPage` | Unpacks the bundled Linux runtime (about 150 MB of xz into about 750 MB; the exact figures are in its manifest… |
| `SetupPercent` | The percentage inside a progress halo: display figures with a smaller `%`. |
| `SetupRing` | A small progress ring: a quiet track, the accent arc as far round as [value]; null turns a short arc slowly (s… |
| `SetupProgressCapsule` | Keeps the unpack in view on the first-run pages that run beside it, never in the way: a glass capsule centred … |
| `UsageNoticeRow` | Card-less and quiet, laid out as a settings row is: the text 16 in f… |
| `WelcomePage` | First screen on a fresh install: mostly empty space, the brand mark easing in, one sentence and one button. |


## pets（15）

桌宠：宠物设置、气泡、预览、选择器、舞台与精灵绘制。

| 组件 | 含义 |
|---|---|
| `PetOverlaySettingsSection` | 「App 外显示」. |
| `PetBubbleView` | The capsule itself. |
| `PetBubbleSwitcher` | The bubble coming and going: rises out of the pet's head (scale from its bottom centre + fade), fades when it … |
| `PetPerchScope` | Puts [registry] under a stage; [PetPerch]es below report to it. |
| `PetPerch` | A capsule the pet can stand on. |
| `PetAvoid` | An area the pet steps aside from while [active] (it stands beside it). |
| `PetCover` | While [active], the pet fades away (a panel opened right where it stands). |
| `PetPicker` | Three previews in a row, the chosen one ringed in the accent |
| `PetPreview` | A pet idling on a little capsule, in a [side]-square; just the capsule for none. |
| `PetEntryTile` | 设置 › 宠物: the chosen pet (or 不显示) on the right; opens [PetSettingsPage]. |
| `PetSettingsPage` | 宠物设置. |
| `PetSprite` | One animation of [pack], as big as the canvas × [scale]. |
| `PetStage` | The pet over the chat page. |
| `PetLayer` | The pet itself, over the whole stage. |

无注释的组件：`PetCustomSizePanel`

## phone（43）

手机操控设置：主控屏、权限/应用名单、自检、手机技能详情与编辑、操作记录、解锁确认，以及鸿蒙的系统操作页。

| 组件 | 含义 |
|---|---|
| `ActionLogRow` | One action-log line: what was done, in which app, when, and how it was decided. |
| `PhoneActionLogPage` | 操作记录: every step DSH took on the phone (no screen contents). |
| `AndroidShellPage` | Setup is separate from screen control; only its master switch gates enabling. |
| `PhoneAppRulesPage` | 应用名单: banks and payment apps are off limits by default, WeChat asks at every step. |
| `PhoneBackgroundPreviewDialog` | A fixed, visible dialog surface. |
| `PhoneDndPage` | 不打扰模式: Agent works on a virtual display through a privileged channel — Shizuku, Sui, root or the app's own wir… |
| `PhoneLinkClipboardCard` | The borrowed clipboard, shown above everything else while it waits to be put back. |
| `PhoneLinkSection` | 本机连接: the steps, then the disk image and what is under way. |
| `PhoneLinkExtrasSection` | XCTest, off unless chosen, and clearing the record. |
| `PhoneControlScreen` | 设置 → 手机操控: the master switch behind the 显著披露, permission status with fixes, a test read, 不打扰模式, the app list a… |
| `PhoneSelfCheckPanel` | Local partial check, independent of the model/engine and ordinary task actions. |
| `PhoneSkillDetailPage` | One skill (§6.3): what it is, how it has gone, its five sections as DSH reads them; 改一改, 在对话里用, 恢复上一版, 删除. |
| `PhoneSkillEditPage` | 改一改 (§6.3): a skill's name, what it does, when to use it and its five sections, or a draft's five sections bef… |
| `PhoneSkillsPage` | 手机技能 (docs/design/phone-skills.md §6.2): 「从做过的事里学」, the skills DSH learned (each can be turned off, opened, ed… |
| `PhoneSkillAppIcon` | The app a skill works in, as a rounded square (its own icon when installed, else the skill glyph); a second ap… |
| `PhoneSkillDraftCard` | A draft waiting for the person (§6.2, §6.4): what DSH learned or wants to change, and 收下 / 改一改 / 不要. |
| `PhoneStopWatcher` | Keeps [phoneStopWatcherProvider] alive under the home shell, so 停止 on the phone-control overlay also ends the … |
| `PhoneUnlockConfirmPage` | The confirmation before one rule is lifted: what AI may then do, what can go wrong, the disclaimer, and 「我了解风险… |
| `UnlockedTag` | 「已解除限制」 under 手机操控's overview: a small tag while any rule is lifted, opening 解除限制. |
| `PhoneOptionsFold` | Low-frequency settings stay discoverable without crowding the main page. |
| `PhoneNote` | A tinted callout: why something can't work, or what to know first. |
| `DoneMark` | Trailing "done" word for a status row: never colour alone, always a word. |
| `FixButton` | Compact tonal capsule for "fix it" actions at the end of a row. |
| `PhoneStepRow` | One step of a setup checklist: a check (done) or the step number (to do) in the glyph slot, the title, one lin… |
| `NumberedSteps` | Numbered steps inside a card. |
| `BulletLines` | Plain bullet lines inside a card (short facts, not steps). |
| `CheckRow` | One fact row with a state word: "已安装 Shizuku · 是". |
| `PageFootnote` | Footer line under the last group of a page. |
| `OverlayOpacityRow` | 闲置时不透明度: the row with its percent, the slider under the title (from the title's left edge to the value's right… |
| `RestrictedSettingsGuidePage` | Step-by-step help for Android 13+'s "restricted settings", which greys out the accessibility switch for sidelo… |
| `GuideDiagram` | Two sketched phone screens: App info → the option. |
| `SystemActionsHost` | Put it once inside the home route (the home shell does, on HarmonyOS). |
| `HandoffSheet` | A handoff: what the AI wants the person to do, and the two answers. |
| `SystemActionsPage` | 设置 → 系统操作, HarmonyOS's page where Android has 手机操控: the switch, what the phone tools can and can't do there, h… |
| `SystemActionsLogPage` | 操作记录 on HarmonyOS: the rows of [PhoneActionLogPage], from this app's own log (the native log behind that page … |

无注释的组件：`A11yRestoreSheet`、`PhoneAlwaysAllowPage`、`HoldToConfirmButton`、`IosPetPipSection`、`PhoneDisclosureSheet`、`PhoneSelfCheckPage`、`PhoneUnlockPage`、`ScreenTextSheet`

## plugins（61）

插件：已安装列表、市场、详情/信任、配置页、插件视图渲染器、原生面板与座位/岛。

| 组件 | 含义 |
|---|---|
| `InstalledPluginsSliver` | 「已安装」: third-party bundles of the profile, then DSH's own optional and on-demand bundles. |
| `BundleTile` | One bundle: icon · title (+ 官方) · version / summary / problem · switch. |
| `MarketSliver` | 「插件市场」: search, then three sections (docs/design/plugin-market.md §2) — 官方 and 适配 DSH Go from the official ind… |
| `MarketCard` | One market entry, app-store style: icon · name / author · one line · the 获取 capsule, inside the lazily built s… |
| `MarketRiskChip` | The risk tag of a medium or high risk plugin. |
| `MarketRiskCard` | 「自动检查」: every flag explained, then the note that they are features, not a verdict. |
| `MarketBlockedBox` | The installed version was withdrawn from the market: say so, and offer the uninstall where the sheet has no ot… |
| `MarketScreenshots` | The listing's screenshots side by side, phone-shaped (9:16) frames; one that doesn't load keeps its frame with… |
| `PluginHero` | The detail sheet's head: the big icon, the name (two lines at most), one quiet line, then the tags. |
| `PluginStats` | Three equal cells of numbers, app-store style: value on top, a small label under it, hairlines between. |
| `InventoryRow` | One entry: its Chinese name over its Chinese one-liner (when it has one), and a dot for its state. |
| `SystemComponentsCard` | 「系统组件」: internal components without a Chinese name, folded into one row until opened. |
| `PluginLoadStatus` | Extra detail only when the current inventory reports an incomplete load or metadata issue. |
| `PluginReloadAction` | A local development shortcut, with the full restart made explicit. |
| `PluginAvatar` | Plugin icon, app-store style: a rounded square (continuous corners, about a quarter of the side) holding a laz… |
| `PluginBadge` | Small tinted label ("官方", "编辑推荐", "网页版"). |
| `PluginInstallButton` | The app-store capsule at the end of a market row: 获取 / 更新 / 已安装, or a small ring with 安装中 while an install run… |
| `PluginInstallProgress` | Live progress of one install: phase, an indeterminate bar, cancel and the pnpm output behind 「查看安装日志」. |
| `PluginLogBox` | Collapsible monospace output with a copy button. |
| `PluginFailureBox` | A failed operation: title, plain explanation, optional actions and the diagnostic behind 「查看详情」. |
| `PluginTrustNote` | Amber "this runs code with full access" note shown before installing. |
| `PluginCommandBox` | Monospace command with a copy button (relay hosts). |
| `PluginsScreen` | 插件: what is installed on the active host (switch, remove) and the market (dshfind's format-1 index) to install… |
| `PluginsErrorCard` | A failure with one retry, shared by both tabs. |
| `PluginsLoading` | Loading: a small quiet ring with one line. |
| `VoiceScribeSettingsPage` | This route belongs to the connection that opened it. |
| `IslandSkeleton` | What an island shows while DSH Web starts behind it: quiet grey bars where settings rows usually are (nothing … |
| `IslandView` | A web island in a native seat (§6): DSH Web with only [spec]'s slot showing, in one of three forms — - [Island… |
| `ChatWebPluginsPane` | The web plugins' chat-page parts for the side panel: what the sheet shows of them, with a way on to the plugin… |
| `ComposerCapsule` | A glass capsule: an optional icon and a label, the same air left and right, the height of the row. |
| `ComposerCapsuleRow` | A row of capsules that scrolls sideways when it doesn't fit, fading at the edge that has more. |
| `ComposerCapsuleBar` | The row on the chat screen. |
| `ComposerStrip` | The status line itself: the plugin's icon and its line. |
| `ComposerStripSlot` | The strip on the chat screen. |
| `NativePanelView` | One panel, signed: the plugin's name over its view in a glass card (loading, unreachable or broken in the same… |
| `NativePluginPanels` | The panels [package] asked to show on its own detail page. |
| `NativePluginSection` | The rows in the plugin's sheet; nothing for a plugin without a native part. |
| `NativePluginIssuesPage` | The problems, each with where it is. |
| `NativeComposerScope` | Hands the chat screen's composer (and its [ref], for controls drawn by plain widgets such as a reply's menu) t… |
| `PluginOverlayLayer` | Only explicitly enabled, budgeted entries get a platform view. |
| `PluginSettingsTile` | One plugin section as a hub row: its settings form, its island page, or 「网页版」 when it only opens there. |
| `PluginWebPlacesSection` | The section in a plugin's details; nothing when there's nothing to list. |
| `SeatWebLink` | The seats' "open in DSH Web" entry (`SeatRenderers.webLink`). |

无注释的组件：`MarketPluginSheet`、`BundleSheet`、`PluginInventoryPage`、`InventorySheet`、`PluginConfigPage`、`PluginConfigSaveBar`、`ChatPluginsSheet`、`NativeCapabilityScope`、`NativeComposerBar`、`NativeMicroCaption`、`NativePanelPage`、`RiseReveal`、`CordisIslandSeat`、`PluginSeamControls`、`PluginSeatPage`、`SeatIslandView`、`SeatProbe`、`SessionPluginsTab`

## providers（22）

模型渠道：渠道列表/详情/表单、模型选择、模型上下文与订阅渠道登录。

| 组件 | 含义 |
|---|---|
| `ModelContextPage` | 订阅渠道里一个模型的「上下文长度」：空着用渠道目录的值，填了就覆盖。 |
| `NewChatDefaultsCard` | Host settings only: changing these defaults never selects a model in the conversation currently open behind th… |
| `ProviderFormPage` | Pops with the provider id once saved. |
| `ProviderModelPage` | Pops with the edited [ProviderModelSpec]; null when left without saving. |
| `LevelRow` | One level of [_LevelList]: a tick on the labels' edge, then the name; the whole row toggles it. |
| `FieldSwitch` | A switch in a label row: its track (4 inside the switch's box) ends flush with the field's edge, like a settin… |
| `CapsuleGrid` | Equal-width [ChoiceCapsule]s, [columns] to a row, 8 apart both ways. |
| `ChoiceCapsule` | One choice of a [CapsuleGrid]: the quiet filter capsule (the colours of `CapsuleChoiceChip`: a faint fill, ink… |
| `Monogram` | Round monogram tile: the first letter of a name on a neutral disc. |
| `ProviderDot` | Status dot at the end of a list row, sized like the rows' other glyphs' visual weight. |
| `SelectionTick` | 20 round tick of a multiple choice: a thin ring, or the primary disc with a white check. |
| `FormFieldGroup` | Fields inside a card: 16 on the sides, 12 above the first label, each field keeps 16 below itself. |
| `FormFieldBlock` | Label row (at least 28 tall, optional trailing action ending flush with the field), the field, and one line un… |
| `FormFieldLabel` | A field's label row, the one label style of a form: at least 28 tall, the label 4 in from the field's edge ([i… |
| `FormSmallButton` | A compact text action in a field's label row; its label ends flush with the field's edge. |
| `FormBottomBar` | The form page's bottom bar: the primary action stays above the page (and above the keyboard) over a soft fade … |
| `LoginCapsule` | The small 「登录」 capsule at the end of a row; its right edge is the row's 16dp edge, like the label on the left. |

无注释的组件：`ProviderDetailPage`、`ModelPickerSheet`、`ProvidersPage`、`SubscriptionPage`、`SubscriptionLoginSheet`

## remote（14）

远程主机：主机列表、配对、SSH 主机表单、网络详情、中继、会话备份与远程网页。

| 组件 | 含义 |
|---|---|
| `RelayTrustDialog` | First connect to a DSH Remote host (compare the identity fingerprint with the one the computer's remote plugin… |
| `HostChip` | Drawer-header chip: `● 本机 · 运行中 ⌄` / `● 电脑 · 已连接 ⌄`. |
| `LinkProgressCard` | Step-by-step connect progress: 连接服务器 → 验证主机指纹 → 启动 DSH → 建立隧道 → 登录, each done / running / failed / waiting, wi… |
| `LinkErrorBox` | A failure, said plainly, with the raw detail tucked under "详情". |
| `RemoteNetworkDetailsSheet` | Only route names, timings and IP/protocol enums reach this surface. |
| `RelayCredit` | 「服务由 liguobao/ds-harness-remote 提供」. |
| `RemoteScreen` | 远程主机 (a list page): the computers and servers this phone can drive. |
| `SshHostFormPage` | Add or edit an SSH host, with a "测试连接" that runs the real connect flow and shows each step. |
| `RemoteWebPage` | A DSH Remote Host's DSH Web through the Remote tunnel: what 网页版 opens (dsh_web_launcher.dart) while the active… |

无注释的组件：`HostKeyDialog`、`HostSheet`、`RemotePairingPage`、`SelfHostedLoginSheet`、`SessionBackupPage`

## replay（4）

运行回放：回放列表、回放页、头部与作用域。

| 组件 | 含义 |
|---|---|
| `ReplayHeader` | The top of the replay: back, the title, 「全文」; under them the transport capsule — play / pause, the progress ba… |

无注释的组件：`ReplayList`、`ReplayPage`、`ReplayScope`

## safe_mode（7）

引擎安全模式与救援：失败卡、恢复动作、横幅与设置项。

| 组件 | 含义 |
|---|---|
| `EngineFailureCard` | Card for an engine that stopped on its own: why, and what to do about it. |
| `RecoveryActions` | The buttons of the failure and safe-mode cards: one full-width primary, the secondary actions two to a row whe… |
| `SafeModeBanner` | Persistent strip for the chat and session list while the local engine is in safe mode (not dismissible), or on… |
| `SafeModeCard` | The engine page's safe-mode section: why we are here, home-level files to move aside, and the ways out. |
| `SafeModeNoticeListener` | Shows the runtime's one-off notices ("已用安全模式启动", "已恢复正常模式") as snack bars. |
| `SafeModeSettingsTiles` | Settings entries for safe mode: a manual "以安全模式启动" / "恢复正常模式" and the "自动进入安全模式" switch, which lives natively … |
| `SafeModeAutoSwitch` | "自动进入安全模式": decided natively, so it works with no UI attached. |


## session（15）

会话详情：概览、面板、产物、轨迹/改动/进度/上下文/子代理/文件页签与文件预览。

| 组件 | 含义 |
|---|---|
| `SessionArtifactsSection` | The block atop the 「文件」 tab: the latest few delivered files, and the way to the full list. |
| `SessionArtifactsPage` | Every file the conversation delivered, grouped by round, newest first. |
| `SessionDetailPage` | The whole conversation's details (a detail page): the head carries the title and a few figures, with a row of … |
| `SessionHero` | The page head: the conversation's title (two lines at most), how many rounds and whether one runs, then 用时 / 步… |
| `GlassSegments` | Capsule tabs with the [SegmentedPill] look (track, thumb, labels), but the thumb follows the [TabController]'s… |
| `TrajectoryTab` | One card per round, newest first; opened, it shows the same rows as the 本轮轨迹 sheet. |
| `ChangesTab` | Every file the conversation changed: one merged diff per file, tagged with the round that last changed it. |
| `ProgressTab` | The goal, plan mode and the todo list. |
| `ContextTab` | The context window and this conversation's tokens (the usage sheet's data), plus the usage of each round. |
| `SubagentsTab` | This conversation's subagents: the lineage first (who dispatched whom and what each is doing; a row opens its … |
| `WorkspaceFilesTab` | The workspace's files: delivered files atop the root, then the search field, path capsules and the current fol… |
| `FilePreviewPage` | Previews one workspace file ([path] as the Host knows it: absolute, or relative to the workspace). |
| `WorkspaceUploadRow` | One row, shown only while the live connection is a Remote Host whose plugin declared `workspace.upload.v1`. |

无注释的组件：`ConversationOverview`、`ConversationPanel`

## settings（79）

设置：总览与搜索、各组设置页、主题/外观/壁纸、媒体服务、诊断、后台引导与系统权限。

| 组件 | 含义 |
|---|---|
| `BackgroundGuidePage` | Platform-specific background guidance and opt-in native protection. |
| `DiagnosticsPage` | Self-service diagnostics: what the app knows about the runtime and the connection, plus a copyable report with… |
| `AutomaticDiagnosticsSection` | One opt-in, one status, one ordinary report-session entry. |
| `SystemImeDiagnosticsSection` | Only this visible, user-owned section can start a native consent request. |
| `RuntimeLaunchFacts` | The engine process as the native side observes it (never the saved preference), then the latest launch attempt… |
| `DirectEngineSettings` | Direct launch (off by default) and tawcroot launch (on by default), at most one on; a change applies only afte… |
| `LanguageSettingsTile` | 设置 → 外观: 语言 (跟随系统 / 简体中文 / English). |
| `LinuxEnvironmentTile` | The row in 设置 · 能力 that opens [LinuxEnvironmentPage] (HarmonyOS only). |
| `MediaInstallPrompt` | 「图像与视频」 · 「这台主机还没有图像与视频插件」 · 「在此主机上安装」, which installs the official market's media plugin on this host, its pr… |
| `NotificationSettingsTile` | 设置 → 对话 → 通知: the current state at a glance; opens [NotificationSettingsPage]. |
| `NotificationSettingsPage` | Master switch, one switch per kind of event, and the way back to the system settings when notifications are bl… |
| `SettingsScreen` | Settings hub: search, the overview card (account, balance, engine), then six groups by what people come to do … |
| `SettingsOverview` | The hub's overview card: who is paying (DeepSeek account or API Key) and the balance, with the engine's state … |
| `SettingsIcon` | Round tinted icon for a settings row. |
| `SettingsLineIcon` | A 20dp line icon in the secondary colour, centred in the 32dp icon slot: how rows on secondary pages show an i… |
| `SettingsTile` | One row: icon · title (+ subtitle) · value · chevron/trailing. |
| `SettingsSwitchTile` | Row with a switch; the whole row toggles. |
| `InfoRow` | Plain label/value row for read-only facts (about, diagnostics): the label where a plain row's title starts, th… |
| `SettingsSection` | A group of rows with a small, faint title above the card and an optional one-line footnote under it (title → c… |
| `SettingsSliderTile` | A title with its value at the right, the slider under it, the track running from the title's edge to the value… |
| `SettingsSegmentTile` | 设置里的分段选择行(主题、字号这类二到四选一):放得下就和标题排一行、 控件靠右;放不下(窄屏、系统大字号)就把控件放到标题下面整行显示, 选项不会被挤成竖排。左右内边距与 [SettingsTile] 相同,胶囊右缘与… |
| `VoiceModelCard` | The model's status, progress and actions, inside the settings card. |
| `SystemAsrCard` | The streaming recognizer for live captions: download (about 198 MB), progress, delete. |
| `AppIconPicker` | The four launcher icons in a row, drawn as the launcher draws them (the system's icon mask), the one on the ph… |
| `AppIconPreview` | [icon] as the launcher shows it: [size] square, cut to [mask] (an outline in 0…1, see [AppIconState.mask]; a r… |
| `AppearanceEntryTile` | 设置首页「外观」组的第一行:当前配色的色点 + 名字 · 明暗,点开 [AppearancePage]。 |
| `AppearancePage` | 设置 › 主题:明暗、配色(预设 / 自定义 / 跟随壁纸)、功能图标、桌面图标。宠物在 设置首页自成一行。 |
| `ThemeModePicker` | 三张小样:浅色、深色、跟随系统(左浅右深)。小样用当前配色画,换配色时 跟着淡变;选中的那张外面一圈主色环。 |
| `PalettePicker` | 六套预设 + 自定义(色轮),设置页窄时折行。色点画的是守卫之后、当前明暗下的 主色;选中的外面一圈同色环,下面是名字。[custom] 为 false 时只有六套 预设(首次启动的外观页)。 |
| `AccentDot` | A small filled circle (the hub row's value, the wallpaper row). |
| `CustomAccentPanel` | 自定义:色相条 + 几个推荐色。色相条和色块画的都是守卫后的颜色 —— 看到 的就是用上的。 |
| `HueSlider` | 色相条:一条守卫后的色相渐变,一颗圆钮(里面是当前色)。拖动时圆钮 跟手,主题每 ~100ms 跟一次,松手落定。 |
| `IconShortcutTile` | The row under the launcher icons. |
| `LaunchScreenSection` | The card's rows. |
| `LaunchScreenPicker` | 默认 and 自定义 as two small phones, centred as a pair. |
| `LaunchBackdropSwatches` | 自动 · 取自图片 · 白 · 黑, as small discs; the chosen one ringed. |
| `StudioGroup` | One titled group: [basics] always show, [more] sits behind a fold at the bottom. |
| `StudioCaption` | The small label over a control. |
| `StudioChoice` | A captioned row of capsules, one of which is picked. |
| `StudioSlider` | A slider over one number of the draft. |
| `StudioSwitch` | A title with a switch at its end. |
| `StudioField` | A text field over one value of the draft. |
| `StudioHexField` | A colour typed as #RRGGBB or #AARRGGBB; an empty field is "no colour". |
| `StudioLocalizedText` | A short text the pack supplies itself, in Chinese and English side by side. |
| `StudioAssetRow` | The picker for one bundled file: pick, clear, and a note when the draft names a file that is not there. |
| `ThemeStudioPreview` | One page of the app under [theme], scaled to fit: a stretch of conversation, or the new-chat page. |
| `ThemeStudioSheet` | Creates a theme from [initial] as a template, or edits it in place when [editing]. |
| `TileStylePicker` | Three previews in a row, one per [TileStyle], the chosen one ringed in the accent |
| `WallpaperSection` | The card's rows. |
| `WallpaperPicker` | 默认 and 自定义 as two small phones, centred as a pair: the launch screen card's geometry ([LaunchScreenPicker]'s r… |
| `WallpaperPhone` | One phone of the pair: its screen clipped to the phone's corners, a hairline edge, a ring in the accent when c… |
| `SpotFocus` | Which row a page was opened for. |
| `SpotAnchor` | Marks [child] as [spot]'s row: keyed [SpotKey], and the place a search result lands. |
| `MediaInlineError` | A field write's failure, in one readable line under the cards. |
| `MediaUrlSheet` | Only edits a root. |

无注释的组件：`AboutPage`、`InterfacePage`、`LinuxEnvironmentPage`、`MediaSettingsPage`、`PerformanceSettingsTile`、`PerformancePage`、`PersonalizationPage`、`PrivacyPage`、`QuickPanelItemsSheet`、`ReplyPrefsPage`、`SystemAccessPage`、`UsageStatsSection`、`VoiceSettingsTile`、`VoiceSettingsPage`、`StreamingAsrModelCard`、`IconShortcutSheet`、`ThemePacksSection`、`ThemeStudioColorsSheet`、`StudioMissingNote`、`ThemeStudioJsonSheet`、`MediaServiceDetailPage`、`MediaSettingsHomePage`、`MediaSettingsHome`、`SettingsSearchPage`

## share（17）

分享面板：卡片、图片页、链接页、文件页、二维码、模板与开关。

| 组件 | 含义 |
|---|---|
| `QrCodeView` | Paints a [QrCode]: dark modules in [color] on a [background] square with a [quietZone] of light modules around… |
| `ShareCard` | A share card, [width] logical pixels wide and as tall as its full content. |
| `ShareCodeWell` | The chat's code well for a still image: the language on the header strip, Mist highlighting, long lines wrappe… |
| `ShareImageScope` | The conversation and shared decode limit for a card's galleries. |
| `ShareGallery` | Pictures of one message laid out by [ShareGalleryLayout], [width] wide (a prompt's at most [ShareGalleryLayout… |
| `ShareImagePage` | The image page: [content] as a card, its template and toggles, then 「保存图片」 / 「分享」. |
| `SharePageLayout` | A share page's frame: the title (no close key: the sheet drags down), then [top] and [preview] scrolling as on… |
| `ShareStatusBar` | [child] with a one-line [error] above it, when there is one. |
| `ShareToggle` | An on / off capsule: ink check and label when on, a quiet label when off. |
| `ShareCardPreview` | The card at the page's width (the export keeps the card's own size), in a soft frame. |
| `ShareActionBar` | 「保存」 and 「分享」: two equal halves, 48 tall, 12 apart; the one at work shows a small ring in place of its icon. |
| `SharePanel` | The panel: its model, then its own page stack starting at the first page. |
| `SharePanelHome` | The first page: scope, what it includes, the card, then the ways out. |
| `ShareLinkPage` | 「链接」: how long it lives, then the link and what to do with it. |
| `ShareFilePage` | 「文件」: a conversation as a dsh-go file, a web page or Markdown; a delivered file as itself. |
| `MessagePickRow` | One message: a round check (ink when picked, like the filter capsules), who said it, two lines of it. |

无注释的组件：`MessagePicker`

## share_code（11）

分享码：导入、插件/个人资料分享面板、二维码页、校验与预览。

| 组件 | 含义 |
|---|---|
| `ProfileSharePreview` | Step two: what is in it, then the ways out. |
| `ShareCodeHost` | Put it once inside the home route, next to [LinkHost]. |
| `ShareCodePanel` | The link (or file) for [payload], and the ways out. |
| `ShareQrPage` | The QR code of a share link, large, on a white card (scans in both themes). |
| `ShareActionRow` | 「复制链接 · 二维码 · 分享 · 存为文件」: equal cells, a 52 round key over a one-line label, keys centred in their cells (mirr… |
| `ShareCheck` | The checklist's round check: ink-filled with a white tick when on, a hairline ring when off; greyed when the r… |
| `ProfileTile` | A profile's tile: a soft squircle with the settings glyph. |
| `ShareHero` | Head of a share sheet: [leading], a title (two lines at most) and one quiet line. |

无注释的组件：`ShareImportSheet`、`PluginShareSheet`、`ProfileShareSheet`

## share_hosted（4）

托管链接：链接列表页、行、设置磁贴与管理入口按钮。

| 组件 | 含义 |
|---|---|
| `HostedLinkRow` | One link: title, when it stops working, copy and delete. |
| `ManageLinksButton` | A quiet text button: closes the sheet it sits in and opens 「我的分享链接」. |

无注释的组件：`HostedLinksPage`、`HostedLinksSettingsTile`

## shell（39）

骨架：主壳、页面框、玻璃圆钮、会话抽屉与列表、搜索页、侧栏与自适应布局。

| 组件 | 含义 |
|---|---|
| `BrandMark` | The dsh-go mark: a fish tail with its bubble. |
| `BrandLockup` | The glyph and a wordmark on one line. |
| `HomeShell` | Home: the chat screen, with the sessions drawer pulled over it from the left. |
| `AppPage` | Frame for every secondary page (settings, engine, remote, diagnostics…). |
| `GlassIconButton` | 44dp round chrome-glass button (top bars), 22dp glyph, with press feedback. |
| `PageSectionLabel` | A short eyebrow above a group of cards when [SheetGroup.title] doesn't fit. |
| `RootGate` | App root: waits for settings and the native runtime to report in, then shows onboarding or the home shell, and… |
| `SessionSearchBar` | "搜索对话" at the top of the sessions drawer. |
| `SessionSearchPage` | Full-screen search over the active host's conversations: titles match as you type, the Host's message-content … |
| `SearchResultTile` | One search hit: highlighted title with its date, the folder when the host's conversations span several, and th… |
| `HighlightedText` | [text] with [ranges] drawn in [highlight] over [style]. |
| `SessionsDrawer` | The sessions drawer: brand and "新对话" on top, search, the workspace switcher with the list's options, the statu… |
| `NewChatButton` | "新对话": the drawer's one solid primary element, a 36dp pill. |
| `DsBotDrawerRow` | DS Bot's conversations as one row above the list: the glyph on the 20 text line, 「DS Bot」, then a breathing do… |
| `IdentityBar` | The drawer's footer: the host icon opens its details; the name and dropdown switch hosts. |
| `SystemEntryHost` | Draws nothing. |
| `UsageUpgradeNotice` | Wraps the home; draws nothing of its own. |
| `AdaptiveRail` | The rail: ≡ (the whole list) and search on top, level with the chat header's keys; the host, 网页版 and 设置 at the… |
| `AdaptiveChrome` | The resolved [AdaptiveLayout] for everything under the home frame. |
| `AdaptiveScaffold` | Lays out the home screen by [layout] |
| `DetailPanelKey` | The chat header's corner key: unfolds 对话详情 again. |
| `DetailPanelCollapseKey` | The panel's own key, at the end of its bar: folds it away. |
| `DetailSheetScope` | What a sheet's content can ask of it. |
| `DrawerFilterBar` | One row of filter capsules, the first one's edge on the drawer's 10 line. |
| `DrawerViewButton` | 「对话列表」 options: a round key at the end of the workspace row, its visible circle ending on the 10 line. |
| `DrawerFolderHeader` | A folder's row: the mark on the 20 line, the name, the member count and a chevron that turns as the folder ope… |
| `DrawerFolderBody` | A folder's members under its header, opening and closing with [ExpandReveal]. |
| `FolderMarkGlyph` | A folder's mark in a [size] slot (20 in the drawer rows). |
| `DrawerSelectionHeader` | Replaces the brand row: 全选 on the 20 line, the count centred on the drawer, 完成 where 新对话 was (same 36 pill, sa… |
| `DoneButton` | 「完成」: the 36 primary pill in 新对话's place, even padding on both sides. |
| `SelectionActionBar` | Replaces the identity bar: four equal keys, icon over label. |
| `SessionTile` | One conversation row: 44 high, the highlight on the 10 line, the title on the 20 line (plus [indent] inside a … |
| `DrawerEyebrow` | A section label in the drawer list: small, faint, on the 20 line. |

无注释的组件：`QuickPanel`、`DrawerConversationList`、`DrawerViewSheet`、`FolderEditorSheet`、`ManageFoldersSheet`、`SessionDeleteTile`

## speech（16）

语音通话：通话页、状态、计时、字幕、按键与光效。

| 组件 | 含义 |
|---|---|
| `ImageBackdrop` | The person's picture: covering, softened, darkened toward the bottom. |
| `CompanionBackdrop` | Her, on the water, without her room. |
| `CallKey` | A round key on frosted glass; [on] fills it white. |
| `HangUpKey` | The red key that ends the call, glowing softly; its receiver tips down when pressed. |
| `CallStatus` | What is happening, sliding in when it changes; [dots] breathe after it. |
| `CallTimer` | mm:ss since the call connected, with a breathing live dot; ticks on its own. |
| `HeardLine` | What the person said: up to [lines] lines, larger while they are still speaking ([speaking]) and stepping back… |
| `CaptionWindow` | [span] centred in as many lines as it needs, at most [lines]: longer text keeps its end in view, the top line … |
| `RevealText` | Her words as they arrive: the newest characters fade in one after another; past [lines] lines the oldest fade … |
| `CallField` | The field, with a faint light of the theme's colour behind where the sphere sits. |
| `CallLight` | The sphere of glass. |
| `CallEdgeGlow` | The theme's colour running faintly round the edge of the screen, as Siri's: barely there while the call waits,… |
| `CallClock` | Drives a [CallScene] from a ticker for as long as it is mounted. |

无注释的组件：`VoiceCallPage`、`CallTranscript`、`CallInk`

## star（4）

Star 提示：对话框、图片、平衡文本与宿主。

| 组件 | 含义 |
|---|---|
| `StarPromptDialog` | The dialog; pops a [StarPromptChoice]. |
| `BalancedText` | [text] centred, its lines as even as the width allows (CSS's `text-wrap: balance`): laid out in the narrowest … |
| `StarPicture` | The whale girl and her star on a soft glow of the palette, [side] square, never cropped. |
| `StarPromptHost` | Lives with the home shell; draws nothing. |


## tavern（77）

酒馆：角色、世界书、预设、正则、脚本、快速回复、会话、草稿、渠道、舞台、Live2D、视觉小说、导入导出、打包与用量。

| 组件 | 含义 |
|---|---|
| `TavernArrive` | [child] arriving: faded in and risen [offset] over [duration], [index] × [AppMotion.stagger] after its first b… |
| `TavernChannelEditPage` | Adds a channel (null) or edits one; saving a new one also starts using it. |
| `TavernAuxiliaryTile` | 酒馆设置 › 辅助模型: where 导演, picking who speaks in a group and secrets go. |
| `TavernChapterBreak` | A chapter's start in 小说: a hairline each side of when it picks up. |
| `TavernComponentView` | [component] as a card in the story. |
| `TavernSection` | The home's four sections. |
| `TavernInkScope` | The colours the story below is drawn in. |
| `TavernNameColors` | The card's own name colours (extensions.dshgo.theme.names), over the story: [tavernNameColor] reads them first… |
| `TavernPromptSegmentTile` | One part of the prompt: who says it, where it came from, its tokens; a tap shows the text (long-press copies i… |
| `TavernWorldHitTile` | A lorebook entry that went in: its name, the key that matched, and why. |
| `TavernIntakeHost` | Draws nothing. |
| `TavernIslandMessage` | The message the islands under it are in: what their scripts read of the story starts there (its floor, its var… |
| `TavernBookEntryRow` | An entry in the list: its name, its keys, 常驻 if always on, and a switch. |
| `TavernLorebookEntryPage` | One entry, edited; [entry] null for a new one, added on save. |
| `TavernLorebookBindingTile` | A row saying how many lorebooks [scope] has bound; it opens the picker. |
| `TavernPackCardExportPage` | A character's card with the chosen resources of its active packs. |
| `TavernPackDraftExportPage` | A new .dshpack from a draft: its character's declarations and changes, the chosen lorebooks as resources. |
| `TavernPackIssueText` | One diagnostic line; a blocking one in the error colour. |
| `TavernPersonaAvatar` | A persona's round picture, or its first character. |
| `TavernPersonaKey` | The composer's left key: who you are in this chat. |
| `TavernReading` | [child] (the transcript) under the reading settings, and under a card's own [accent], [names] colours and font… |
| `TavernStepper` | − value +. |
| `TavernStoryCard` | The long image: the cover's heading, the lines, and where it was written. |
| `TavernVnCast` | One of a group's cast, as the stage shows them: name, picture, sprites. |
| `TavernPortrait` | The card picture, or — for a card without one — a quiet field in the theme's container colour with the name's … |
| `TavernFigure` | A figure at a glance: a small label over a number (舞台 › 本回合, 用量). |

无注释的组件：`TavernAudioSection`、`TavernBookmarksPage`、`TavernBranchesPage`、`TavernCanvasView`、`TavernChannelsPage`、`TavernCharacterEditPage`、`TavernCharacterPage`、`TavernChatPage`、`TavernChatToolSection`、`TavernDiceSheet`、`TavernDraftHistoryPage`、`TavernDraftPage`、`TavernDraftPromptPage`、`TavernDraftTrialPage`、`TavernDraftsPage`、`TavernGroupNewPage`、`TavernGroupPage`、`TavernHomePage`、`TavernInspectorPage`、`TavernHtmlIsland`、`TavernLibraryBookPage`、`TavernLive2dTile`、`TavernLorebookPage`、`TavernLorebookTestPage`、`TavernLorebooksPage`、`TavernMessageEditPage`、`TavernNumberTile`、`TavernPackBindingsPage`、`TavernPackPage`、`TavernPackPreviewPage`、`TavernPacksPage`、`TavernPersonasPage`、`TavernPersonaEditPage`、`TavernPresetPage`、`TavernPresetsPage`、`TavernQuickRepliesPage`、`TavernRegexEditPage`、`TavernRegexPage`、`TavernRegexTestPage`、`TavernImportReportPage`、`TavernRunsPage`、`TavernScriptsPage`、`TavernSearchPage`、`TavernSettingsPage`、`TavernStageTab`、`TavernStagePanel`、`TavernStorybookPage`、`TavernToolPolicyGroup`、`TavernToolStrip`、`TavernUsagePage`、`TavernVisualNovelView`

## terminal（7）

终端：终端页、屏幕、键盘、状态栏与卡片外壳。

| 组件 | 含义 |
|---|---|
| `TerminalKeyboard` | Opens the soft keyboard while [focusNode] has focus and [enabled], and turns IME edits into terminal input. |
| `ExtraKeysRow` | Twelve equal-width cells across the card, each label centred in its cell. |
| `TerminalStatusBar` | [ExtraKeysRow]'s stand-in when the shell can't take input: a short status on the left and at most one action, … |
| `TerminalPage` | The conversation's terminal (a full-screen detail page): the bar with 「终端」 over the current directory, a row o… |
| `TerminalCardFrame` | The card shell: the engine log card's dark surface (dark in both themes), with the dark theme inside so button… |
| `TerminalCardPlaceholder` | A card with nothing but a status in its bottom slot (loading the list). |
| `TerminalScreen` | One tab's screen inside the card. |


## theme（11）

主题渲染部件：背景、玻璃表面、遮盖、转场与动效作用域（OASX 已在 theme 变更迁到 ui/themes/ 与 lib/themes/）。

| 组件 | 含义 |
|---|---|
| `AppBackdrop` | 全屏页面背景:**竖向雾蓝渐变 + 两团极淡的光**。 |
| `BackdropVeil` | [AppBackdrop] 的一角:同一张背景,只画底部 [solidHeight] + [feather] 这一条, 底部 [solidHeight] 实心,往上 [feather] 缓缓淡出。 |
| `BackdropFrame` | Where a column sits inside the page backdrop behind it. |
| `TopFade` | Page-coloured fade under the status bar and floating top buttons. |
| `GlassSurface` | 玻璃表面:**模糊背后的内容 → 叠半透明填充 → 发丝描边 + 顶边高光 → 外投影**。 |
| `SlidingGlass` | The glass of a panel that slides in and out on [motion] (0..1): an opaque fill while it moves, since a moving … |
| `GlassOverNativeView` | [child]'s glass without its blur, for chrome floating over a web page: the page is a native view, which a back… |
| `AppMotionScope` | 告诉子树当前是不是灵动档([AppMotion.fluid])。挂在 `MaterialApp.builder` 里; 树上没有它(测试、独立预览)就是标准档。 |
| `SheetRecedePage` | Around a page. |
| `SheetRecedeSheet` | Inside a sheet: tells the page how far up it is. |
| `ThemeRevealHost` | 换深浅色时从手指处揭开新配色(灵动档)。 |


## update（4）

更新：启动检查、更新弹层、设置磁贴与徽章。

| 组件 | 含义 |
|---|---|
| `UpdateLaunchCheck` | Mounted once in the home shell; draws nothing. |
| `AppUpdateTiles` | 设置 → 关于: 「检查更新」 (marked when a new version is waiting) and the daily automatic check switch. |
| `UpdateBadge` | The "new version" mark: a dot and a short label on a tinted pill. |

无注释的组件：`UpdateSheet`

## wallpaper（4）

壁纸：背景、编辑页、预览页与示例聊天。

| 组件 | 含义 |
|---|---|
| `WallpaperSampleChat` | A short conversation laid out as the chat lays out its own: the header's pieces, a question, an answer, the co… |

无注释的组件：`WallpaperBackdrop`、`WallpaperEditorPage`、`WallpaperPreviewPage`

## web（10）

网页版：网页首页、本地网页屏、WebView 页、模式切换入口与承载壳。

| 组件 | 含义 |
|---|---|
| `DshWebOpenScope` | A page that decides how it is left for DSH Web: [openDshWeb] from inside it (its rows that say 「在网页版编辑此项」) han… |
| `LocalWebScreen` | The official DSH Web UI served by the local engine: the fallback for anything the native UI doesn't do yet (pl… |
| `ModeHome` | The app's home in the chosen 界面. |
| `WebModeKey` | The drawer's quiet switch to 网页模式: a round glass key the height of 新对话 beside it, with 界面's own mark (the glob… |
| `WebMarkButton` | The app's mark in a round glass key: the handle's face, and — on a page with no handle (网页版) — the marker in D… |
| `WebHandleButton` | The handle: 网页模式's one key, opening its ways back to the native app. |
| `WebHome` | 网页模式's home page. |
| `WebEntryHost` | The ways in from the rest of the phone while the web page is the home (网页模式's counterpart of SystemEntryHost). |
| `WebViewPage` | Full-bleed WebView with floating glass controls (back · title · reload · open). |
| `RendererGone` | The renderer went away (crashed, or killed in the background): one quiet line in place of the page — 「网页已关闭 · … |


## workshop（33）

创意工坊：浏览/已安装列表、详情、发布表单、草稿与上传、举报与条目行。

| 组件 | 含义 |
|---|---|
| `WorkshopBrowseSliver` | The slivers of the 发现 tab. |
| `WorkshopItemRow` | One catalogue row: square · title / author · one line · the capsule. |
| `WorkshopCompanionAutoCover` | Mount once per attempt, with a new key when the source or attempt changes. |
| `WorkshopInstalledSliver` | The slivers of the 已安装 tab. |
| `WorkshopInstalledTile` | One installed row: square · title · one line of status · a mark when the row wants attention. |
| `WorkshopInstalledAvatar` | The row's square: the item's own tint when its identity is trusted, a plain mark when all that is known is tha… |
| `WorkshopMineSliver` | The slivers of the 我的投稿 tab. |
| `WorkshopSubmissionRow` | One submission: square · title / kind · version · the status chip. |
| `WorkshopAuthorGateView` | The gate as a designed state: one glyph, one line, at most one button (登录 / 重试 / 查看说明). |
| `WorkshopReasonField` | A reason is one paragraph: the workshop refuses line breaks and other control characters, so Enter finishes th… |
| `WorkshopPublishFrame` | The page's frame at every step: the title, one column, and the step's primary button (when it has one) pinned … |
| `WorkshopPublishBusyLabel` | The label of a busy primary button: a small ring and what is going on. |
| `WorkshopPublishSourceList` | Local packages and a ZIP picker. |
| `WorkshopPublishForm` | The metadata form for one source. |
| `WorkshopPublishRights` | The rights tick: 「投稿」 is only sent with it, and only the person can give it. |
| `WorkshopPublishReview` | What was packed, as the workshop will show it, and the rights tick that 「投稿」 needs. |
| `WorkshopCoverThumb` | A cover in the item's square (the shape of `WorkshopEntryAvatar`). |
| `WorkshopPublishPreviewGroup` | The form's 「预览图」 (a pet) or 「封面」 (a companion) group. |
| `WorkshopPublishPreviewRow` | The packed result's 「预览图」 row: what picture, if any, will be public with it. |
| `WorkshopPublishLetGo` | The quiet text action, with what went wrong the last time it was tried said above it. |
| `WorkshopAvatar` | The item's square, app-store style, for when there is no picture: the title's first letter on a tint the item … |
| `WorkshopPreviewImage` | The picture itself. |
| `WorkshopEntryAvatar` | The item's square with its public picture when the workshop has one for this release, and the letter square ot… |
| `WorkshopPreviewPanel` | The picture at a size it can be judged by, in the item's detail. |
| `WorkshopGetButton` | 获取 / 更新 / 已安装, or a small ring while this item is being installed. |
| `WorkshopNote` | One or two lines beside a small mark: a refresh that failed, a version that was withdrawn. |

无注释的组件：`WorkshopDisclosureView`、`WorkshopInstalledSheet`、`WorkshopItemSheet`、`WorkshopSubmissionSheet`、`WorkshopPublishPage`、`WorkshopReportSheet`、`WorkshopScreen`

## workspace（5）

工作区：目录选择弹层、目录浏览器、切换器与设置页。

| 组件 | 含义 |
|---|---|
| `DirectoryLocationsSheet` | The picker's first step (a sheet): places to start, recent places, 「输入路径」. |
| `DirectoryBrowserPage` | The full-page browser: one level of the host's folders at a time. |
| `WorkspaceSwitcher` | The row in the drawer. |

无注释的组件：`WorkspaceSheet`、`WorkspacesPage`

## `ui/` 之外的组件（不登记、不迁）

dsh-Go 还有少量 Widget 定义在 `app/lib/ui/` 之外。它们不是可复用的通用组件，也不进本清单：

| 文件 | 内容 | 不登记的处置 |
|---|---|---|
| `app/lib/pets/pet_overlay_bridge.dart`、`pets/pet_voice_dialog.dart` | 桌宠覆盖层桥接与语音弹层 | dsh-Go 桌宠域的专用 UI；OASX 还没有桌宠页面，等 `ui/pets/` 落地时随域实现 |
| `app/lib/links/app_links.dart` | 外部链接 Widget | 平台/业务入口，不是通用组件 |
| `app/lib/plugins/seams/plugin_seat.dart`、`seams/adapters/{cordis,schema_config,dsh_ui_panel}_adapter.dart` | 插件座位与声明式适配器 | 声明式组件，本变更明确不做 |
| `app/lib/ui_config/widgets/{ui_config_status,from_ui_json_badge}.dart` | `ui_config` 声明式界面状态与徽标 | 声明式界面覆盖，不做 |
| `app/lib/app.dart`、`dev/runtime_probe_main.dart` | App 装配入口、运行时探针入口 | 不是组件 |

另有 `ui/chat/dsh_ui/`（dsh-ui 围栏、genui 方言、节点模型）与 `ui/plugins/view/`（插件视图 JSON 组件树）属于声明式组件，按 `design.md` §1 不做，也不逐个登记。
