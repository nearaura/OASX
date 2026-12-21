# 设计：应用关闭

## 1. 现状时序

```
窗口 X ──> WindowListener.onWindowClose (desktop_host.dart:113)
              └─> app._onWindowClose (app.dart:164)
                    ├─ closeToTray && 托盘可用 ──> hide()            （进程存活）
                    └─ 否则 ──> _exitApp() (app.dart:201)
                                  └─ DesktopShell.exit() (desktop_shell.dart:84)
                                        └─ ExitSequence.run() (exit_sequence.dart:14)
                                              ├─ releaseTray()       取消订阅 + dispose 托盘
                                              ├─ setPreventClose(false)
                                              └─ close()
退出失败 ──> setPreventClose(true) + show()（窗口恢复可用）
```

托盘菜单 `exit_app` 走同一条 `_exitApp()`；`dispose()` 只做 widget 层回收，不是进程退出。

## 2. 四种关闭语义

| 语义 | 触发 | 落盘 | 托盘 | 进程 | 现状 |
|---|---|---|---|---|---|
| 关闭到托盘 | 窗口 X（`closeToTray` 开） | 否 | 保留 | 存活 | 已实现 |
| 退出应用 | 窗口 X（未开托盘）/ 托盘「退出」 | **未实现** | 摘除 | 结束 | 缺落盘 |
| 系统结束 | 注销/关机 | 未处理 | — | 结束 | 缺 |
| 强制终止 | 任务管理器/崩溃 | 不承诺 | — | 立即 | 无「上次未正常退出」标记 |

## 3. 退出前落盘

需要 flush 的是 KV 持久化队列（`persist` 的异步写）。设计要点：

1. 退出阶段内互不依赖的步骤并行：`flush(含窗口记录保存，timeout: 400ms)`、`releaseTray()`、`setPreventClose(false)` 一起发起，全部结束后再 `close()`；不退回逐段 `await`；
2. 超时不是错误：记录未完成键，继续退出；
3. 落盘期间窗口保持显示，不提前隐藏，避免用户以为已经关了；
4. 保存失败不阻断退出；`releaseTray`/`setPreventClose` 失败则异常上抛、不调用 `close()`，由装配层恢复窗口可用。

端到端「点击关闭到窗口消失」的 1000 ms 预算由 `app/tool/close_latency.py` 守住（见 `docs/testing/notifications-windows.md`「关闭耗时预算检查」）：保存超时 400 ms 加实测 `close()` 200–300 ms 仍在该预算内。

不建议在退出时做「询问用户是否保存」——当前应用没有这种交互，新增会改变产品行为。

## 4. 平台差异

| 平台 | 现状 | 需要确认 |
|---|---|---|
| Windows | 走 `window_manager`，X 被拦截 | 系统注销/关机是否触发 `onWindowClose`（需实测 `WM_QUERYENDSESSION`） |
| macOS | 同一套 shell | Cmd+Q 是否走同一条路径 |
| Linux | 同一套 shell | 窗口管理器直接杀进程的行为 |
| Android | 无 `DesktopShell` | 返回键语义：退出还是退到后台 |
| iOS | 无 `DesktopShell` | 上滑关闭、进入后台的处理 |
| Web | 无 | 关闭标签页不可拦截，是否需要 `beforeunload` 提示 |
| 鸿蒙 | 未接入 | 窗口与返回语义待评估 |

## 5. 开放问题（需维护者说明）

1. 关闭到托盘时要不要落盘？（隐藏不是退出，但可能长时间不再保存）
2. 退出时正在跑任务或连接着远端，静默中断还是先提示？
3. 托盘「退出」与窗口 X 的文案是否要区分？
4. 系统关机是否允许延迟（各平台能力不同，Windows 可短暂阻止）？
5. 是否要单实例？第二次启动是聚焦已有窗口，还是把参数转交过去？
6. 强制终止后，下次启动是否提示「上次未正常退出」？
7. Android 返回键：退出应用还是退到后台？

## 6. 代码质量管理体系

- **格式与静态检查**：`cd app && dart format --output=none --set-exit-if-changed lib/platform/desktop/exit_sequence.dart`；`cd app && flutter analyze`。
- **单测守卫**：`ExitSequence` 用假的 `DesktopHost` 测四条路径——正常、落盘超时、flush 抛错、close 抛错；断言「失败后 `setPreventClose(true)` 被调用」。
- **禁止项守卫**：`app/test/arch` 增加规则：`lib/` 下不得出现 `.destroy()`。
- **并行守卫**：`ExitSequence` 测试用 `Completer` 卡住保存与摘托盘，断言其余阶段已发起、`close()` 尚未调用，三者完成后才 `close()`；并断言默认 `saveTimeout <= 400ms`。退回串行会让测试超时失败。
- **CI 挂载**：现有 `flutter analyze` + `flutter test`；退出语义的平台行为靠 `docs/testing/` 人工记录。
- **验证矩阵**：六个平台各一次——桌面（X + 托盘 + 任务管理器）、macOS（Cmd+Q）、Linux（窗口关闭）、Android（返回键）、iOS（上滑）、Web（关闭标签页）；鸿蒙后续补。

