# 设计：根门

## 1. 实施前现状

| 位置 | 现在做什么 | 问题 |
|---|---|---|
| `app/lib/ui/skeleton/root_gate.dart` | `resolve(initialScreen)`：参数优先，否则读编译期 `OASX_LAYOUT_ENTRY`，默认 `main` | 没有路由、不读持久状态 |
| `app/lib/app.dart:293` | `deepLinkBuilder` 里 `switch (RootGate.resolve(...))` 选入口 | 入口选择寄居在装配层 |
| `app/lib/ui/skeleton/router/app_router.dart:77` | `RedirectRoute(path: '', redirectTo: 'instances/oas1/overview')` | 空路径写死实例 |
| `app/lib/ui/skeleton/storage_gate.dart` | 整屏转圈等存储，失败显示错误 | 包在路由外层，挡住启动壳 |
| `app/lib/ui/skeleton/l10n_gate.dart` | loading 时 `SizedBox.shrink()` | 同上，首帧可能是纯背景 |

| 场景 | 现在的实际行为 | 期望 |
|---|---|---|
| 全新安装、无实例 | 落到 `instances/oas1/overview`，实例不存在 | `/onboarding` |
| 老用户 | 落到 `oas1` | `/homeview` |
| 存储打不开 | 路由外层的整屏错误 | `/storage-error` |
| 深链 `/instances/X/...` | 正常进入 X | 同 |
| 显式 `initialScreen`（测试） | 生效 | 同 |

## 2. 根门的位置

```text
app/lib/ui/skeleton/gate/
├── gate_page.dart          @RoutePage，路径 /gate，启动壳（现有图标 + 字标）
├── gate.dart               判定纯函数与输入、结果类型
├── gate_facts.dart         本地事实恢复与读取
├── storage_gate.dart       从 ui/skeleton/ 搬入
├── l10n_gate.dart          从 ui/skeleton/ 搬入
└── storage_error_page.dart @RoutePage，路径 /storage-error（重试 / 清理）
```

- `ui/skeleton/root_gate.dart` 并入 `gate/`，不再单独存在。
- `app.dart` 的 builder 不再挂 `StorageGate` / `L10nGate`；它们由根门驱动。
- `deepLinkBuilder` 委托根门处理冷启动链接。所有冷启动先到 `/gate`，携带原始 URI 与显式入口；初始化成功后才进入目标。应用已启动后收到链接直接导航。

## 3. 启动顺序

当前实施顺序定于 2026-12-19。所有冷启动共用以下管线。

| 顺序 | 阶段 | 条件 | 结果 | reason |
|---|---|---|---|---|
| 0 | 壳 | 任意冷启动入口 | `/gate` 显示 `hero-shiranui-chibi.png` 与 OASX 字标，保存完整目标 URI | — |
| 1 | 存储 | 打开、迁移、过期清理、恢复引导标记与读取凭据，任一步失败 | `/storage-error`，保留目标与显式入口 | `storage:failed` |
| 2 | 文案 | 恢复语言偏好并读取本地缓存 | 缺失或读取失败用内置表继续；网络同步在后台执行 | — |
| 3 | 深链 | 有可解析的业务目标 URI | 进入原目标，保留查询参数和 fragment | `link:<path>` |
| 4 | 显式入口 | `initialScreen` 或编译期 `OASX_LAYOUT_ENTRY` 指定入口 | 进入指定页；`main` 为 `/homeview` | `explicit:main/onboarding/login` |
| 5 | 判定 | 引导未完成 | `/onboarding` | `onboarding:first-run` |
| 6 | 判定 | 没有本地凭据 | `/login` | `login:no-credentials` |
| 7 | 判定 | 其余 | `/homeview` | `home:ready` |
| 8 | 预热 | 持久化档位为「最高」且 Windows / Linux、shader filter 可用 | 右下角提示卡上屏后等首帧光栅化，再进入目标；超时/失败记录后继续 | `glassWarmUpStarted` / `glassWarmUpFinished` |

