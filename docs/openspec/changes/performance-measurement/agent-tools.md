# Agent 工具面

写给接手这件事的 agent（以及想用 agent 测的人）。结论先行：**MCP 保持默认配置，不额外开启能力**；agent 用 MCP 做「连上、看状态、热重载」，用 shell 做「起进程、跑测量、跑测试」。

**平台范围**：Android、iOS、Linux、macOS、Web、Windows；鸿蒙按同一套口径后续纳入。本文命令一律写成 `-d <device>`，具体设备用 `flutter devices` 查，不要把某一次桌面会话当成跨平台结论。

本域覆盖四类问题：速度、帧率、内存、CPU。工具清单是开放集合，当前只有这些；新增工具按「写明别用 + 产物字段 + 测试」三条补进来（见 `design.md` §1.1）。

本文件里的实测记录来自一次 Windows 桌面会话；其它平台未实测，文中「已实测」只代表那一次。

## 1. 已启用的 MCP 工具

`dart mcp-server` 默认暴露 14 个工具，以下是与本域相关的当前清单，不是封闭集合。

| 工具 | 实测状态 | 用在哪 | 什么时候别用 |
|---|---|---|---|
| `dtd` | 可用 | `listDtdUris` → `connect` → `listConnectedApps`，其它一切的前置 | 别在 app 未注册时反复 connect；先看 `listDtdUris` |
| `hot_reload` | 已成功 | 改完标记代码立即生效 | 改的是 `main()` 顶层初始化顺序或全局常量时别用，会得到半新半旧的状态，用 `hot_restart` |
| `hot_restart` | 可用 | 改初始化顺序、全局常量 | 它重置状态，测量起点会变；别用它做前后对比 |
| `get_runtime_errors` | 已调用 | 启动失败、首帧异常的第一现场 | 只保留最近错误；**别把它当完整日志**，历史错误去 `app-logs/` 找 |
| `widget_inspector` | 已取到树 | 确认首帧后树已建出来 | 别在首帧前调用（树还不存在）；别用它的树耗时当性能数据 |
| `vm_service` | 多项已验证 | `getVMTimeline`、`getMemoryUsage`、isolate、profiler 开关 | **别事后拉启动 timeline**（见陷阱）；别对 release 调用（没有 VM service） |
| `analyze_files` | 可用 | 改完自检 | 只覆盖登记的 project root，跨 worktree 无效 |
| `lsp` / `read_package_uris` / `rip_grep_packages` | 可用 | 查 Flutter SDK 与依赖实现 | 别用它替代读本仓库文件 |
| `pub` | 可用 | 加依赖后取包 | 别指望它代替完整的 `flutter pub get` 输出 |

Web 没有 VM service，上面依赖它的条目在 Web 上都不适用。

## 2. 未启用的能力（本次决定不开）

| 能力 | 对应工具 | 替代做法 |
|---|---|---|
| 起停应用、读应用输出 | `launch_app`、`list_running_apps`、`stop_app`、`get_app_logs` | shell：`flutter run` / `flutter build`，日志从 `app-logs/` 读 |
| 跑测试 | `run_tests` | shell：`flutter test` |
| 格式化 / 修复 | `dart_format`、`dart_fix` | shell：`dart format`、`dart fix` |
| 驱动式集成测试 | `flutter_driver_user_journey_test` | shell：`flutter test integration_test/... -d <device>` |

要开的话（本域不执行，仅记录）：`dart mcp-server --enable flutter_app_lifecycle,run_tests,dart_format`。这改的是本机 MCP 配置，不是仓库文件。

`launch_app` 即使开启也**不能**替代 `--trace-startup`：它起的是普通调试会话，采不到启动 trace。

## 3. 每个动作怎么走

