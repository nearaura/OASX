# 启动门：对照 dsh-go 的重新分析

> 2026-12-19。范围：OASX 冷启动时"这次该进哪一屏"的判定，以及它和就绪门闩、首帧、路由的关系。
> 方法：不沿用 `docs/openspec/changes/root-gate/` 的旧结论，按当前代码与相邻域（`app-start`、`skeleton`、`instances-view`）重建。旧文未读，§7 列出需要逐条对账的位置。
> 本文只做分析，不改代码。

## 1. 结论

1. **OASX 现在没有启动门。** `RootGate` 只有 12 行，按编译期 `OASX_LAYOUT_ENTRY` 或构造参数选路由（[root_gate.dart](../../app/lib/ui/skeleton/root_gate.dart)），运行时没有判定，也没有"首启"这个概念。
2. **dsh-go 的门不能直接照搬。** 它在首帧前等 `settings.loaded && runtime.loaded && prefs.loaded`（[root_gate.dart:368](D:/Project/dsh-Go/app/lib/ui/shell/root_gate.dart)）；OASX 的 `app-start` 明确规定首帧 MUST NOT 依赖外观加载、存储迁移、网络（[spec.md:33](../openspec/changes/app-start/specs/app-start/spec.md)）。照搬会把 230 ms 级别的存储/外观等待重新塞回首帧前。
3. **真正缺的是判定输入，不是判定代码。** 没有实例持久化、没有登录态、没有"配置完成"标记，门算不出任何东西。先定判定表（§6），再谈形态（§5）。

## 2. dsh-go 的门做了什么

### 2.1 一个纯函数，算完"进哪屏"

`initialOnboardingStep()`（[root_gate.dart:51](D:/Project/dsh-Go/app/lib/ui/shell/root_gate.dart)）输入三组事实，输出 `OnboardingStep?`（`null` = 首页）：

| 输入 | 事实源 | 用途 |
|---|---|---|
| `phase` / `installedVersion` / `bundledVersion` | 原生 runtime 状态镜像 | 没装 / 装到一半 / 版本旧 / 就绪 |
| `setupStep` / `welcomeSeen` / `keySkipped` / `localDeclined` | 首启偏好 | 续上次那步、跳过欢迎、放弃本机 |
| `hasApiKey` / `customProviderIds` | 设置 | 能跑但没有模型访问 → 填 Key |

优先级写死在 if 链里：首启没结束 → 续步；拒装本机 → 首页；装到一半 → 继续装；版本旧 → 升级；缺 runtime → 先问本机还是远程；能跑但没 Key → 填 Key；否则首页。

### 2.2 组件承担四件事

| 职责 | 位置 | 备注 |
|---|---|---|
| 就绪等待 | :368 | 三个 `loaded` 都真之前只画 `_Splash`，不判不跳 |
| 只判一次 | :372 | `_decided` 之后不重算，避免装到一半被弹回欢迎页 |
| 一次性副作用 | :282 / :274 / :413 | 自动起本机引擎、发布诊断快照、通知启动画面可以收 |
| 中断续跑 | :298 | 首启解压到一半进程被杀，回来接着装 |

### 2.3 值得抄的三条不变量

1. 判定是纯函数，Widget 只负责时机和副作用——所以能单测（`test/launch/launch_root_test.dart`）。
2. 状态变化（如"重置运行环境"把 phase 打回 `notInstalled`）由 `ref.listen` 单向推回引导，不靠页面自己判断（:330）。
3. 失败有恢复路径：解压失败退回连接页并弹状态层，不永久卡在转圈。

## 3. OASX 现状

### 3.1 启动链路

```text
main()  [main.dart:16]
 ├─ configureDesktopWindow()      await（阻塞首帧）
 ├─ initializeLiquidGlass()       await（阻塞首帧）
 └─ runApp(OasxApp)
      MaterialApp.router  [app.dart:257]
       └─ builder → NoticeHost → ThemeRevealHost → ThemeBackground
                        → StorageGate → L10nGate → child（路由页）  [app.dart:281]
       └─ deepLinkBuilder  [app.dart:293]
            '/' → RootGate.resolve(initialScreen) → main / onboarding / login
       └─ 路由表：'' redirect 到 instances/oas1/overview  [app_router.dart:77]
```