- 深链优先决定最终落点，存储与文案初始化在进入目标前完成。
- 冷启动期间收到新链接时使用最新目标，旧管线结束时不得覆盖新导航。
- `AppRouter.startupComplete` 由根门在初始化成功并导航前置为 true，初值为 false，随 router 销毁清除。失败保持 false，用户可重试。应用已就绪后收到的链接直接放行。
- `/storage-error` 保留完整 URI 与显式入口，重试使失败的存储和事实 provider 失效，再回 `/gate`。清理操作只删除过期 KV，按钮明确写「清理过期数据并重试」，不会暗示修复损坏数据库。
- 实例由首页读取缓存并向 OAS 同步，不参与启动判定。升级、依赖缺失、连接失败在首屏之后表达。
- 启动壳只把 `/gate` 图标换成 `hero-shiranui-chibi.png`；图标按窗口短边的 30% 缩放并夹在 120–360 逻辑像素之间，字标与间距跟着比例走；启动器、托盘、标题栏和 MSIX 继续用 `Icon-app.png`。PNG 解码前先显示字标；后续 `brand-mark` 变更接入矢量组件。

### 3.1 最高档位预热

Windows 上 premium 多通道 shader 的首次光栅化会占住 raster 线程数秒到数十秒（`flutter/flutter#193048`，见 [windows-startup.md](../../../testing/windows-startup.md)）。这段耗时无法用 `initializeLiquidGlass()` 消除：它只解析资源，不触发编译。根门因此把「第一次真实绘制」提前到自己身上，用一个右下角提示卡作为触发面。

1. 判定完成后，从 `kv` 直接读 `ui.theme_mode` 的持久化记录（`readPersistedGlassRenderMode`）；`destroyKey` 不匹配或已过期的记录按缺失处理，避免把默认 `auto` 当成用户选择。
2. 仅当平台是 Windows / Linux、`glassShaderFilterSupportedProvider` 为 true、档位为 `premium` 时进入预热；Web 与移动端不等待。
3. `setState` 挂载右下角提示卡，先等 `endOfFrame`，让卡片以 fallback 形态上屏；首帧不包含玻璃，窗口不会被预热挡住。卡片用 `LiquidSurface.overlay(quality: GlassQuality.premium)` 强制 premium，不依赖 `settingsProvider` 的恢复时序（否则 Windows 上默认 `auto` 会映射到 standard，预热空转）。
4. 调用 `warmUpPremiumLiquidGlass()` 加载 shader 资源，等一帧、再等 200 ms，然后对卡片的 `RepaintBoundary` 调 `toImage()`。`toImage` 是唯一可靠的光栅化栅栏；编译发生的帧会被冻住，但上一帧（提示卡）仍在屏幕上。
5. 成功、超时或异常都记录 `glassWarmUpFinished` 后继续导航；超时上限 90 秒。任何情况下都不把用户永久留在 `/gate`。

限制与取舍：

- **只能静态提示**：raster 线程被编译占住时所有帧都停，百分比、spinner、进度条不会动。卡片文字固定为「正在编译液态玻璃…」，不做假进度。
- **卡片本身是 fallback 上屏**：真实玻璃的那一帧就是编译帧，无法在编译前展示；用户看到的是 `LiquidSurface` 的加载态。编译完成后马上导航，因此不做「编译完成」动画。
- **覆盖范围有限**：这张卡只触发 geometry + render 两个 shader。首页展示页的 tab bar / segmented control（premium 下走 `LensContentWarp`）与 slider / switch 仍可能有首次小卡；需要时再扩大预热集，或由展示页自己承担。
- **超时是恢复路径**：超时后导航可能把剩余编译带到目标页，但至少不会锁死启动壳；日志里的 `glassWarmUpFinished | reason=timeout` 用于判断是否需要调大上限。

## 4. 判定输入的定义与来源