| 想做的事 | 走哪 | 具体 |
|---|---|---|
| 采启动测量 | shell | `flutter run -d <device> --profile --trace-startup` |
| 把启动产物算成时长 | Dart | `StartupReport.fromJson`，见 `lib/dev/startup_report.dart` |
| 算帧率与卡顿 | Dart | `FrameReport.fromSamples` / `fromTimings`，见 `lib/dev/frame_stats.dart` |
| 看内存 | MCP | `vm_service` → `getMemoryUsage`（字节） |
| 看 CPU 热点 | shell + DevTools | `--cache-startup-profile` 或 profiler |
| 改完标记代码看效果 | MCP | `hot_reload` |
| 看运行中异常 | MCP | `get_runtime_errors` |
| 跑单测 / widget 测试 | shell | `flutter test` |
| 采启动节点表 + HTML 报告 | shell | `python tool/startup_probe.py --samples 5` |
| 首帧后逐帧留痕 + 差分 | shell | `python tool/startup_probe.py --samples 1 --frame-trace` |
| 跑集成测试 | shell | `flutter test integration_test/startup_smoke_test.dart -d <device>` |

启动探针把 6 个可测节点 + 3 个日志桩写到 `docs/assets/performance/`：`startup-report.html`（横轴 + 每段名称与毫秒，直接标在图上；开了 `--frame-trace` 时在节点图下面单列一段「首帧之后」）、`startup.md`（同一张表，方便 diff）、`startup-latest.json`（原始样本与中位）。固定文件名，**只保留最新一份**，每次覆盖。测量期间窗口会被压到最底层并加 `WS_EX_NOACTIVATE`，不抢前台焦点。**别用在**：CI / GitHub Actions（机器不可比）、单次采样（至少 5 次取中位）、非 Windows（脚本直接拒绝，各平台 API 不同）。

逐帧留痕把首帧后的每一帧原始 RGBA 存到 `app/build/frame-trace/latest/`（RGBA、转出的 PNG、缩略图、差分图都不入库），PNG 编码、差分与报告都在工具进程里做，应用进程只做 GPU 回读。`docs/assets/performance/` 留 `frame-trace.html`（缩略图与差分缩略图内嵌为 data URI，直接能看）与 `frame-trace.json`。agent 不需要打开图片：读 `summary.json` / `changes.jsonl` 就够，字段是帧号、距首帧、变化像素、占比、平均差、包围盒。**别用在**：release（抓帧代码不编译进去）、Web（没有 `dart:io` 落盘）、CI（没有窗口、帧时序不可比）、要求「精确 60 fps」时——每帧一次 GPU 回读（本机中位 15.7 ms）就是上限，2 秒约 48 张，`run.json` 的「抓到 / 渲染」会如实分开写。另一个坑：`--use-application-binary` 是「原样运行已构建的二进制」，会忽略 `--dart-define`；所以抓帧模式让 `flutter run` 带 define 重新编译一次，不再复用它。

## 4. 启动开关：什么时候别用

| 开关 | 它做什么 | 什么时候最好别用 | 什么时候才用 |
|---|---|---|---|
| `--await-first-frame-when-tracing`（默认开） | 等 `Rasterized first useful frame` 再 dump，然后退出 | **别为了「快一点」或「怕卡住」关掉**：关掉拿到「应用刚起来」的快照，首帧可能没到，数字偏小且不可比 | 只在首帧事件永远不来（窗口起不来、启动卡死）时，用 `--no-await-…` 取残缺 trace 看卡在哪 |
| `--endless-trace-buffer` | 环形缓冲改成无限 | **别在普通 `flutter run` 常开**：内存持续增长 | 只在 `--trace-startup` 且首帧 >10 s 或事件量巨大时开一次 |
| `--cache-startup-profile` | 缓存首帧前 CPU profile 给 DevTools | **别日常开，也别当测量工具**：不产出任何时间数字，只回答「谁在吃 CPU」 | 定位启动热点时开一次 |
| `--no-enable-dart-profiling` | 关 VM CPU 采样 | **别默认关**：DevTools CPU 视图会没数据；采样开销毫秒级，解释不了几百毫秒的差距 | 只在怀疑采样影响微秒级对比时临时关 |

固定口径：启动基线只用 `flutter run -d <device> --profile --trace-startup`，不加其它开关。

这个开关在六端并非都可用：桌面与移动端可用；**Web 没有 VM service**，`--trace-startup` 不适用，改用浏览器 Performance 面板；鸿蒙的工具链差异待补。

## 5. 插桩函数：什么时候别用