### 3.2 三个东西都被叫过"门"，但职责不同

| 名字 | 实际职责 | 判定输入 | 输出 |
|---|---|---|---|
| `RootGate.resolve` | 选初始路由 | 编译期 `OASX_LAYOUT_ENTRY` 或测试注入 | `EntryScreen.main/onboarding/login` |
| `StorageGate` | 等存储打开 + 迁移 + 过期清理 | `storageReadyProvider` | 放行 / 转圈 / 错误重试 |
| `L10nGate` | 等 OTA 文案缓存进内存 | `l10nReadyProvider` | 放行 / `SizedBox.shrink()` |

三者没有共同入口：`RootGate` 管"进哪屏"，另两个管"能不能画内容"，彼此不知道对方。

### 3.3 判定输入对照

| dsh-go 的输入 | OASX 对应物 | 现状 |
|---|---|---|
| runtime 已装 / 版本 | 实例是否已配置 | **不存在**：`instanceTasks` 是常量（[instance_state.dart:3](../../app/lib/state/instance_state.dart)），`InstancesView` 还没落地 |
| 有 API Key / 自定义渠道 | 实例凭据 / 登录态 | **不存在**：`login_page.dart` 提交只弹"尚未接入" |
| `setupStep` 断点 | 首启进行到哪一步 | **不存在** |
| `localDeclined`（放弃本机） | 跳过配置 / 只用远程 | **不存在** |
| 设置已加载 | `settingsProvider.loaded` | 只有 `themeMode` 一项（[settings_state.dart:16](../../app/lib/state/settings_state.dart)），`AppSettings` 没有 `loaded` 标志 |

也就是说：门要判定的每个事实，现在都还只是演示数据。

## 4. 硬约束：首帧不能等

`app-start` 已经把规则写死（[spec.md:33-47](../openspec/changes/app-start/specs/app-start/spec.md)）：

- 首帧 MUST NOT 依赖外观主题加载、存储迁移、非首屏资源、网络请求；
- `main()` 里每个 `await` 必须有"必须在首帧前"的理由，说不出的移到首帧后（:49）；
- 窗口 SHALL 在首帧渲染后显示（:61）。

由此得到两条硬性推论：

1. **门不能是"首帧前阻塞等就绪"的形态。** dsh-go 的门能等，是因为手机原生启动窗已经挡住了屏幕；OASX 桌面端窗口要等首帧光栅化才显示，门里多等 200 ms 就是用户多盯 200 ms 空白窗口。
2. **门的切换必须发生在首帧之后，且不能造成"先 A 屏再跳 B 屏"的可见抖动。** 要么首帧就画对（同步可得的入口快照），要么首帧画一个不会跳的壳（启动壳），再一次性换内容。

顺带一个现有问题（不属于 root-gate，但会被门放大）：`L10nGate` 在 loading 时返回 `SizedBox.shrink()`（[l10n_gate.dart:18](../../app/lib/ui/skeleton/l10n_gate.dart)），首帧可能是**纯背景**，连转圈都没有；`StorageGate` 则是整屏转圈（`app-start` design 4.4 已把它列为待改项）。两者叠加时首帧观感是"空白 → 转圈 → 内容"，三次跳变。

## 5. 门的三种形态