**实例**：一套已配置的 OAS 后端——主机地址、凭据，以及这个实例能跑的任务表，用 id 区分（`oas1`、`oas2`）。它不是游戏账号，也不是窗口。

| 事实 | 归属 | 现在有没有真源 |
|---|---|---|
| 引导是否完成 | `onboardingDoneProvider`（`state/onboarding_state.dart`） | 本轮已接 `OnboardingPage`，写入成功后导航 |
| 有没有本地凭据 | `CredentialStore`（`storage-architecture`） | 没有：键与写入点都归登录域，登录还是占位 |
| 有没有实例 | 首页与连接域的 OAS 本地缓存 | 缓存与同步由对应域后续接入，仅供首页读取 |

三条约束：

- 判定只读前两项；实例缓存归首页，门不看。
- 只读本地，不发起网络；
- 凭据只判“存在”，不判“有效”——失效由后续 401 处理；两项都不另存第二份镜像。

> 现状：引导标记已接通读写；登录域凭据键与写入点尚未实现。完成引导当次进入 `/homeview`，下次普通启动落 `/login`。实例缓存及 OAS 同步由首页与连接域后续接入。

## 5. 文件依赖与主要接口

### 5.1 文件

| 文件 | 主要类型 / 顶层符号 | 依赖 |
|---|---|---|
| `gate/gate_page.dart` | `GatePage`（`@RoutePage`，`/gate`）、`_GatePageState`、`gateGlassWarmUpProvider` | flutter、flutter_riverpod、auto_route、`hero-shiranui-chibi.png`、`gate.dart`、`gate_facts.dart`、`storage_gate.dart`、`l10n_gate.dart`、`liquid_surface.dart`、`settings_state.dart`、`app_log.dart` |
| `gate/gate.dart` | `EntryScreen`、`GateFacts`、`GateDecision`、`decideAfterStorage()` | 无（纯 Dart） |
| `gate/gate_facts.dart` | `gateFactsProvider`、`hasCredentialsProvider` | `store/store.dart`、`onboardingDoneProvider` |
| `gate/storage_gate.dart` | `runStorageStage()` | `store/store.dart`（`storageReadyProvider` 与显式重试） |
| `gate/l10n_gate.dart` | `runL10nStage()` | `l10n/locale_provider.dart`（`l10nReadyProvider`） |
| `gate/storage_error_page.dart` | `StorageErrorPage`（`@RoutePage`，`/storage-error`） | flutter、auto_route、`store/store.dart` |
| `state/onboarding_state.dart` | `onboardingDoneProvider`、`OnboardingKeys` | `store/store.dart` |
| `app.dart` | `OasxApp` | 委托 `buildGateDeepLink`，不挂存储或文案门闩 |
| `router/app_router.dart` | `AppRouter.routes` | 增 `GatePage`、`StorageErrorPage` |

`storage_gate.dart`、`l10n_gate.dart` 搬入后不再包路由：原来的整屏转圈（`_Booting`、`_StorageFailed`）和空白（`SizedBox.shrink()`）删除，由启动壳与 `/storage-error` 取代；文件里只留下管线用的两个阶段函数。

### 5.2 类型与函数

`gate.dart` 是纯 Dart，定义 `EntryScreen`、两项布尔值构成的 `GateFacts`、`GateDecision(path, reason)`。

```dart
GateDecision decideAfterStorage(
  GateFacts? facts, {
  Uri? target,
  EntryScreen? initialScreen,
});
```

`facts == null` 表示存储阶段失败，优先返回 `/storage-error`。成功时按 §3 的深链、显式入口、引导、凭据顺序判定。显式参数优先于编译期入口，编译期未设置时走本地事实。

预热接口：

```dart
typedef GlassWarmUp = Future<void> Function(GlobalKey boundaryKey);

final gateGlassWarmUpProvider = Provider<GlassWarmUp>(...);
```