| 函数 | 它能给什么 | 什么时候最好别用 | 该用什么 |
|---|---|---|---|
| `addTimingsCallback` | 每帧 build / raster 耗时 | 别用它测启动（首帧前不可靠，且批量送达）；别在回调里做重活 | 启动用 `--trace-startup`；帧率用本域 `FrameReport` |
| `addPostFrameCallback` | 本帧构建结束 | 别当「已上屏」；别在里面 `setState` 成环；别用它测耗时（不带时长） | 需要时长用 `FrameTiming` |
| `Timeline.startSync/endSync` | 一段同步区间 | **别跨 `await`**（同步语义会错位）；别高频调用；别在 release 依赖 | 打点用 `instantSync`；跨异步用首尾两个 instant |
| `Stopwatch` | 墙钟时长 | 别跨设备比较；别测帧间隔（vsync 对齐） | 帧用 `FrameTiming` |
| `debugProfileBuildsEnabled` 等 | build/layout/paint 进 trace | 别常开（trace 被冲掉） | 只在 DevTools 里临时开 |
| `showPerformanceOverlay` | 屏幕上的 UI/Raster 条 | 别在截图做基线时开 | 只用于手动排查 |

通用规则：插桩只在 debug / profile 有效；任何「release 上量到了」的说法都值得怀疑。

## 6. 其他三项：帧率 / 内存 / CPU

### 帧率

| 入口 | 适用 | 限制 |
|---|---|---|
| `addTimingsCallback` + `FrameReport` | 应用内连续监控，六端通用 | 只统计有绘制的帧；回调异步送达；debug 下数值偏大 |
| `IntegrationTestWidgetsFlutterBinding.watchPerformance` | 集成测试里跑一段操作并聚合 | 需要 `flutter drive --profile`；慢，不进 PR |
| DevTools Performance | 人工定位某次卡顿 | 不产数字，只给人看；需要 VM service，Web 用浏览器 Performance |

别用：只报平均帧率（平均 58 fps 也可能每秒卡一下）、把首帧算进帧率、在 widget 测试里量帧耗时（假时钟）。

### 内存

| 入口 | 给什么 | 限制 |
|---|---|---|
| `vm_service getMemoryUsage` | `heapUsage` / `heapCapacity` / `externalUsage`（字节） | 需要 profile/debug；只反映当前 isolate；Web 无 |
| `ProcessInfo.currentRss` | 进程常驻内存 | 应用内自记；六端可用（Web 语义弱） |
| 系统工具 | Windows `Get-Process`、macOS `footprint`、Linux `ps`/`smem`、Android `dumpsys meminfo`、iOS Instruments、Web Chrome DevTools | 只能外部运行，粒度粗；鸿蒙用 DevEco 工具待补 |

别用：一次快照判断泄漏（要看多轮趋势）；debug 下比较绝对堆大小；GC 刚结束时采样当稳态。

### CPU

只有定位，不出数字：`--cache-startup-profile` 看启动热点，DevTools CPU profiler 看运行中热点，结论写成「热点函数 + 调用栈」。

别用：CPU 百分比当基线（受机器负载影响）；debug 下的绝对耗时。

## 7. 陷阱（都是实测或源码核对过的）

1. **事后拉不到启动 timeline。** `getVMTimeline {0, 2000ms}` 只返回线程名元数据——启动事件早被环形缓冲挤掉。启动数据只能来自 `--trace-startup`。
2. **两个 DTD 同时连着。** 有多个 app 时 `hot_reload` / `get_runtime_errors` 必须带 `appUri`。
3. **MCP 文件类工具受 project root 限制。** 当前 root 是 `D:\Project\OASX`，工作树在 `C:\Users\neptine\.codex\worktrees\...`；对工作树的改动只能用文件工具。
4. **debug 数字不作数。** JIT + 断言 + debug 服务。只认 `--profile`。
5. **profile 下 driver 扩展曾经必崩。** 2026-12-19 实测：`flutter run -d windows --profile --trace-startup` 直接抛 `Invalid argument(s): Extension already registered: ext.flutter.exit`，然后永远等不到首帧。原因是 `main.dart` 用 `!kReleaseMode` 判断，profile 也在内。已改为 `--dart-define=OASX_DRIVER=true` 门控，默认关闭；要跑驱动式测试时显式打开。
6. **构建耗时因平台而异。** 桌面 Debug 首次约 32 s，移动端更久；集成测试别放进 PR 循环。
7. **光栅化 ≠ 上屏。** `timeToFirstFrameRasterizedMicros` 是 GPU 画完，结果还在缓冲里；用户真正看见要等窗口显示/合成。报告里写「首帧 621 ms」时必须注明是哪一种，节点表见 `app-start/design.md` §1.1。

