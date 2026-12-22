# 应用关闭

## Why

关闭有多条入口，但只有两条被编排过，而且没有任何落盘与退出原因记录：

- 窗口初始化时 `setPreventClose(true)`（`desktop_host.dart:71`），点 X 被拦截 → `_onWindowClose`（`app.dart:164`）→ 按 `closeToTray` 决定「隐藏到托盘」还是 `_exitApp()`；
- 托盘菜单 `exit_app` → `_exitApp()`（`app.dart:107`）；
- `_exitApp` → `ExitSequence`：摘托盘 → `setPreventClose(false)` → `close()`（`exit_sequence.dart:16-20`）；
- 失败时重新 `setPreventClose(true)` 并显示窗口（`app.dart:205-207`），这一条是对的，要保住；
- 已知坑：`destroy()` 在 Windows 上只是 `PostQuitMessage`，窗口会停在屏幕上约 3 秒（`exit_sequence.dart:4` 注释）。

**缺口**：退出前不 flush 未落盘的 KV 写入；不处理正在运行的会话与连接；系统注销/关机、任务管理器强杀、崩溃都没有约定；第二次启动会开第二个实例；各平台退出语义未定义。

## What Changes

- 定义四种「关闭」语义及各自时序：关闭到托盘、退出应用、系统结束进程、强制终止。
- 退出前 SHALL 在有限时间内 flush 未落盘状态，超时则放弃并继续退出，同时记录。
- 退出原因 SHALL 记录（窗口 X / 托盘 / 系统 / 单实例转发）。
- 禁止 `destroy()`；保持「退出失败窗口仍可用」的现有行为。
- 补单实例：第二次启动把参数转交给已运行实例并退出自身。
- Windows 退出时保存主窗口位置、大小与最大化状态：关闭窗口前捕获普通窗口边界与是否最大化并纳入退出前有界落盘，供下次启动恢复；关闭到托盘只是隐藏，不覆盖记录；捕获或保存失败不阻止退出。启动时读取与恢复归 `app-start`。

## Capabilities

### New Capabilities

- `app-shutdown`：关闭语义、退出前落盘、失败恢复与退出原因。

### Modified Capabilities

无。

## Impact

- `app/lib/platform/desktop/exit_sequence.dart`：加入落盘阶段与超时，并在关闭窗口前捕获窗口边界；
- `app/lib/app.dart`：`_exitApp` / `_onWindowClose` 传入退出原因；关闭到托盘隐藏前保留普通窗口边界供之后退出保存；
- `app/lib/platform/desktop/desktop_host.dart` / `desktop_shell.dart`：窗口边界能力与退出编排接入；
- `app/lib/store/store.dart` 或 KV 持久化层：提供 `flush()`；窗口记录格式与键归窗口域，经 store 门面的 KV 表写入键 `window.bounds`（`domain=window`），不混入通用层；
- 平台侧（Windows 单实例 mutex、系统会话结束事件）需要新增少量原生能力；
- 不改变正常使用路径的界面行为。

## 待补充

关闭流程的语义细节由维护者专门说明，本提案先列出开放问题（见 `design.md` 第 5 节），确认后再定稿。
