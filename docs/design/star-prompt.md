# 求 star 的提示

> 2026-12-17 · 基于 solana `998a965`。范围：邀请用户去 GitHub 给 OAS 点 star（star 仓库是 `nearaura/OnmyojiAutoScript`，不是本仓库 OASX）。入口有三个：对话框（最多问五次）、「设置 › 关于」里的一行，以及 OASX 更新面板里的快捷动作；三处目标都是 OAS。

**结论**：OASX 在前台累计用满 **30 分钟**后，等你在应用里闲下来，弹出一个对话框：不知火捧着一颗星星的插画、一句「不知火已经在 OASX 里陪你半个小时啦~」、一段请求，和三个键「去 GitHub 给 OAS 点 Star」「已经给 OAS 点过啦」「下次再说」。点前两个永不再问；点「下次再说」（或返回、点外面）的，累计用满 **2、5、10、20 小时**时再各问一次，每次换一段话，第一句写实际时长（「陪你 5 个小时啦~」），最后一次明说是最后一次，之后不再问。Windows、macOS、Linux、Android、iOS、Web 六端都支持，按设备各自累计。整个提示由编译参数 `OASX_STAR_PROMPT` 控制，默认关闭；正式发行包由发布工作流打开（§5）。「设置 › 关于 › 给 OAS 点个 star」和更新面板里的同一 Star 动作不受开关影响；只要更新面板打开，面板里的 Star 按钮就显示，不因提示已结束而隐藏。

## 1. 出现时机

**计时**：只算 OASX 在前台可见（`AppLifecycleState.resumed`）的时间，所有启动累加，按设备记在本机。桌面窗口最小化、失焦或隐藏到托盘，移动端切后台或锁屏，Web 标签页隐藏，都不算。每分钟记一次，离开前台时再记一次；进程被杀最多丢一分钟。用的是单调时钟，改系统时间不影响。开关打开时从启动就开始计，首次引导、登录页期间也算；问完五次或已结束后不再计。六端各记各的，不跨端同步。

| 第几次 | 何时到期 | 第一句 |
|---|---|---|
| 第一次 | 累计 30 分钟 | 陪你半个小时啦~（拖到满 1 小时才弹出的，写「一个小时」） |
| 第二次 | 累计 2 小时 | 陪你 N 个小时啦~（N 向下取整，下同） |
| 第三次 | 累计 5 小时 | |
| 第四次 | 累计 10 小时 | |
| 第五次（最后） | 累计 20 小时 | |

每一档还要比上次弹出时多用满 **1 小时**：上一次因为一直不空闲拖晚了，下一次不会紧跟着弹。

**到期后**，下面全都满足、并且保持 3 秒，才弹出；任何一条不满足就等，条件变化时或一分钟后再看：

| 不弹的情形 | 怎么判断 |
|---|---|
| 首次引导或启动落点不是主骨架 | 启动落点由 [`root-gate`](../openspec/changes/root-gate/design.md) 判定；提示挂在主骨架 `ui/skeleton/skeleton.dart` 上，引导页（`OnboardingRoute`）、登录页（`LoginRoute`）、存储与本地化就绪完成前主骨架不在 |
| 应用不在前台可见 | `AppLifecycleState` 不是 `resumed`：桌面窗口最小化、失焦或隐藏到托盘；移动端切后台、锁屏；Web 标签页隐藏 |
| 有弹层或占用页盖着 | 根导航栈顶是模态路由（`showAppDialog` 等 `PopupRoute`，由 `app.dart` 的导航观察者写入共享的 `modalOverlayProvider`）；窄屏停在 `/menu`、`/menu/<分组>` 菜单页（`StarPromptHost.menuOpen`） |
| 正在打字 | 键盘弹着（`viewInsets.bottom > 0`），或有输入框持有焦点（参数表单、搜索等） |
| 别的提示正在出现 | 通知横幅 `ui/notifications/notice_host.dart` 正在显示（横幅列表非空）；本提示通过通知系统的 `ModalGate` 与别的模态互斥、按 FIFO 等待许可（现有代码里实际申请该许可的只有本提示和 `ui/home/notification_test_view.dart` 的测试入口） |