## 7. 风险

| 风险 | 处理 |
|---|---|
| 落盘拖慢退出 | 400 ms 上限，超时即走；与摘托盘、解除关闭拦截并行 |
| 落盘失败导致数据丢失 | 记录未完成键；下次启动按既有恢复逻辑处理 |
| 单实例引入启动延迟或误判 | 用命名 mutex，超时即视为无实例，不阻塞启动 |
| 系统关机被阻止 | 只在明确需要时延迟，且必须有超时 |
| 退出保存窗口边界失败或超时 | 记录并跳过，继续退出；不恢复窗口或中断关闭 |
| 窗口隐藏期间退出拿不到正常边界 | 隐藏到托盘前缓存普通边界；取不到时保留上次记录，不写坏值 |

## 8. 退出时保存窗口位置与大小（Windows）

只处理退出侧的捕获与保存；启动读取与恢复归 [app-start](../app-start/design.md) 第 10 节。只对 Windows 生效（`usesCustomWindowChrome` 为真时才有自绘桌面窗口配置），其他平台不参与。

### 8.1 保存内容与归属

- 保存主窗口的普通边界：`x`、`y`、`width`、`height`、`maximized` 与记录版本；口径与 `window_manager` 窗口边界一致。最大化时保存最大化前的普通边界并标记 `maximized: true`；最小化与全屏不保存为可恢复状态。
- 记录的键、版本、JSON 格式归窗口域，经 store 门面的 KV（`StructuredStore` 的 `kv` 表，与启动读取共用键 `window.bounds`、`domain=window`）写入；不把窗口业务字段混入 `store/` 通用层。
- 只有真正退出应用才写记录；关闭到托盘只隐藏窗口，不写也不删记录。

### 8.2 普通边界的捕获

最大化、最小化或全屏时，`getBounds()` 返回的不是可恢复的普通窗口边界，也不能为了取值在退出前把窗口还原（会先闪一下）。做法：

- Windows 窗口监听普通状态下的移动与缩放事件，把最近一次普通边界缓存在 `DesktopHost` 内存里；只维护内存值，不在每次移动/缩放时写盘。
- 退出时取普通边界缓存与最大化状态：窗口可见时现查 `isMaximized()`，隐藏到托盘时取监听到的最大化状态；没有普通边界缓存时跳过保存，保留上次记录，不写全屏矩形或零尺寸。
- 托盘隐藏前也更新一次普通边界缓存；之后窗口保持隐藏，从托盘退出时用该缓存保存，与用户点击关闭按钮时看到的窗口位置一致。

### 8.3 退出顺序与失败处理

并入第 3 节的退出前落盘，不新增第二段等待：

```text
退出应用（窗口 X 未开托盘到托盘 / 托盘「退出」）
  ├─ 捕获普通边界并写入待落盘（400 ms 预算，超时/抛错记录后继续）
  ├─ releaseTray()
  └─ setPreventClose(false)
  → 三者全部结束后 close()
```

- 边界捕获失败、序列化失败、写入超时或抛错都只记录，不影响摘托盘和关闭；窗口记录未写入时保留旧记录，下次启动按旧记录或默认值走。
- 窗口与托盘资源都还在的时候捕获边界，不能等到 `close()` 之后；也不因为写记录推迟 `close()`。
- 与 §3 同批实现；若落盘阶段尚未落地，窗口记录写入也必须受同样的 400 ms 上限与「失败继续退出」约束，不得引入无限等待。
- 若 `releaseTray()` 或 `setPreventClose(false)` 抛错，不调用 `close()`，按既有失败恢复路径恢复窗口；若 `close()` 失败，沿用「解除拦截、显示、聚焦」恢复窗口；此时保存的边界就是恢复后窗口的边界，不额外回滚记录。

### 8.4 平台与验证

- 仅 Windows：由 `DesktopHost`/`DesktopShell` 装配窗口边界捕获与保存，`app.dart` 只经过既有退出入口；macOS、Linux、移动端与 Web 不捕获不保存。
- 单测（假 `DesktopHost`）：正常退出写入边界；关闭到托盘不写；最大化状态退出写最近普通边界；无普通边界时保留旧记录；捕获/写入抛错或超时不影响其余阶段并行与 `close()`；保存、摘托盘、解除拦截并行且 `close()` 最后；`close()` 失败恢复窗口。
- Windows 实机覆盖：普通窗口退出后重启恢复；最大化退出后重启回到原普通边界；关闭到托盘后再从托盘退出；任务管理器强杀后不要求保存；结果记入 `docs/testing/`。
