# 性能测试域

## Why

上一版只覆盖启动。实际要回答的是四类问题：**启动与交互有多快、连续运行帧率稳不稳、内存涨不涨、CPU 谁在吃**。现在只有启动产物解析器，另外三类没有采集手段，卡顿和内存增长只能靠体感，改完也无法证明变好了。

本域就是这些测量工具的归口：工具、脚本、测试都放这里，其它域消费数字，不各写一套。

## What Changes

- 把域定为「性能测试域」，当前覆盖四类问题：**速度**（启动 + 交互延迟）、**帧率**（卡顿/掉帧）、**内存**、**CPU**；类别与工具都保持开放，后面可以继续加。
- 每项交付三件套：工具（Dart 库，纯函数可单测）、脚本（采集与汇总）、测试。
- 工具集不封死：每新增一个工具，必须同时给出「什么时候不该用」、产物字段与测试，否则不算交付。
- 平台范围：Android、iOS、Linux、macOS、Web、Windows；鸿蒙按同一口径后续纳入，不把单一平台写进结论。
- 统一产物：`build/performance/<项目>-<时间戳>.json`，字段固定；统一一行摘要日志。
- 统一统计口径：样本数、median、p95、min、max；jank 比例；样本不足只报原始值。
- 帧率给出明确判据：单帧 `build + raster` 超过刷新预算即算卡顿，预算按刷新率配置（60 Hz = 16.7 ms，144 Hz = 6.9 ms）。
- 不接 CI 阈值：时间类指标噪声大，接门只会被绕过。CI 只跑纯函数测试。
- 与 `app-start`（改哪一段）和 `establish-quality-gate`（门禁归属）分工。

## Capabilities

### New Capabilities

- `performance-measurement`：性能测试域的范围、工具、产物格式与统计口径。

### Modified Capabilities

无。

## Related Changes

- [app-start](../app-start/proposal.md)：消费速度数字，负责「哪一段该改、改到什么程度算完成」。
- [establish-quality-gate](../establish-quality-gate/proposal.md)：定义 `CI OK` 汇总；本域只把纯函数测试挂进去。

## Impact

- 新增 `app/lib/dev/` 下的测量工具、`app/test/dev/` 下的测试、`app/tool/` 下的脚本、`docs/assets/performance/` 下的手册。
- 不改变启动与业务行为，不引入运行时依赖，不上报数据。
