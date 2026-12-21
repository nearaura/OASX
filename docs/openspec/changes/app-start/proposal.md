# 应用启动

## Why

冷启动是「双击图标 → 应用可交互」的完整链路。目前这条链路没有独立的定义：`app/lib/main.dart` 只有三个日志标记，`performance-measurement` 域只负责怎么量，没人负责「哪一段该改、改到什么程度算完成」。

已知事实：

- **profile 首样本（2026-12-19，Windows 桌面，N=1）**：引擎入口 → 首帧构建 337.9 ms，其中框架初始化后 269.4 ms、`main()` 的两个 `await` 占 262 ms；首帧构建 → 光栅化另有 283.5 ms，合计 621.4 ms 画完第一帧（GPU）。窗口显示（用户真正看见）是节点 11，尚未测。明细与 11 个节点见 `design.md` §1。
- 早期 debug 日志（2026-12-18，7 次）曾给出「两个 await 中位 89 ms、`main()` → 外观约 575 ms」。按本域规则 debug 数字不与 profile 混用，已不再作为结论。

也就是说，感知等待的大头是 `main()` 里两个阻塞 `await` 加上引擎侧首帧光栅化；存储与外观在本次样本里不是主因，但冷缓存下需要重测。

## What Changes

- 定义应用启动的 11 个节点（进程创建 → 窗口显示）与判定口径，区分「图层产出」「GPU 画完」「用户看见」三个时刻。
- 规定**首帧只等必要项**：首帧渲染 SHALL NOT 依赖外观主题加载、存储迁移、非首屏资源的完成；这些项在首帧后补齐，且失败不阻塞界面。
- 把 `main()` 里阻塞首帧的 `await`（窗口配置、玻璃初始化）改为不阻塞或延后到首帧之后，具体顺序以测量结果为准。
- Windows 桌面启动时恢复上次保存的窗口位置、大小与最大化状态：本地窗口记录在存储就绪后、窗口可见前应用，最大化记录在设置普通边界后重新最大化；无记录、记录损坏或不可用时回退默认 1200×800 居中。记录由退出流程保存，归 `app-shutdown`；启动侧只负责读取、校验与恢复。
- 与 `performance-measurement` 分工：该域提供数字与工具，本域消费数字并定义目标与改动。
- `profile` 构建下的 driver 扩展必须默认关闭：2026-12-19 实测它会让 profile 启动直接抛 `ext.flutter.exit` 重复注册并永远等不到首帧；现改为 `--dart-define=OASX_DRIVER` 门控。

## Capabilities

### New Capabilities

- `app-start`：启动链路的分段、目标、首帧依赖约束与优化验收。

### Modified Capabilities

无。

## Impact

- `app/lib/main.dart`：调整两个 `await` 的位置与阻塞性；driver 扩展改为 debug 或 `--dart-define` 门控。
- `app/lib/platform/desktop/desktop_host.dart`：Windows 窗口初始边界改为读取窗口记录，无有效记录时使用默认居中；不新增必须等待 `show()`/`focus()` 的前置。
- 窗口记录读写只增加启动侧读取；退出时捕获与落盘在 `app-shutdown` 中实现，存储格式与键归窗口域，经 store 门面访问，不污染通用存储层。
- `app/lib/app.dart` 与外观/存储 provider：首帧后的补齐时机。
- 新增或扩展启动标记（与测量域共用格式）。
- 不涉及依赖升级与平台通道；窗口工作区读取将 `screen_retriever` 从传递依赖提升为直接依赖，窗口本身沿用 `window_manager`。不改首屏视觉设计，只改「什么时候出现」。