默认实现调用 `warmUpPremiumLiquidGlass()` 并对 `boundaryKey` 对应的 `RenderRepaintBoundary` 调 `toImage()`。测试覆盖 provider 以断言「等待」与「跳过」两条路径。

### 5.3 事实来源与恢复

`gateFactsProvider` 先等待 `storageReadyProvider.future`，再等待 `onboardingDoneProvider.notifier.restored`，最后读取恢复后的引导状态和本地凭据。读取失败向上抛，由管线进入错误页。

- 引导控制器提供可等待的 `restored`，每次创建绑定当次恢复。根门不把初始 `false` 当作磁盘结果。
- 引导标记通过 store 门面显式异步读写，保留现有 `onboarding.done` 键和 `1/0` 编码。Riverpod `persist` 会向全局报告并吸收读取错误，因此本域显式等待存储结果，让失败可进入错误页。
- 引导完成标记不设过期时间，`complete()` / `reset()` 等待落盘后更新状态。已有带过期时间的记录恢复后去掉过期时间，版本不匹配或已过期记录按缺失处理。
- 登录域尚未定义凭据键与写入方。本轮 `hasCredentialsProvider` 默认 false，作为登录域未来接线与测试注入点，不另造凭据键。
- 实例缓存归首页。本轮不实现 OAS 同步。

### 5.4 调用顺序

`GatePage` 首帧显示壳，在首帧后启动一次异步管线。依次读取事实（成功时顺带读取持久化玻璃档位）、恢复本地文案，检查页面仍 mounted 后判定。深链与显式入口也执行这条管线。文案失败由文案阶段降级，存储或事实失败记录后导航错误页。两个启动 provider 禁用 Riverpod 自动重试，存储失败由用户显式重试，文案失败立即降级。

判定后、`replaceAll` 前，Windows / Linux 的「最高」档位执行预热（§3.1）；标准档与其他平台直接导航。预热超时 90 秒，日志事件为 `glassWarmUpStarted` / `glassWarmUpFinished`，后者 reason 为耗时毫秒或 `timeout`。

成功后记录落点与 reason，根路由 `replaceAll` 到匹配的目标路由，避免保留 `/gate` 返回栈。reason 只含 URI 的 path，日志不写 query、fragment 或凭据。

### 5.5 依赖方向

- `gate.dart` 只依赖 Dart SDK。
- `gate_page.dart` 编排阶段、预热与导航；`gate_facts.dart` 从 store 门面和引导状态读取事实。
- `storage_gate.dart` 提供初始化与显式重试；`l10n_gate.dart` 读取 `l10nReadyProvider`。
- `liquid_surface.dart` 提供 `LiquidSurface`、`warmUpPremiumLiquidGlass()` 与 shader 能力 provider；`settings_state.dart` 提供持久化档位读取，不让根门依赖未完成的 `settingsProvider` 恢复。
- `storage_error_page.dart` 保存目标参数，提供重试和清理过期数据并重试。
- 测试替换事实、存储与文案 provider。恢复回归测试使用延迟的存储读取，独立断言已完成引导的用户不会进入 `/onboarding`。

## 6. 首页与实例总览

- 首页 `/homeview` 是显式 main 或第 7 步的落点，见 `home` 域。
- 实例总览 `/instances/:instanceId/overview` 是二级页面，从首页或实例列表进入。
- 上次实例不进判定：它不是启动落点，首页需要时自己读。

## 7. 路由接线

- `deepLinkBuilder` 委托根门，冷启动传入完整 URI，已完成启动后原样放行。`/gate` 与 `/storage-error` 自身不作为业务目标。
- 删除 `Skeleton` 下的 `RedirectRoute(path: '', redirectTo: 'instances/oas1/overview')`，不保留任何业务默认子路由。
- `/onboarding` 完成后跳 `/homeview`（`OnboardingPage._complete` 的 `replacePath('/')` 一并改掉）。
- `/storage-error` 是顶层路由，重试回 `/gate`，保留原始目标与显式入口。
- `app.dart` 不保留入口 `switch`。

