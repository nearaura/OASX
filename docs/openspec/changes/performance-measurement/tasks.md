# 任务：性能测试域

## 1. 基础

- [x] 1.1 速度：`lib/dev/startup_report.dart` 解析 `start_up_info.json`，`test/dev/startup_report_test.dart` 覆盖缺字段/负数/时序颠倒
- [x] 1.2 帧率：`lib/dev/frame_stats.dart` 提供 `FrameSample` 与 `FrameReport`，`test/dev/frame_stats_test.dart` 覆盖阈值/分位/空输入
- [ ] 1.3 统一产物目录 `build/performance/` 与 JSON 字段（见 design §6）
- [ ] 1.4 一行摘要格式（`[perf] kind=frames count=300 jank=1.2% p95=18.4ms`），由测试锁定

## 2. 帧率

- [ ] 2.1 采样器：`addTimingsCallback` → `FrameSample` 累加，提供 `start()` / `stop()` / `report()`
- [ ] 2.2 接入方式：debug/profile 下由 `--dart-define` 开关启用，release 不启用
- [ ] 2.3 预置预算：按 `PlatformDispatcher.instance.views.first.display.refreshRate` 推导，取不到则 60 Hz
- [ ] 2.4 采一轮真实数据（滚动列表、切换页面各 10 秒），逐平台至少一台，登记 p95 与卡顿比例

## 3. 内存

- [ ] 3.1 `MemorySample`：解析 `getMemoryUsage` 的 `heapUsage` / `heapCapacity` / `externalUsage`，单位字节
- [ ] 3.2 进程 RSS：`ProcessInfo.currentRss` 采样
- [ ] 3.3 趋势判定：同一操作重复 5 轮，输出斜率与是否单调上升
- [ ] 3.4 平台外部记录命令写进手册（六端 + 鸿蒙）

## 4. CPU

- [ ] 4.1 手册写明「启动热点」与「运行中热点」两条命令
- [ ] 4.2 采一次启动 profile 与一次运行中 profile，写热点结论（只定位）

## 5. 速度（收尾）

- [x] 5.1 用真实 `start_up_info.json` 验证解析器：2026-12-19 profile 样本给出 `engine_to_framework=68.4ms engine_to_first_frame=337.9ms engine_to_rasterized=621.4ms framework_to_first_frame=269.4ms`，无 `problems`
- [x] 5.2 启动探针（Windows）：`tool/startup_probe.py` 跑 N 次 profile，采 6 个可测节点 + 3 个日志桩，输出 JSON 与 HTML；3 样本首跑 `P0→P11` 中位 654 ms
- [ ] 5.3 交叉校验：官方 trace 的 D 与探针的 A 是否量级一致
- [ ] 5.4 其它平台的探针：进程创建与窗口可见需要各自的 API（Android `ActivityManager`、iOS `os_signpost`、Web `performance`），不假装一份脚本通吃

## 6. 测试

- [ ] 6.1 三个工具的边界用例齐全（空、单样本、<5 样本、阈值恰好相等）
- [ ] 6.2 `cd app && flutter test test/dev` 通过
- [ ] 6.3 `cd app && flutter analyze` 无新增问题
- [ ] 6.4 `cd app && dart format --output=none --set-exit-if-changed lib/dev test/dev`

## 7. 验收

- [ ] 7.1 四项各有一条真实采集记录，字段完整、可重跑
- [ ] 7.2 文档写明边界与「别用」清单
- [ ] 7.3 与 `app-start` 的接口一致：速度数字口径不再重复定义
- [ ] 7.4 新增工具时补「什么时候别用」清单与产物字段（准入见 design §1.1）
