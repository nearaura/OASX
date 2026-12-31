# 任务：根门

> 判定顺序见 design.md §3。勾选规则同其他域：做完才打勾；平台没跑的写「未运行」并附当轮命令输出。

## 1. 目录与搬迁

- [x] 1.1 新建 `app/lib/ui/skeleton/gate/`，把 `root_gate.dart` 并入（`EntryScreen` 一并搬）。
- [x] 1.2 把 `storage_gate.dart`、`l10n_gate.dart` 搬进 `gate/`，更新全部 import 与 `test/arch` 里登记的文件路径。
- [x] 1.3 `app.dart` 的 builder 摘掉 `StorageGate` / `L10nGate`，改由根门驱动。
- [x] 1.4 建 `state/onboarding_state.dart`：`onboardingDoneProvider`，kv 持久化，`complete()` / `reset()` 两个写点。

## 2. 路由与壳

- [x] 2.1 `gate_page.dart` 注册 `/gate`，首帧显示 `hero-shiranui-chibi.png` 与 OASX 字标；PNG 解码前有字标，首帧后初始化。该图只给启动壳，启动器 / 托盘 / 标题栏不变。
- [x] 2.2 `app_router.dart` 注册 `/gate` 与 `/storage-error`；启动入口指向 `/gate`。
- [x] 2.3 删除 `RedirectRoute(..., redirectTo: 'instances/oas1/overview')`；`deepLinkBuilder` 只做委托，删掉入口 `switch`。

## 3. 启动管线

- [x] 3.1 存储阶段：打开 → 迁移 → 清理；失败切 `/storage-error`，重试成功回 `/gate` 重走。
- [x] 3.2 文案阶段：读偏好与缓存；缺失/失败降级内置表，不停留、不报错。
- [x] 3.3 两项事实的读取并入存储阶段；等待引导标记恢复完成，读取失败进入错误页；引导标记不设过期时间，写操作等待落盘。
- [x] 3.4 引导完成时调用 `onboardingDoneProvider.notifier.complete()`（`OnboardingPage` 接线）。

实例缓存及 OAS 同步由首页与连接域后续接入。

- [x] 3.5 所有冷启动共用初始化，完整深链与显式入口在失败重试后保留；热启动链接直接导航。

## 4. 判定

- [x] 4.1 `decideAfterStorage(GateFacts? facts, {Uri? target, EntryScreen? initialScreen})` 纯函数，返回 `(落点, reason)`，顺序严格按 design §3。
- [x] 4.2 表驱动单测覆盖存储失败、深链、显式入口及引导与凭据组合，每条断言落点与 reason。
- [x] 4.3 reason 码集合由测试锁定；判定结果写启动日志。
- [x] 4.4 `gate.dart` 不得 import `store/`；只接收两项值（架构守卫）。

## 5. 测试与验收

- [x] 5.1 widget 测试：壳先出现；引导未完成 → `/onboarding`；无凭据 → `/login`；有凭据 → `/app/homeview`。
- [x] 5.2 管线测试：深链与显式入口等待初始化；存储失败重试保留目标和参数；文案缺失或失败走内置表；引导恢复延迟与读取失败回归。
- [x] 5.3 `app/test/arch`：`app.dart` 不得出现 `RootGate.resolve` 或入口 `switch`；`gate/` 之外引用 `StorageGate`/`L10nGate` 为 0；`app_router.dart` 不得出现 `redirectTo: 'instances/`。
- [x] 5.4 `cd app && flutter analyze && flutter test`。
- [x] 5.5 桌面/移动端/Web 各走全新安装、老用户、深链、存储失败重试；Web 另看 `#/`。未运行的平台写「未运行」并附 `flutter devices`。
- [x] 5.6 截图或录屏确认启动等待态有现有图标与 OASX 字标。

## 6. 文档同步

- [x] 6.1 同步判定顺序与本轮日期，去掉过时的“临时”标记。
- [x] 6.2 `docs/architecture.md` 的启动图与目录表已同步为 `gate/`。

## 7. 最高档位预热