| 形态 | 首帧合规 | 跳屏风险 | 可测性 | 与 deep link 的关系 |
|---|---|---|---|---|
| **A. 路由层同步判定**（扩 `deepLinkBuilder`）：读一份同步可得的入口快照（如平台轻量偏好镜像），首帧直接进目标路由；异步事实后到再纠正 | 合规 | 低（首个画面就是对的） | 判定函数可单测 | 天然在同一层，深链与启动共用判定 |
| **B. 首帧后的 Widget 门**（dsh-go 形）：首帧画启动壳，就绪后一次性决定 | 合规（壳不等） | 中（壳 → 目标屏至少一次切换） | 最好测（Widget 测试直接 pump） | 与 `MaterialApp.router` 的 builder 层叠，深链要先经过路由再生效 |
| **C. AutoRouteGuard** | 取决于等待放哪；放首帧前就违规 | 中高（guard 里异步会让导航悬挂） | 一般 | 最深耦合，`rebuildStackOnDeepLink` 的时序要另验 |

倾向：**A 做判定，B 做兜底**。判定需要的输入（有无实例、上次实例、是否已认证）在首帧前就能从轻量存储同步读到；读不到或第一帧就来深链时，用壳撑住，异步结果到了再一次性替换。这是"首帧只等必要项"和"只判一次"两条规则的交点。

但这条倾向依赖 §6 的 Q1：如果"配置完成"要等一次网络探测，A 就不成立，只能走 B。

### 5.1 壳的现成形态：dsh-go 的两层 logo 屏

dsh-go 把"等待"和"品牌"分成两层，都只盖在整棵树上（`MaterialApp.builder`），不改路由：

| 层 | 文件 | 形态 | 出现时机 |
|---|---|---|---|
| 门的等待态 `_Splash` | [root_gate.dart:438](D:/Project/dsh-Go/app/lib/ui/shell/root_gate.dart) | 整屏背景 + 居中 `BrandMark(size: 64, tile: true)`，**一屏只有一个 logo**；400 ms 后才淡入（快启动不闪）；HarmonyOS 重置时 logo 下多一行小字 | `settings` / `runtime` / `prefs` 任一未 loaded |
| 品牌启动画面 `LaunchOverlay` | [launch_overlay.dart](D:/Project/dsh-Go/app/lib/ui/launch/launch_overlay.dart) | 首帧是原生启动窗的像素级复刻；图标落位、字标浮现、一道光扫过一次；点击可跳过；减少动画时只留首帧 | 冷启动，`LaunchController.active` 非空 |

顺序是：原生启动窗 → `LaunchOverlay`（cover → playing → leaving）→ 还没就绪才轮到 `_Splash` → 首屏。`_Splash` 是纯绘制，不依赖存储/主题/网络，正好符合"首帧只等必要项"；它只在 dsh-go 那种"原生窗已经挡住屏幕"的前提下成立。

对 OASX 的用法：`_Splash` 是"壳"的现成形态，但离开条件要改——dsh-go 等的是 `loaded`，OASX 应当由判定结果决定（壳不能和某个 provider 的加载状态绑死）。OASX 已有 `app/assets/images/Icon-app.png` 与各平台图标，但没有对应的 Dart 品牌组件；`ui/themes/oasx_glyphs.dart` 是功能图标字体，不是品牌 mark。标志组件本身另起 `brand-mark` 变更（[proposal](../openspec/changes/brand-mark/proposal.md)），本域只决定启动门怎么用它。

## 6. 需要一起拍板的判定空间

按对形态的影响排序，前三个决定 §5 的选择：

**Q1 「配置完成」以什么为准？**
- 有实例记录（不等网络）→ A 可行，首帧就能判。
- 连接成功（要探测）→ 只能 B，首帧是壳。
- 登录成功（要凭据）→ 介于两者之间，凭据可同步读、有效性要验证。

**Q2 多实例时进哪个？**
上次打开的实例（要记 `lastInstanceId`）／实例列表 `/instancesview`／最近使用的实例。选"上次的"就要新增一条持久记录，且这条记录本身也是门的输入。

**Q3 连不上 / 认证失败时进哪？**
登录页、主界面只读并标离线、还是停在 onboarding？`skeleton` 域的约定是 `/login` 取代旧的"断开页"（[skeleton spec:34](../openspec/changes/skeleton/specs/app-skeleton/spec.md)），倾向：有实例但连不上 → `/login`；完全没实例 → `/onboarding`；能连上但运行状态未知 → 主界面，状态显示"未知"而不是"已停止"（instances-view spec 的约定）。