## 8. 代码质量管理体系

- **格式与静态检查**：`cd app && dart format --output=none --set-exit-if-changed lib/ui/skeleton/gate`；`flutter analyze`。
- **表驱动单测**：§3 每条判定分支各一条，输入是字面量，断言 `(落点, reason)`。
- **管线测试**：存储失败 → `/storage-error`；重试成功 → 回 `/gate` 重判；文案缺失 → 内置表，不停留。
- **预热测试**：Windows + premium → 壳保留、提示卡出现、导航等待预热完成；standard / 非桌面 → 不调用预热；预热抛错 → 仍导航。
- **行为测试**：`testWidgets` 四条——壳先出现；引导未完成 → `/onboarding`；无凭据 → `/login`；有凭据 → `/homeview`。
- **架构守卫**（`app/test/arch`）：
  - `app_router.dart` 不得出现 `redirectTo: 'instances/`；
  - `app.dart` 不得出现 `RootGate.resolve` 或入口 `switch`；
  - `gate/` 之外引用 `StorageGate` / `L10nGate` 为 0（搬迁完成）；
  - `gate.dart` 不得 import `store/`（只接收两项值）。
- **CI 挂载**：现有 `flutter analyze` + `flutter test`，不新增 job。
- **验证矩阵**：桌面 / 移动端 / Web 各走一次：全新安装、老用户、深链、存储失败重试；Web 另看 `#/`。

## 9. 和上一版（v1）的区别

两版都是「先出壳、后跳转」。区别在壳是什么、门在哪、谁在指挥：

| | 上一版（v1） | 这一版 |
|---|---|---|
| 壳 | `StorageGate` 整屏转圈 / `L10nGate` 空白 | `/gate` 的现有图标与字标 |
| 门的位置 | 没有路由，逻辑寄居在 `app.dart` | 自己的路由 `/gate` 与目录 `skeleton/gate/` |
| 存储 / 文案 | 包在路由外层的两堵墙 | 门内按顺序走的两个阶段 |
| 存储失败 | 门内错误重试 | `/storage-error` 路由，可重试 / 清理后回门 |
| 落点 | main 落实例总览 | 首页 `/homeview` |

一句话：v1 的“门”是一个藏在装配层里的 `switch`；这一版它有门牌（`/gate`）、有客厅（插画壳）、有门厅（存储 / 文案）。

## 10. 风险

| 风险 | 处理 |
|---|---|
| 凭据还没有真源 | 写死 `hasCredentials = false`，完成引导后落 `/login`；键随登录域接入 |
| 实例缓存没有写入方 | 门不读它；首页接入 OAS 同步后再用 |
| 壳停留过久 | 插画壳本身就是等待画面；用启动打点确认最慢项 |
| 最高档位把启动拉长到数十秒 | 只在用户显式选「最高」的 Windows / Linux 生效；90 秒超时后继续导航；`glassWarmUpFinished` 记录实际耗时 |
| 预热提示卡被编译冻住 | 卡片文字固定，不做百分比、spinner 或假进度；预热帧之前先让 fallback 上屏 |
| 预热覆盖不全 | 当前只触发 geometry + render；首页 tab bar / segmented control / slider 的 shader 可能残留首次卡顿，需要时扩大预热集 |
| `/gate` 图标与启动器图标分叉 | 只改启动壳；启动器 / 托盘 / 标题栏保持 `Icon-app.png`，等 `brand-mark` 统一 |
| 存储错误路由与 `/onboarding` 职责混淆 | `/storage-error` 只做重试 / 清理，完成后回 `/gate`，不承载引导 |
| `app.dart` 又长出路由逻辑 | 架构守卫禁止入口 `switch`，只许委托 |
| `main.dart` 与 `fix/startup-first-frame` 冲突 | 合并时以「并行发起 + 先出壳」为准，保留对方打点 |
| 判定顺序调整 | 先同步 §3、规范与测试 |