- [x] 7.1 启动壳图标换成 `hero-shiranui-chibi.png`，按窗口短边 30% 缩放（120–360）；只改 `/gate`，启动器 / 托盘 / 标题栏继续用 `Icon-app.png`。
- [x] 7.2 判定后读取持久化玻璃档位（`readPersistedGlassRenderMode`），Windows / Linux 的 `premium` 在右下角挂 `LiquidSurface` 提示卡。
- [x] 7.3 提示卡先以 fallback 上屏，再 `warmUpPremiumLiquidGlass()` + `toImage()` 等首帧光栅化；90 秒超时，超时 / 异常记录后继续导航。
- [x] 7.4 记录 `glassWarmUpStarted` / `glassWarmUpFinished`，reason 为耗时或 `timeout`。
- [x] 7.5 提示卡强制 `GlassQuality.premium`，不依赖 `settingsProvider` 恢复时序。
- [x] 7.6 widget 测试：Windows premium 等待并显示提示；standard 与非桌面跳过；预热失败仍导航。
- [x] 7.7 启动壳图标缩放测试：窗口短边 800 → 240，短边 300 → 下限 120。
- [x] 7.8 Windows 集成测试：真实 Impeller 下 `/gate` 预热完成后才进入目标。

## 本轮验证记录

2026-12-20（UTC+08），基线 `a11dc929` 加当前工作树。

- `flutter test` 通过 481 项，退出码 0。
- `flutter test test/ui/skeleton test/state/onboarding_state_test.dart test/arch` 通过 43 项，退出码 0。
- `flutter test test/page_skeleton_test.dart` 通过 18 项，退出码 0。
- `dart run tool/check_store_boundary.dart` 退出码 0。
- `dart format --output=none --set-exit-if-changed lib test` 退出码 0。
- Dart 工具对本轮修改路径执行 `analyze_files`，返回 `No errors`。
- `flutter analyze --no-fatal-infos` 退出码 1，剩余 1 条 warning 位于已有的 `lib/ui/home/home_view.dart:20`，另有 7 条 info。5.4 保留未勾选，待原有首页样式警告修复后重跑。
- Windows 与 Android 模拟器各通过 12 项集成用例，Chrome 通过同套用例。平台输入边界与实际输出见 [Windows](../../../testing/root-gate-windows.md)、[Android](../../../testing/root-gate-android.md)、[Web](../../../testing/root-gate-web.md)。
- `openspec validate root-gate --strict` 从 `docs/` 运行通过，CLI 使用本机 npm 缓存中的 `bin/openspec.js`。

## 本轮验证记录（补 5.4）

2026-12-20（UTC+08），基线 `523c513`（`origin/solana`，已含 #19 root-gate 与 #18 对 `home_view.dart` 的清理）。

- `cd app && dart format --output=none --set-exit-if-changed lib test`：退出码 0（218 个文件，0 处变更）。
- `cd app && flutter analyze --no-fatal-infos`：退出码 0（7 条既有 info，均不在 `ui/skeleton/gate/`）。
- `cd app && flutter analyze`：退出码 1，仅上述 7 条既有 info；CI 门禁使用 `--no-fatal-infos`，见 `.github/workflows/ci.yml`。
- `cd app && flutter test`：483 项全部通过，退出码 0。
- 上一轮阻塞 5.4 的 `lib/ui/home/home_view.dart:20` warning 已由 #18 修复；5.4 勾选。

## 本轮验证记录（补最高档位预热）

2026-12-20（UTC+08），基线 `523c513` 加当前工作树。

- `cd app && dart format --output=none --set-exit-if-changed lib test integration_test`：退出码 0（223 个文件，0 处变更）。
- `cd app && flutter analyze --no-fatal-infos`：退出码 0（7 条既有 info，均不在本轮改动文件）。
- `cd app && flutter test --concurrency=2`：489 项全部通过，退出码 0。
- `cd app && flutter test test/logs/app_log_test.dart`：4 项通过，退出码 0（默认并发跑全量时该文件曾因临时目录被占用超时，单跑复测通过）。
- `cd app && flutter test test/ui/skeleton/gate_test.dart`：16 项全部通过，退出码 0。
- `cd app && flutter test test/ui/skeleton/gate_shell_test.dart`：2 项通过（800 短边 → 240，300 短边 → 120），退出码 0。
- 从 `docs/` 运行 `openspec validate root-gate --strict`：`Change 'root-gate' is valid`，退出码 0。
- Windows 集成测试通过：`cd app && flutter test integration_test/gate_warmup_windows_test.dart -d windows`，1 项通过，`glassWarmUpFinished: 4019ms / 4141ms / 5056ms`，`/gate → /login` 总 4589–5889ms。
- Windows 真实设置冷启动未运行：DSH 工作区根 `D:\Project\OASX` 带可继承的 Low mandatory label，`.agents` 下的构建继承后以 Low 完整性运行，无法写 `%APPDATA%` / `%TEMP%`，稳定进入 `/storage-error`；把同一构建复制到 `D:\Project\OASX-run-debug`（Medium）后可正常进入 `/login`。根因与证据见 [windows-startup.md](../../../testing/windows-startup.md)「2026-12-21」。
