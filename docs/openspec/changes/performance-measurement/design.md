# 设计：性能测试域

四项测量共用一套产物与统计口径，工具各自独立。原则：**能纯函数化的就纯函数化**，需要引擎或进程的只做薄适配，保证绝大部分逻辑可被 `flutter test` 覆盖。

## 1. 当前工具（开放集合）

下表只是**当前已有**的工具，不是白名单。新增工具按 §1.1 准入，不需要先改这张表。

| 项 | 指标 | 工具 | 产物 | 模式 | 现状 |
|---|---|---|---|---|---|
| 速度 | 启动各段耗时、交互响应 | `--trace-startup` + `StartupReport` | `build/start_up_info.json` → 解析 | profile | 解析器已有 |
| 帧率 | 卡顿比例、p95 帧耗时、最差帧 | `addTimingsCallback` + `FrameReport` | `build/performance/frames-<ts>.json` | profile | 工具已有，未接入 app |
| 内存 | 堆、外部内存、RSS 趋势 | `vm_service getMemoryUsage` + `ProcessInfo` | `build/performance/memory-<ts>.json` | profile（RSS 可 release） | 计划 |
| CPU | 热点函数与调用栈 | DevTools profiler、`--cache-startup-profile` | 人工记录 + 截图 | profile | 计划（只定位） |

## 1.1 新增工具的准入

一个工具要进本域，四条同时满足：

1. 文档写清**什么时候别用**：误用后果 + 正确替代，缺一不算完成；
2. 产物字段、单位、落盘位置固定；
3. 核心逻辑可纯函数测试，需要引擎或进程的只做薄适配；
4. 不把数值接进 CI 通过条件。

## 2. 速度

启动口径见 `app-start` 与本域 `design.md` 的速度部分：P0 进程创建、P1 引擎入口、P2 `main()`、D（引擎入口 → 首帧光栅化）。解析已实现于 `lib/dev/startup_report.dart`；首个真实样本（2026-12-19，Windows 桌面，profile，N=1）读出 `68.4 / 337.9 / 621.4 ms`，明细与 11 个节点的定义在 `app-start/design.md` §1。

`621.4 ms` 对应节点 10（GPU 画完），**不是用户看见**；节点 11（窗口显示）没有可读字段，需要外部计时。

交互延迟不单独造工具：一次点击到下一帧的时间，就是帧率工具里的 `buildDuration + rasterDuration`，用同一份 `FrameReport` 读。

**别用**：`Stopwatch` 包一次点击（不含 vsync 等待与光栅化）；`appearanceLoaded` 当首帧。

## 3. 帧率

采集：`SchedulerBinding.instance.addTimingsCallback`，每批 `FrameTiming` 转成 `FrameSample(buildMs, rasterMs)`，累加到 `FrameReport`。

判据：单帧 `buildMs + rasterMs > budgetMs` 即卡顿。默认 16.7 ms（60 Hz），可按设备刷新率覆盖（144 Hz → 6.9 ms）。

输出：帧数、卡顿帧数、卡顿比例、median、p95、最差帧。样本 < 5 标注「仅供参考」。

实现位置：`lib/dev/frame_stats.dart`（纯计算，已实现），采样接入是任务。

**别用**：

- 别在 debug 下取发布数字（断言与 JIT 让 build 偏大）；
- 别把 `addTimingsCallback` 的数据当「首帧时刻」（它批量送达，且首帧前不可靠）；
- 别用集成测试的 `watchPerformance` 测启动（测试框架注入 binding，启动顺序被改）；
- 别只报平均帧率：平均 58 fps 也可能每秒卡一下，必须看 p95 与卡顿比例。

## 4. 内存

三个来源，按可得性选：

| 来源 | 给什么 | 何时用 |
|---|---|---|
| `vm_service.getMemoryUsage(isolateId)` | `heapUsage`、`heapCapacity`、`externalUsage`（字节） | profile / debug，应用运行中 |
| `ProcessInfo.currentRss` / `maxRss` | 进程常驻内存 | 应用内自记，release 也可 |
| 系统工具 | Windows `Get-Process`、macOS `footprint`、Linux `ps`/`smem`、Android `dumpsys meminfo`、iOS Instruments、Web Chrome DevTools；鸿蒙用 DevEco 工具（待补） | 外部记录，release |

判定：**看趋势**。同一操作重复 5 轮，看每轮结束后的 RSS / 堆是否单调上升；单点高水位不构成泄漏结论。要定位对象，再用 `getAllocationProfile` 或 DevTools Memory 的 snapshot diff。

**别用**：别用一次 `getMemoryUsage` 判断泄漏；别在 debug 下比较绝对堆大小；别在 GC 刚跑完的瞬间采样当稳态。

## 5. CPU

只有定位，不出数字：

- 启动热点：`flutter run --profile --trace-startup --cache-startup-profile`，DevTools 读；
- 运行中热点：DevTools CPU profiler，采 5–10 秒；
- 结论写成「热点函数 + 调用栈 + 可能的调用点」，不写「CPU 用了 37%」。

**别用**：别用 CPU 百分比做基线（受机器负载影响）；别在 debug 下看 profiler 的绝对耗时。

## 6. 产物与统计

统一 JSON：

```json
{
  "kind": "startup | frames | memory | cpu",
  "mode": "profile | release",
  "platform": "<平台>-<架构>",
  "flutter": "3.50.1",
  "capturedAt": "2026-12-19T09:00:00Z",
  "samples": [ ... ],
  "summary": { "count": 5, "median": 0.0, "p95": 0.0, "min": 0.0, "max": 0.0, "insufficient": false }
}
```

统计规则：median 取排序中位；p95 用 nearest-rank（`ceil(0.95n) - 1`）；`n < 5` 时 `insufficient = true`，分位数仅供参考。

## 7. 与其它域的关系

| 域 | 关系 |
|---|---|
| `app-start` | 消费启动数字，决定改哪一段 |
| `establish-quality-gate` | CI 只挂纯函数测试；时间阈值门另开提案 |

## 8. 代码质量管理体系

- **命令**：`cd app && flutter analyze`；`cd app && flutter test test/dev`；`cd app && dart format --output=none --set-exit-if-changed lib/dev test/dev`。
- **守卫**：统计函数逐值断言（median/p95/jank 边界）；产物字段名由测试锁定，改字段必须先改测试。
- **不写 flaky 断言**：测试里不出现「真实耗时小于 X」，只用构造样本。
- **CI 挂载**：随现有 `test` job；不新增 workflow。
- **验证矩阵**：六个平台（Android、iOS、Linux、macOS、Web、Windows）各至少一次；鸿蒙同口径后续纳入。速度与帧率用 profile，Web 用浏览器 Performance，release 只记 RSS 与体积。

## 9. 边界（测不到什么）

- 进程创建时间的绝对精度（系统时钟粒度约 15.6 ms）。
- 首帧之后、单帧内部的细分（只有 build/raster 两段）。
- release 构建的内部状态（没有 VM service）。
- 集成测试里的「启动」不等于用户启动。
- 桌面与 Web 没有 systrace 等价物；Android/iOS 有 systrace，但本域暂未接入，引擎内部只能靠 trace。
- 各平台工具链差异大（Web 无 VM service、鸿蒙工具链未评估），跨平台数字不直接互比。
- 内存泄漏的因果（只能看趋势与快照差异，不能证明某对象一定泄漏）。