模态互斥沿用通知系统的「模态等待与收尾」方案。安静条件保持 3 秒后，`StarPromptHost` 通过 `modalGateProvider` 获取共享的 `ModalGate`，以本次 host 实例的稳定 owner 调用 `acquire(owner)`。同一 owner 同时只有一个申请，等待期间不记录展示次数。许可到手后检查 host 仍存活、提示仍到期且未结束，并重新检查路由、前台、焦点和横幅等安静条件。若条件不满足，立即释放许可，等条件重新稳定 3 秒再申请。等待期间条件变化或 host 销毁时调用 `cancel(owner)`，处理 `ModalCancelled`；若取消与授予同时发生，授予后的检查负责退出并释放。真正显示前调用 `shown()`，弹窗关闭、显示失败或 host 销毁后都在 `finally` 中 `release(permit)`。`_showing` 覆盖申请到释放的整个过程，进入时置位，`finally` 清除。许可规则不受事件通知开关影响。方案出处见[通知系统设计 §6](../openspec/changes/add-notification-system/design.md#6-模态等待与收尾)与[模态许可规范](../openspec/changes/add-notification-system/specs/notifications/spec.md#requirement-模态许可按顺序等待并释放)。

OAS 里正在跑的任务不拦：提示只看你当前在 OASX 界面上的操作状态，脚本照常运行。

## 2. 频率

| 你做了什么 | 之后 |
|---|---|
| 去 GitHub 给 OAS 点 Star | 用系统浏览器打开 OAS 仓库（`https://github.com/nearaura/OnmyojiAutoScript`），永不再问。不知道、也不去查你到底点没点 |
| 已经给 OAS 点过啦 | 永不再问 |
| 下次再说，或返回、点外面 | 到下一档再问（§1）；第五次之后不再问 |
| 设置 › 关于 › 给 OAS 点个 star | 打开 OAS 仓库，并保存「不再提示」；编译开关关闭时也生效 |
| OASX 更新面板 › 给 OAS 点个 star | 打开 OAS 仓库，并保存「不再提示」；与关于页入口共用同一动作，编译开关关闭时也生效；只要面板打开就显示，不因提示已经结束而隐藏 |

对话框一出现就记下（次数和当时的累计时长），中途被杀进程按「下次再说」算。

## 3. 形式

```
╭──────────────────────────────────╮
│           ( 不知火 )             │  插画贴纸 ≤192，背后一圈很淡的主题色光晕
│      不知火已经在 OASX           │  titleLarge · 居中 · 两行等宽（不让「啦~」单独一行）
│      里陪你半个小时啦~           │
│   OAS 是 OASX 连接的免费开源脚本项目…… │  bodyMedium · onSurfaceVariant · 居中
│      拜托你啦~ 这真的很重要！！      │  bodyMedium w600 · 主色
│ ┌──────────────────────────────┐ │
│ │      ☆ 去 GitHub 给 OAS 点 Star      │ │  填充主键，通栏
│ └──────────────────────────────┘ │
│         已经给 OAS 点过啦             │  文字键 · 主色
│             下次再说              │  文字键 · 三级文字色
╰──────────────────────────────────╯
```

- **卡片**：用公共弹层 `ui/common/app_overlay.dart` 的 `showAppDialog`（液态玻璃材质、背景采样），内容宽度上限 340dp（`showAppDialog` 默认留白之后，360dp 窄屏实际约 248dp），六端同一上限（桌面也不拉宽）。内容放在 `SingleChildScrollView` 里，矮窗口或大字号时滚动，不溢出。
- **插画**：不知火捧星的方形贴纸，真源放 `docs/assets/star/`，打包到 `app/assets/star/`（见 `docs/architecture.md` §6 资产约定）。素材未到位前不出图，标题和正文照常显示。有图时边长取对话框可用高度的 30%，限制在 112～192dp，不裁切。
- **入场**：对话框本身淡入；不知火从 0.86 倍、低 14dp 处轻轻弹起，略过 1 倍再落定（560ms，`easeOutBack`）。系统或应用「减少动效」（`AppMotion.reduced`）时直接显示。
- **返回、点外面**：等于「下次再说」。没有 ×。

## 4. 文案

文案全部按 OASX 的 `app/lib/l10n/base_messages.dart` 写：`zh_CN` / `en_US` 两张 `Map<String, String>` 各加同样的 key，key 两边必须一致（由 `test/l10n/base_key_parity_test.dart` 守卫）。文案保持纯 `key → 字符串` 映射，不引入复数格式：标题拆成三个 key，`starPromptTitleHours` 里的 `{hours}` 由代码替换为向下取整后的整数（0 走 Half、1 走 One）。`starPromptSettingsRow` 在设置 › 关于和更新面板用；打不开浏览器时的轻提示 `starPromptUrlCopied` 用 `showFeedback` 显示。

| key | 位置 | 中文 | English |
|---|---|---|---|
| `starPromptTitleHalf` | 第一句（0 档） | 不知火已经在 OASX 里陪你半个小时啦~ | Shiranui has kept you company in OASX for half an hour now~ |
| `starPromptTitleOne` | 第一句（1 档） | 不知火已经在 OASX 里陪你一个小时啦~ | Shiranui has kept you company in OASX for an hour now~ |
| `starPromptTitleHours` | 第一句（N 档） | 不知火已经在 OASX 里陪你 {hours} 个小时啦~ | Shiranui has kept you company in OASX for {hours} hours now~ |
| `starPromptBody` | 正文 | OAS 是 OASX 连接的免费开源脚本项目。如果它让你的体验更好了一点，拜托去 GitHub 给 OAS 点个 Star 支持一下，这对不知火是很大的鼓励！ | OAS is the free and open-source automation project that OASX connects to. If it’s made your experience a little better, please give OAS a Star on GitHub — it means so much to Shiranui! |
| `starPromptPlea` | 请求 | 拜托你啦~ 这真的很重要！！ | Pretty please~ It really matters!! |
| `starPromptBody2` | 第二次正文 | 看来你挺喜欢这里嘛！去 GitHub 给 OAS 点个 Star 只要几秒钟，却能让更多人发现 OAS，不知火也会更有干劲！ | Looks like you like it here! Giving OAS a Star on GitHub takes a few seconds, helps more people find OAS, and keeps Shiranui going! |
| `starPromptPlea2` | 第二次请求 | 就差你这一颗星星啦~ | Just one star from you~ |
| `starPromptBody3` | 第三次正文 | OAS 是免费开源的，大家的 Star 能让更多人看到它。如果它帮到了你，就去 GitHub 给 OAS 点颗星星吧，不知火会很开心！ | OAS is free and open source, and your Stars help more people discover it. If it’s helped you, would you give OAS a Star on GitHub? It would make Shiranui happy! |
| `starPromptPlea3` | 第三次请求 | 不知火眼巴巴地等着呢~ | Shiranui is waiting here with hopeful eyes~ |
| `starPromptBody4` | 第四次正文 | 这么久了，不知火一直都在。如果通过 OASX 使用 OAS 已经成了你的日常，去 GitHub 给 OAS 点个 Star，就是对 OAS 作者的一份支持。 | Shiranui has been here all along. If using OAS through OASX has become part of your day, giving OAS a Star on GitHub is a lovely way to support its author. |
| `starPromptPlea4` | 第四次请求 | 求求你啦，就点一下下~ | Pretty please, just one tap~ |
| `starPromptBody5` | 第五次正文 | 这是不知火最后一次问你啦。不管点不点，不知火都会一直陪着你。要是愿意的话，就去 GitHub 给 OAS 点个 Star，让不知火开心一下吧！ | This is the last time Shiranui will ask. Star or not, Shiranui will stay with you all the same. If you’d like, giving OAS a Star on GitHub would make Shiranui very happy! |
| `starPromptPlea5` | 第五次请求 | 最后一次，拜托啦！ | Last time, pretty please! |
| `starPromptStar` | 主键 | 去 GitHub 给 OAS 点 Star | Star OAS on GitHub |
| `starPromptDone` | 次键 | 已经给 OAS 点过啦 | Already starred OAS |
| `starPromptLater` | 第三键 | 下次再说 | Maybe later |
| `starPromptSettingsRow` | 设置行/更新面板 | 给 OAS 点个 star | Star OAS on GitHub |
| `starPromptUrlCopied` | 复制兜底 | 没打开浏览器，仓库地址已复制到剪贴板 | Couldn’t open the browser — repository link copied |

## 5. 发行开关

- 常量 `starPromptEnabled = bool.fromEnvironment('OASX_STAR_PROMPT')`，默认 `false`。关闭时自动提示不启动，不计时、不加载或写回记录、不弹窗。用户主动点击设置里的「给 OAS 点个 star」时，仍打开仓库，并通过 `finish()` 保存「不再提示」，供以后启用自动提示的版本读取。
- **正式发行包打开**：`.github/workflows/release-*.yml` 的构建命令加 `--dart-define=OASX_STAR_PROMPT=true`。已改：Android 的通用与分 ABI 两条 `flutter build apk`、`flutter build windows`、`flutter build web`。`release-msix.yml` 里没有 Flutter 构建步骤（打包的是已构建产物），不需要改；macOS、Linux 随对应发行工作流落地时补齐。本地 debug/profile、CI 校验和未标记的构建默认关闭自动提示；用户主动使用设置行或更新面板 Star 动作时按上一条保存结束状态。
- 不用远程配置：是否展示只由发行构建的编译开关决定，调整要发新版本。

## 6. 合规

- **只是邀请**：不点 star 也能使用全部功能；三个选择都不影响 OASX 或 OAS 的任何功能、任务与配置。
- **不追踪**：不联网，不调 GitHub API。本机只记累计前台时长、问过几次、上次问时的累计时长、是否结束，存在 `store/` 门面的 kv 表（键 `community.star_prompt`），不离开设备，不写应用日志。
- **读写失败照常运行**：记录读不出来时，这次运行从零计时、不回写，免得覆盖以前存下的「已经给 OAS 点过啦」；写不进去时，只在这次运行里生效。

## 7. 实现

按 `docs/architecture.md` 的分层和依赖方向落地：

| 文件 | 内容 | 依赖 |
|---|---|---|
| `app/lib/state/community/star_prompt_state.dart` | `StarPromptRules`（档位、`gap`、`tick`、`settle`）、`StarPromptRecord`（`used` / `shows` / `askedAt` / `finished`，`nextAt` / `due` / `over`，JSON v1）、`StarPromptController extends Notifier<StarPromptRecord>`（加载、写回、前台计时、`shown()`、`finish()`、`due`）、编译开关 `starPromptEnabled` 与 `starPromptGateProvider`、单调钟 `starPromptClockProvider`、打开外链的 `starPromptLinkOpenerProvider`、`starProjectPage`（`https://github.com/nearaura/OnmyojiAutoScript`） | `flutter_riverpod`、`package:oasx/store/store.dart`（`storageReadyProvider` + `StructuredStore`）、`url_launcher`；不依赖 `ui/`，不依赖其他业务域 state |
| `app/lib/state/common/modal_overlay_state.dart` | `modalOverlayProvider`：根导航上是否有模态路由的共享信号，供提示与通知可见性共用 | 无 |
| `app/lib/ui/community/star_prompt_dialog.dart` | `StarPromptChoice`（`star` / `done` / `later`）、`showStarPrompt(context, {hours, ask, onShown})`、`StarPromptDialog`（文案按 `ask` 选档、`balanceTitle` 两行等宽标题、`easeOutBack` 入场） | `l10n/l10n.dart`、`ui/common/app_overlay.dart`、`ui/themes/motion.dart`；不引其他 `ui/<域>/` |
| `app/lib/ui/community/star_prompt_host.dart` | `StarPromptHost`：挂在主骨架里，监听记录、通知与焦点/键盘/路由/生命周期状态，算出「安静」场景；满足后等 `settle` 3 秒，申请共享模态许可并复查条件后再弹；按 §1 取消等待和释放许可，维护 `_showing` 防重入 | `state/community/star_prompt_state.dart`、`state/notifications/notifications_state.dart`（横幅与 `modalGateProvider`）、`state/common/modal_overlay_state.dart`、`notices/modal_gate.dart`、本域 `star_prompt_dialog.dart`、`ui/common/star_project_link.dart` |
| `app/lib/ui/common/star_project_link.dart` | `openStarProject(ref, context)`：`finish()` 结束提示、打开 OAS 仓库，失败时复制地址并用 `showFeedback` 提示；对话框、设置行和更新面板共用 | `state/community/star_prompt_state.dart`、`ui/common/feedback.dart`、`flutter/services.dart` |
| `app/lib/ui/skeleton/skeleton.dart` | `_MainFrame` 里挂 `StarPromptHost`（只装配，不改布局和路由逻辑；`menuOpen` 取自 `NarrowPage`） | `ui/community/star_prompt_host.dart`（骨架在顶层，允许引用业务域） |
| `app/lib/ui/settings/settings_view.dart` | 「关于」分组加一行「给 OAS 点个 star」：走 `openStarProject`，开关关闭时也生效 | `ui/common/star_project_link.dart` |
| `app/lib/app.dart` | 根导航观察者把 `PopupRoute` 变化写进 `modalOverlayProvider`（通知可见性也改读它）；编译开关打开时在 `initState` 订阅 `starPromptProvider`，让首次引导、登录页期间也开始计时 | `state/common/modal_overlay_state.dart`、`state/community/star_prompt_state.dart` |
| `app/lib/ui/home/notification_test_view.dart` | 通知测试页加一行「触发求 star 提示」：经 `starPromptPreviewProvider` 请求预览，和「申请模态许可」交错验证排队；预览不写记录、不结束 | `state/community/star_prompt_state.dart` |
| `app/lib/l10n/base_messages.dart` | 上表词条的中英两份 | 无 |
| `.github/workflows/ci.yml`、`release-android.yml`、`release-web.yml`、`release-windows.yml` | CI 加关闭态的聚焦测试；发布构建加 `--dart-define=OASX_STAR_PROMPT=true` | 无 |
| `docs/assets/star/` → `app/assets/star/` | 不知火捧星贴纸的真源与打包产物（素材待补） | 资产真源约定，见 `architecture.md` §6 |

耦合口径：
- `StarPromptHost` 读取 `starPromptProvider`、`starPromptGateProvider` 和通知横幅状态，并通过通知系统的 `modalGateProvider` 申请共享许可。许可的申请、取消与释放按 §1 执行。弹窗出现前调 `shown()`，`StarPromptDialog` 返回 `star` 或 `done` 时调 `finish()`，`later` / `null` 保留本次展示记录。通知测试页的预览请求（`starPromptPreviewProvider`）走同一条安静与许可路径：点 `star` 只打开外链，不调 `shown()` / `finish()`，也不改记录。
- 计时和记录只在 `StarPromptController` 里改，UI 不直接写记录。
- `starProjectPage` 和 `starPromptLinkOpenerProvider` 是唯一打开仓库的入口；对话框、设置行和更新面板都走它，不各写一份 URL。
- 记录读写只经 `store/` 门面；业务键和 JSON 版本归 `state/community/star_prompt_state.dart`。

## 8. 测试

- `app/test/state/community/star_prompt_test.dart`：29 分钟不弹、30 分钟弹；只在 `resumed` 时计时、切后台不计入、跨启动累加；「下次再说」后按档位再问，拖晚的下一档至少隔 1 小时；第五次之后不再问、不再计时；`shown()` 记下次数与当时的累计时长并写回；`finish()` 永久结束后重启仍不再问；开关关闭时不计时、不读写，但仍保存设置行或更新面板 Star 动作写下的结束状态；记录读不出来时从零计时且不回写、存储不可用时照常运行；记录 JSON 版本、字段非法值的解析。
- `app/test/ui/community/star_prompt_test.dart`：安静满 3 秒才弹、同一次运行不重复弹、未到期不弹；模态浮层、通知横幅、键盘、输入框焦点、`/menu` 菜单页、非前台时都不弹，条件解除后重新计时并弹；`ModalGate` 被占用时排队、等待期间条件失效就取消排队、恢复安静后重新申请；三个选择的结果（`later` 不结束、`done` 与 `star` 结束、`star` 打开 OAS 仓库）、打不开浏览器时复制地址并轻提示、返回键等于「下次再说」、通知测试页的预览请求弹窗但不写记录；五档正文与请求各不相同、第一句按实际时长换档、英文文案、减少动效；360×780 × 1.3 倍字号与 1280×800 的几何（不溢出、内容宽度受限、主键通栏）。
- 未覆盖：不知火插画与浅/深色 golden（`docs/assets/star/` 素材待补，落地时按 §3 的尺寸规则补图并加 golden）；「设置 › 关于」行和更新面板的 Star 动作只做装配，行为经 `openStarProject` 与对话框共用同一条路径覆盖；更新面板每次打开都显示 Star、提示结束后仍显示、编译开关关闭时仍显示，由 release-and-update 的更新面板 widget 测试覆盖；系统浏览器外链留给平台人工验收。
- 平台人工验收按 `AGENTS.md`：Windows 与 Web 各跑一遍，移动端（Android/iOS）在可用真机或模拟器上补验，macOS、Linux 在对应环境验一次；没验的写明未运行。

## 9. 代码质量管理体系

本章为实施时的验收要求。检查命令在 `app/` 目录运行，新增功能测试随实现落地，执行结果按实际记录。

### 检查命令与守卫

| 检查 | 命令 | 验收内容 |
|---|---|---|
| 格式 | `dart format --output=none --set-exit-if-changed lib test` | 遵循现有 Dart 格式 |
| 静态分析 | `flutter analyze --no-fatal-infos` | 遵循 `analysis_options.yaml`，异步动作、订阅与计时器有明确收尾 |
| 存储边界 | `dart run tool/check_store_boundary.dart` | 业务经 store 门面读写，业务键与 JSON 格式留在 community 域 |
| 架构守卫 | `flutter test test/arch` | community state 不引用 UI 或其他业务 state；设置页和更新面板经 `ui/common/star_project_link.dart` 单一入口操作外链；UI 域间遵循依赖方向 |
| 本地化 | `flutter test test/l10n/base_key_parity_test.dart` | 中英文 key 一致 |
| 业务与模态回归 | `flutter test test/state/community/star_prompt_test.dart test/ui/community/star_prompt_test.dart test/notices/modal_gate_test.dart` | 覆盖 §8 与下表契约 |
| 全量回归 | `flutter test` | 现有调用流程无回归 |

插画落地时，在同次资产改动中提供真源到打包资源的同步命令及 `--check` 模式，检查内容与路径一致，并接入 CI 的 `analyze` job。本设计阶段素材待补，现有 `app/tool/` 尚无该域资产检查器，实施时补齐实际命令后再验收资产。

### 契约与验证矩阵

| 契约 | 自动化验证 | 平台验证 |
|---|---|---|
| 前台计时、跨启动恢复、五档与最小间隔 | state 测试使用可控单调钟与隔离存储，直接断言各时间边界及写回值 | 六端分别检查切后台、恢复与退出，桌面另查失焦和托盘，Web 查标签页隐藏 |
| 公告与 star 共用单一模态许可 | UI 测试使用真实 `ModalGate`，验证 star 等待他方、等待中条件失效即取消、授予后复查条件、显示结束释放许可；测试页预览走同一路径但不写记录 | Windows、Web 在通知测试页用「申请模态许可」与「触发求 star 提示」交错触发，其余端按环境补验 |
| 关闭开关的自动提示无存储副作用 | 测试覆盖开关 false 时的启动与等待，断言未读取或写入记录 | 未标记构建启动后无自动提示 |
| 设置行/更新面板入口永久结束提示 | 测试覆盖开关 false 时主动点击、保存结束状态、开启后跨启动恢复，以及读写失败；更新面板 widget 测试断言只要面板打开就显示 Star，提示结束后仍显示 | 验证打开 OAS 仓库及失败时复制链接反馈 |
| 开关启用后的正常行为 | CI 用 `--dart-define=OASX_STAR_PROMPT=true` 编译并重跑同一批 community 测试，确认开关打开时接线可编译、测试行为不变 | 正式发行构建检查开关传参 |
| OAS 文案与外链一致 | UI 测试覆盖中英文五档正文与请求，外链替身断言完整 OAS URL | 系统浏览器实际打开目标仓库 |
| 尺寸、本地化、减少动效与插画 | §8 的几何、文案和 golden 测试，资产落地后运行同步检查 | 各端检查缩放、滚动与系统动效设置 |

### CI 挂载

沿用 `.github/workflows/ci.yml`，`app/**` 改动进入现有 `analyze` 与 `test` job。`analyze` 已执行格式、存储边界、架构守卫和静态分析，`test` 的全量 `flutter test --reporter expanded` 自动纳入新增功能测试。已在 `test` job 增加 `flutter test --dart-define=OASX_STAR_PROMPT=true test/state/community/star_prompt_test.dart test/ui/community/star_prompt_test.dart`，默认关闭配置由原全量测试覆盖。所有检查结果经现有 `ci-ok` 汇总，任一必跑检查失败即阻断。

人工验收按 §8 分平台记录在 `docs/testing/`，注明构建开关、执行场景与结果，缺设备或环境的项目写明「未运行」及原因。发行工作流的开关传参与资产同步检查在实施时一并核对。
