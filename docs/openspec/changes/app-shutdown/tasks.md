# 任务：应用关闭

## 1. 定语义（等维护者确认第 5 节的 7 个问题）

- [ ] 1.1 确认关闭到托盘是否落盘
- [ ] 1.2 确认退出时任务/连接的处理方式
- [ ] 1.3 确认是否需要单实例、第二次启动的行为
- [ ] 1.4 确认 Android 返回键与 Web 关闭标签页的语义
- [ ] 1.5 把结论写回 `design.md` 第 2、4 节

## 2. 落盘

- [ ] 2.1 给 KV 持久化层提供 `flush({Duration timeout})`，返回未完成的键
- [ ] 2.2 `ExitSequence` 插入 flush 阶段，顺序固定为 `flush → releaseTray → setPreventClose(false) → close`
- [ ] 2.3 超时 500 ms，超时与异常都继续退出并记录
- [ ] 2.4 退出期间窗口保持可见，直到 `close()` 才消失

## 3. 退出原因与失败恢复

- [ ] 3.1 `_exitApp` 接收原因（`windowClose` / `trayExit` / `systemEnd`），写入日志
- [ ] 3.2 保持现有失败恢复：恢复关闭拦截并显示窗口
- [ ] 3.3 日志记录各阶段耗时，格式由测试锁定

## 4. 平台

- [ ] 4.1 Windows：实测系统注销/关机是否触发 `onWindowClose`（`WM_QUERYENDSESSION`），补处理或记录结论
- [ ] 4.2 Windows：单实例 mutex + 参数转交（若 1.3 确认需要）
- [ ] 4.3 macOS：确认 Cmd+Q 走同一路径
- [ ] 4.4 Linux：确认窗口管理器关闭与直接杀进程的行为
- [ ] 4.5 Android：按 1.4 的结论实现返回键
- [ ] 4.6 iOS：确认上滑关闭与进入后台的处理
- [ ] 4.7 Web：确认关闭标签页是否需要提示
- [ ] 4.8 鸿蒙：窗口与返回语义待评估后补入

## 5. 测试

- [ ] 5.1 `ExitSequence` 四条路径单测（正常/超时/flush 抛错/close 抛错）
- [ ] 5.2 断言调用顺序与失败后 `setPreventClose(true)`
- [ ] 5.3 `app/test/arch` 增加「禁止 destroy()」规则
- [ ] 5.4 `cd app && flutter analyze`、`cd app && flutter test` 通过

## 6. 验收

- [ ] 6.1 六个平台各一次：桌面（X 的两种 `closeToTray` 状态、托盘退出、任务管理器强杀）、移动端（返回键/上滑）、Web（关闭标签页）
- [ ] 6.2 退出耗时记录到文档，含落盘阶段耗时
- [ ] 6.3 结果写回 `design.md` 与 `docs/testing/` 下对应平台的记录

## 7. 后续（不在本次范围）

- [ ] 7.1 「上次未正常退出」的启动提示
- [ ] 7.2 退出前对未完成任务的确认对话框
