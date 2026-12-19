# App Shutdown

## Purpose

定义 OASX 的「关闭」语义与退出时序：四种关闭入口各自做什么、退出前必须保存什么、失败时如何回到可用状态，以及哪些调用被禁止。

## ADDED Requirements

### Requirement: 关闭语义

系统 SHALL 区分四种关闭：关闭到托盘（窗口隐藏、进程存活）、退出应用（进程结束）、系统结束（注销/关机）、强制终止（任务管理器/崩溃）。每种语义的行为 SHALL 在文档中固定。

#### Scenario: 点击窗口关闭按钮且开启关闭到托盘
- **WHEN** `closeToTray` 为真且托盘可用
- **THEN** 窗口隐藏，进程继续运行，托盘图标保留

#### Scenario: 点击窗口关闭按钮且未开启关闭到托盘
- **WHEN** `closeToTray` 为假或托盘不可用
- **THEN** 走退出应用时序

#### Scenario: 系统注销或关机
- **WHEN** 操作系统要求进程结束
- **THEN** 执行退出应用时序中的落盘，且不等待用户交互

#### Scenario: 强制终止
- **WHEN** 进程被外部强制结束
- **THEN** 不承诺落盘，但下次启动 MUST 能识别上次未正常退出

### Requirement: 退出前有界落盘

退出应用时 SHALL 在有限时间内 flush 未落盘的持久化写入，并以固定上限超时（建议 500 ms）；超时后 MUST 继续退出并记录未完成项。

#### Scenario: 落盘正常
- **WHEN** 退出时存在待写 KV
- **THEN** 在超时前完成写入，然后摘托盘并关闭窗口

#### Scenario: 落盘超时
- **WHEN** 待写数据在超时内未完成
- **THEN** 记录未完成项并继续退出，不得无限等待

#### Scenario: 落盘抛错
- **WHEN** flush 过程抛异常
- **THEN** 记录错误并继续退出，不得卡在退出中

### Requirement: 禁止 destroy

退出流程 MUST NOT 调用 `WindowManager.destroy()`。桌面窗口关闭 SHALL 通过「摘托盘 → 解除关闭拦截 → close()」完成。

#### Scenario: 有人改用 destroy
- **WHEN** 代码中出现 `destroy()`
- **THEN** 审查拒绝，并引用 `exit_sequence.dart` 的注释说明 Windows 上会残留约 3 秒

### Requirement: 退出失败可恢复

退出任一步骤失败时，窗口 MUST 保持可用（解除拦截、显示、聚焦），用户可以重试或继续使用。

#### Scenario: 关闭窗口失败
- **WHEN** `close()` 抛错
- **THEN** 恢复关闭拦截并显示窗口，记录错误

### Requirement: 退出原因可观测

每次退出 SHALL 记录原因与阶段耗时，格式由测试锁定。

#### Scenario: 排查退出慢
- **WHEN** 用户报告「关不掉 / 关了 3 秒才消失」
- **THEN** 日志能看到退出原因、各阶段耗时与失败点
