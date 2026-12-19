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

1. 退出时序插入 `flush(timeout: 500ms)`，位置在 `releaseTray()` **之前**：托盘是给用户看的反馈，落盘才是数据；
2. 超时不是错误：记录未完成键，继续退出；
3. 落盘期间窗口保持显示，不提前隐藏，避免用户以为已经关了；
4. 失败不阻断：任何异常都继续走到 `close()`。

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
- **时序断言**：测试记录调用顺序，固定为 `flush → releaseTray → setPreventClose(false) → close`。
- **CI 挂载**：现有 `flutter analyze` + `flutter test`；退出语义的平台行为靠 `docs/testing/` 人工记录。
- **验证矩阵**：六个平台各一次——桌面（X + 托盘 + 任务管理器）、macOS（Cmd+Q）、Linux（窗口关闭）、Android（返回键）、iOS（上滑）、Web（关闭标签页）；鸿蒙后续补。

## 7. 风险

| 风险 | 处理 |
|---|---|
| 落盘拖慢退出 | 500 ms 上限，超时即走 |
| 落盘失败导致数据丢失 | 记录未完成键；下次启动按既有恢复逻辑处理 |
| 单实例引入启动延迟或误判 | 用命名 mutex，超时即视为无实例，不阻塞启动 |
| 系统关机被阻止 | 只在明确需要时延迟，且必须有超时 |