**Q4 onboarding 与 login 的边界。** onboarding = 加实例（地址/端口/托管方式）；login = 对该实例认证。现在两个页面都只有假表单，边界还没落到代码。

**Q5 要不要"跳过/稍后"。** dsh-go 有 `keySkipped` 和 `localDeclined`，分别对应"先不填 Key"和"不用本机"。OASX 是否需要"先不连，进去看看"决定门会不会有第三个出口。

**Q6 半配置怎么续。** onboarding 填到一半退出，下次进 onboarding 还是空表？dsh-go 用 `setupStep` 记录断点。OASX 若 onboarding 是纯表单，可以只记"是否提过"，不必做步骤机。

**Q7 门要不要管副作用。** 自动连接上次实例、桌面托盘初始化、通知订阅——这些现在散在 `OasxApp.initState` 和 `_initializeDesktop()`（[app.dart:46-65](../../app/lib/app.dart)）。收不收进门，决定它是"判定函数"还是"生命周期组件"。

**Q8 平台差异。** 桌面窗口在首帧后才显示，移动端有原生启动窗；"门等多久"在两端感知不同。Web 首帧是 canvas，另算。

**Q9 要不要做 dsh-go 式的启动 logo 屏。** 只有"一屏一个 logo"的静态等待态，还是连品牌动画（图标落位 + 字标浮现 + 光扫）一起做？前者几乎零成本、天然合规；后者要原生启动窗配合才能不闪。


## 7. 与旧 `root-gate` 文档的对账清单

旧文未读。重建过程中发现下列位置必然与旧文重叠，建议逐条比对而不是整体沿用：

1. 判定表：旧文若按"首启/登录/主界面"三出口写，§6 的 Q2、Q5 可能改变出口数量。
2. 首帧约束：旧文若把门写成首帧前等待，需要按 §4 改。
3. 失败路径：旧文若没写"存储打不开""连不上""半配置"三种失败，§6 Q3/Q6 补齐。
4. 验证矩阵：`app-start` 已有启动预算守卫（`docs/assets/performance/startup-latest.json` ≤ 700 ms）与首帧依赖清单测试建议（design §7），门的改动必须落进同一套验收，不另立一套。

## 8. 建议的下一步

1. 先答 §6 的 Q1–Q3，确定门的输入与出口数量。
2. 按答案选 §5 的形态；若 Q1 选"不等网络"，A 与 B 的组合可以直接写进 proposal。
3. 再补旧文对账，决定是改旧 `docs/openspec/changes/root-gate/` 还是新起一个变更。
4. 实现阶段的验收边界：`app-start` 的 11 节点与 700 ms 预算、`StorageGate` 现有三个测试（loading/error/retry）、以及门的判定函数单测。

## 证据

| 事实 | 来源 |
|---|---|
| dsh-go 的判定函数与组件职责 | `D:\Project\dsh-Go\app\lib\ui\shell\root_gate.dart`（2026-12-19 实读，HEAD `3b9fbbbb5` 同源副本） |
| dsh-go 的启动外壳与门的位置 | `D:\Project\dsh-Go\docs\architecture.md` §2.1 |
| OASX 首帧约束 | [app-start spec](../openspec/changes/app-start/specs/app-start/spec.md) |
| OASX 启动基线（5 样本中位 626.1 ms） | [app-start design](../openspec/changes/app-start/design.md) §1.2 |
| OASX 路由与门闩 | `app/lib/main.dart`、`app/lib/app.dart`、`app/lib/ui/skeleton/` |
| 独立页与登录页约定 | [skeleton spec](../openspec/changes/skeleton/specs/app-skeleton/spec.md) |
| 实例管理约定 | [instance-management spec](../openspec/changes/instances-view/specs/instance-management/spec.md) |

本文没有运行任何测试或构建，结论来自源码与文档实读。