## 8. 能不能用工具测 widget / 集成测试 / CI

| 类型 | 能测 | 不能测 | CI |
|---|---|---|---|
| widget | 行为与结构（首帧出现、StorageGate 分支、工具函数） | **任何真实耗时与帧率**（假时钟，`expect(elapsed < X)` 必 flaky） | 已进，33 s |
| 集成 | 真实设备行为、标记是否打出、有无异常 | 启动耗时（框架注入 binding，启动顺序被改） | 需要带图形环境的 runner 或真机；当前未配置 |
| 测量 | 真实启动 A/B/C/D、帧率、内存 | — | 不进，等基线稳定 |

补充：`flutter test` 不扫描 `integration_test/`，所以新增目录**不会**拖慢 PR；要把集成测试接进 CI，得为每个目标平台准备 runner（Linux 桌面、macOS、Windows、Android 模拟器），成本高，暂不做。

## 9. 测试工具现状

| 类型 | 位置 | 命令 | 进 CI | 实测耗时 |
|---|---|---|---|---|
| 启动探针 | `app/tool/startup_probe.py`（Windows） | `python tool/startup_probe.py --samples 5` | 否 | 5 样本约 2–3 min（加 `--frame-trace` 再算抓帧与报告） |
| 逐帧报告 | `app/tool/frame_trace_report.dart` | `python tool/startup_probe.py --samples 1 --frame-trace` | 否 | 每 120 帧约 5–10 s（解码 + 差分 + 出图） |
| 开发工具测试 | `app/test/dev/`（启动解析、帧率统计、帧差分；不限于启动，任何 dev 工具的用例都放这里） | `flutter test test/dev` | 是（随全量） | < 1 s（25 例） |
| 探针守卫 | `app/tool/tests/test_startup_probe.py` | `python -m unittest discover -s tool/tests -p "test_*.py"` | 是（CI `test` job） | < 1 s（20 例） |
| 启动预算守卫 | `app/tool/tests/test_startup_baseline.py` | 同上 | 是（CI `test` job） | < 1 s（5 例；读仓库里最新的 `startup-latest.json`，不重测） |
| 单元 / widget | `app/test/**` | `flutter test` | 是 | 33 s（390 例） |
| 集成 | `app/integration_test/startup_smoke_test.dart` | `flutter test integration_test/startup_smoke_test.dart -d <device>` | 否 | 首次构建约 32 s（桌面 Debug）+ 运行 |
| drive 入口 | `app/test_driver/integration_test.dart` | `flutter drive --driver=test_driver/integration_test.dart --target=integration_test/startup_smoke_test.dart -d <device>` | 否 | 同上 |

## 10. 命令速查

```powershell
cd app

# 依赖
flutter pub get

# 查设备（决定 -d 用什么）
flutter devices

# 日常回归（CI 同款）
flutter test
flutter analyze --no-fatal-infos

# 本域工具测试
flutter test test/dev
python -m unittest discover -s tool/tests -p "test_*.py"

# 首帧后连抓 2 秒帧并出差分报告（图片落 build/，报告双份）
python tool/startup_probe.py --samples 1 --frame-trace

# 起一次启动测量，产物落 build/
flutter run -d <device> --profile --trace-startup

# 集成测试（慢，偶尔跑）
flutter test integration_test/startup_smoke_test.dart -d <device>
```

## 11. 与 skill 的分工

| 场景 | 用哪个 |
|---|---|
| 改这套文档、起新提案 | `openspec-propose` / `openspec` |
| 审查测量相关改动 | `review` |
| 提 PR | `pr` |
| 更大范围找问题 | `audit` |
| 纯安全 | `vuln-check` |

## 12. 本域明确不做

- 不开启额外 MCP 能力。
- 不新建 perf CI job；阈值门等基线稳定后再谈。
- 不引入第三方 APM 或上报。
- 已实现：启动产物解析、帧率统计；未实现：应用内帧率采样器、内存采集、CPU 流程化记录。
