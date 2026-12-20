# 根门（启动后第一个路由）

## Why

「启动后第一个界面」现在没有单一真相，也没有自己的位置：

- [root_gate.dart](../../app/lib/ui/skeleton/root_gate.dart)（12 行）只有 `resolve()`，输入是 `initialScreen` 或编译期 `OASX_LAYOUT_ENTRY`，**不读任何持久状态，也没有路由**；
- [app_router.dart:77](../../app/lib/ui/skeleton/router/app_router.dart) 用 `RedirectRoute(path: '', redirectTo: 'instances/oas1/overview')` 把空路径写死到实例 `oas1`；
- [app.dart:293](../../app/lib/app.dart) 的 `deepLinkBuilder` 里还留着 `switch (RootGate.resolve(...))`，「选哪个入口」这件事散在装配层；
- `StorageGate`、`L10nGate` 包在路由外层，loading 时整屏转圈或空白，启动时先看到的不是品牌画面。

后果：新装用户直接落进不存在的实例；老用户回不到首页；深链、显式入口、持久状态的优先级没人定义；启动的第一眼是转圈。

## What Changes

- 根门有自己的路由和目录：`GatePage`（`/gate`），代码在 `app/lib/ui/skeleton/gate/`。首帧就是它，本轮启动壳使用 `hero-shiranui-chibi.png` 与 OASX 字标，图标按窗口短边比例缩放（只换这一处，启动器 / 托盘 / 标题栏仍用 `Icon-app.png`）；后续接入 `brand-mark`。
- 启动管线收进根门，按顺序走：**存储就绪与两项事实恢复 → 本地文案就绪 → 判定一次 → 最高档位预热 → `replaceAll` 到目标**。
  - 存储打开/迁移失败 → 走 `/storage-error`（重试 / 清理），不落任何业务页；
  - 文案读取失败 → 降级用内置表，不阻塞、不报错。
  - Windows / Linux 的「最高」档位在判定后、导航前用右下角真实 `LiquidSurface` 提示卡触发一次首次光栅化，等编译完成再进目标；90 秒超时后继续。其他档位与平台不等待。
- `StorageGate`、`L10nGate` 从 `app/lib/ui/skeleton/` 搬到 `app/lib/ui/skeleton/gate/`，成为管线的两个阶段，不再包在路由外层；`app.dart` 的 builder 不再挂它们。
- 判定入口唯一：`app.dart` 不再有 `switch (RootGate.resolve(...))`，所有冷启动先到根门，初始化后进入原目标；热启动链接直接导航。
- 判定顺序见 design.md §3。所有冷启动先完成初始化，成功后深链 > 显式入口 > 引导未完成 > 无凭据 > 首页。实例不进判定。
- 引导标记等待异步恢复，读取错误进入恢复页，完成标记持久保留。
- 升级、依赖缺失、离线不参与首屏判定，首帧后由页面表达。
- 移除 `RedirectRoute` 里写死的实例 id。

## Capabilities

### New Capabilities

- `root-gate`：启动壳、启动管线（存储/文案）、判定输入与顺序、落点与兜底。

### Modified Capabilities

- 无。首页归 `home` 域，插画与标志归 `brand-mark` 域。

## Impact

- 新增 `state/onboarding_state.dart`（引导完成标记）。实例缓存由首页与连接域后续接入。
- 新增 `app/lib/ui/skeleton/gate/`：`gate_page.dart`（路由 `/gate`）、`gate.dart`（判定）、`storage_gate.dart`、`l10n_gate.dart`（搬迁）、`storage_error_page.dart`（`/storage-error`）。
- `app/lib/app.dart`：删掉入口 `switch`，builder 不再挂 `StorageGate`/`L10nGate`，`deepLinkBuilder` 只留委托。
- `app/lib/ui/skeleton/router/app_router.dart`：注册 `/gate` 与 `/storage-error`，空路径不再指向实例。
- `app/lib/ui/skeleton/root_gate.dart`：并入 `gate/`，不再单独存在。
- 与 `fix/startup-first-frame` 分支的 `main.dart` 打点会撞，合并时协调。
- 不新增依赖。
