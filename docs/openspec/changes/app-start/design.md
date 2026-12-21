# 设计：应用启动

## 1. 启动节点与基线

方法不在本文重复，见 `performance-measurement` 域：`flutter run -d <device> --profile --trace-startup`，产物 `build/start_up_info.json`，用 `dart run tool/perf_report.dart` 读成一行。要一次拿到节点表里的多个点，用探针：

```powershell
cd app
python tool/startup_probe.py --samples 5
# docs/assets/performance/startup-report.html  给人看：横轴、每段名称与毫秒
# docs/assets/performance/startup.md          给 diff 看：同一张表
# docs/assets/performance/startup-latest.json 给脚本看：原始样本与中位
```

探针会启动 profile 构建、按 20 ms 轮询窗口可见、杀干净进程；节点 2 无标记、节点 11 精度等于轮询间隔，报告里会注明。

### 1.1 节点表（11 个）

| 序号 | 节点 | 对应事件/标记 | 说明 |
|---|---|---|---|
| 1 | **进程创建** | 进程启动（Windows：exe 映像开始加载） | 操作系统分配进程资源 |
| 2 | DLL 加载完成 | Runner 依赖就绪（Windows：`flutter_windows.dll` 等） | 引擎库加载完成；其它平台对应各自的引擎库 |
| 3 | **引擎入口** | `FlutterEngineMainEnter`（Windows） | **`--trace-startup` 的 0 点**，对应 `engineEnterTimestampMicros` |
| 4 | Dart VM 启动 | 引擎初始化 | Dart 运行时就绪 |
| 5 | Isolate 创建 | Dart Isolate 启动 | 执行 `main()` 前的最后准备 |
| 6 | **框架初始化完成** | `Framework initialization` | 对应 `timeToFrameworkInitMicros` 终点；此后进入业务代码区间 |
| 7 | `main()` 执行 | Dart 入口 | `runApp()` 在这里被调用 |
| 8 | 预热帧 | warm-up frame | 框架在 vsync 前提前走一遍 build/layout/paint |
| 9 | **首帧构建完成** | `Widgets built first useful frame` | 对应 `timeToFirstFrameMicros` 终点；此时只产出**图层树（Layer Tree）**，没有任何实际绘制 |
| 10 | **首帧光栅化完成** | `Rasterized first useful frame` | 对应 `timeToFirstFrameRasterizedMicros` 终点；GPU 画完了，但结果还在 GPU 缓冲里，**屏幕尚未显示** |
| 11 | **窗口显示** | Runner `Show()`（Windows） | 用户真正看见第一帧；Flutter 3.13+ 默认等首帧光栅化后再显示窗口，避免白屏 |

三个时刻必须分开说：

- 节点 9：只有图层树，**零实际绘制**；
- 节点 10：GPU 画完，**还在缓冲区**；
- 节点 11：**用户看见**。实测 10 → 11 ≈ 0（≤5 ms，轮询精度内），与「Flutter 3.13+ 等首帧光栅化后再显示窗口」一致。

节点 1、2、11 是 Windows 形态；Android 对应进程创建 → Activity 启动 → SurfaceFlinger 合成上屏，iOS 对应 `UIApplicationMain` → CA transaction 提交，Web 对应 canvas 首帧，鸿蒙对应窗口上屏。其余节点是引擎内部的通用阶段。

### 1.2 基线快照（5 样本中位）

| 项 | 值 |
|---|---|
| 日期 | 2026-12-19 19:33 |
| 平台 | Windows 桌面（x64） |
| 构建 | profile · Flutter 3.50.1 |
| 样本 | 5 次连续热启动（每次新进程） |
| 产物 | `docs/assets/performance/startup-report.html`、`startup.md`、`startup-latest.json` |

| 段 | 中位 | 数据来源 |
|---|---|---|
| 进程创建 → 引擎入口 | 109.1 ms | `GetProcessTimes` + 日志反推锚点 |
| 引擎入口 → `main()` | 37.2 ms | `timeToFrameworkInitMicros` |
| `main()` → 首帧构建 | 233.2 ms | 日志与 trace 对齐 |
| 首帧构建 → 光栅化 | 231.1 ms | `rasterized − built` |
| 光栅化 → 窗口显示 | ≈0（≤5 ms） | `EnumWindows` 轮询 |
| **进程创建 → 窗口显示（总计）** | **626.1 ms** | 两端点相减 |
| `main()` → 两次 await 结束 | 230.8 ms | 日志 |
| `main()` → 外观就绪 | 257.0 ms | 日志 |

> 注：`docs/assets/performance/` 只保留最新一次运行，每次测量都会覆盖（可能出现单样本，报告里会写样本数）。上表是 2026-12-19 19:33 的 5 样本快照，之后的重采属于同条件复测，差 3% 左右属机器噪声，不重写历史数字。

**启动预算：进程创建 → 窗口显示 ≤ 700 ms（按 5 样本中位判）。** 本机近期单样本在 605–845 ms 波动（机器负载会把它推高），轻载时 5 样本中位 629–665 ms，繁忙时可到 763 ms；预算由 `app/tool/tests/test_startup_baseline.py` 守着——它读仓库里最新的 `startup-latest.json`，中位超 700 ms 或样本少于 3 次都会失败，不重新测量（CI 机器不可比）。超了先关后台程序重跑，不要抬预算；单样本报告只配本机调试，不能当基线。调预算必须同步改本节，否则那条测试的文档检查会挂。

两个读数：

- **`main()` → 首帧构建的 233.2 ms 里，两个 `await` 占 230.8 ms（99%）**。瓶颈是窗口配置 + 液态玻璃初始化，不是 widget 树。
- **首帧构建 → 光栅化还有 231.1 ms**，在引擎与着色器侧，Dart 代码改不动；它解释了「首帧建好了，屏幕还是慢半拍」。

单次样本的极值：总计 608–648 ms；进程创建 → 引擎入口 107–146 ms。首样本曾出现 223 ms 的「进程创建 → 引擎入口」（首次加载/杀软），样本保留、结论看中位。

### 1.3 旧数据为什么不作数

早期「P2→外观约 575 ms」「两个 await 中位 89 ms」来自 `app-logs`，那是 debug 构建的日志。按本域规则，debug 数字不能与 profile 混用，本文不再引用，只在 `docs/testing/` 保留原始记录。

### 1.4 分项实测：两个 await 与液态玻璃预热（2026-12-20）

在 `startupStarted` 与 `startupInitialized` 之间新增 `windowReady` / `liquidGlassReady` 两个日志点（保留），Windows 桌面实测：

| 项 | profile（5 样本中位） | release（5 次） |
|---|---|---|
| `configureDesktopWindow()` | 241.0 ms | ~240 ms（对照批次 228 ms，机器波动） |
| `initializeLiquidGlass()` | 2.1 ms（`auto`）→ 3.4 ms（`always`） | 1.95 ms（`auto`）→ 3.0 ms（`always`） |
| 两个 await 合计 | 串行 243.0 ms；`Future.wait` 并行 236.3 ms（−6.7 ms） | — |

结论：

- `main()` 的 243 ms 几乎全在 `configureDesktopWindow()`（~241 ms，内部是 `waitUntilReadyToShow` 的一串平台通道调用）；`initializeLiquidGlass()` 只有 2~3 ms。把两个 await 改成并行只省 6.7 ms（噪声量级），**不采纳**。
- `initializeLiquidGlass()` 的 await 只有 2~3 ms，这只是加载资源的时间，**不代表着色器已经编译好**；真正的编译开销和输入卡顿排查见 §1.5。

### 1.5 液态玻璃首用卡顿：从「启动后点不了」到升级库（2026-12-20）

按发生顺序记录，方便后人别再走一遍弯路。

1. **现象**：PR #11 给 Windows 打开 `GlassWarmUpMode.always`（强制预热 premium）后，用户报告启动后几秒点不了任何东西；此前只量到 `initializeLiquidGlass()` 的 await 2~3 ms，据此判断「无害」是错的——那只量了加载，没量真正编译和输入响应。
2. **加探针定位**：帧耗时（`SchedulerBinding.addTimingsCallback`，记录 build/raster ≥16 ms 的帧）、事件循环（50 ms 定时器漂移 >100 ms）、全局指针（`pointerRouter` 记录 `PointerDownEvent`）。
   - release + `always`：只有首帧一帧慢帧（raster 155~255 ms），之后 8 秒内无 >16 ms 帧；定时器无 >100 ms 漂移；窗口出现后真实鼠标点击 ~35 ms 到达 `pointerDown`。启动本身不卡。
   - debug + `always`：**首帧光栅化 9.2~9.8 s**（`build=0 raster≈9.6s`），`auto` 首帧 ~330 ms。Windows 要等首帧光栅化完才显示窗口，所以表现为「启动后几秒点不了」。
3. **第一次处理（不彻底）**：Windows 把 `initializeLiquidGlass()` 从 `runApp` 前挪到首帧之后（`main.dart` 的 `addPostFrameCallback`）。debug 首帧降到 33~51 ms、窗口 ~1.2 s 出现、点击 ~35 ms 到达。但冷进程跑集成测试「启动后立即点击导航」时，10 秒内菜单仍出不来：玻璃渲染用例首次 `toImage` 要 12.2~14.1 s，第二次只要 8 ms；profile 复测同样 ~13.1 s，不是 debug JIT 问题。说明**只是把阻塞从首帧挪到了「首次真正画 premium 玻璃」**。
4. **对照**：把 `LiquidSurface` 降到 standard（`LightweightLiquidGlass`）首次渲染 `toImage` 只要 25 ms（`pumpAndSettle` 498 ms，总 ~0.5 s）。问题锁定为 premium 多通道着色器在 Windows 上的首次编译。
5. **查上游与库**：
   - `flutter/flutter#193048`（2026-09-19，open，P2）：Windows Impeller 上 `FragmentProgram.fromAsset` 只完成资源解析就返回，真正编译/链接被排到窗口显示后，光栅线程无法出帧；触发条件是 shader 同时含 `sampler2D` 与 early return，在 ANGLE 上编译要数秒，issue 给的规避方式是改 single-exit。
   - `liquid_glass_widgets` 1.16.1 早于修复；changelog 记载 **1.17.4** 把 5 个 fragment shader 改成 single-exit，**1.30.0** 进一步压缩 geometry shader（Metal 产物 2.29 MB → 67 KB）并改为首次挂载懒编译 + 半透明 fallback。
   - 引擎侧持久化缓存：`flutter/flutter#193419`（Windows 给 ANGLE 注册 `EGL_ANDROID_blob_cache` 磁盘缓存，目录 `%LOCALAPPDATA%\公司名\产品名\flutter_program_cache`，warm 启动首帧 1.6 s → 0.17 s）仍 open、未合并（CLA 未签、有冲突、默认开还是 opt-in 有争议），配套的 #193066 也已关闭未合；Flutter 3.50.1 用不上。
6. **升级库**：`app/pubspec.yaml` 由 `liquid_glass_widgets: 1.16.1` 升到 `^1.31.0`（解析 1.31.0）。
   - debug 首次 premium `toImage` 从 12~14 s 降到 4.3~4.9 s；
   - 冷进程「启动后立即点击导航」用例：1.16.1 下 10 s 超时失败，1.31.0 下 `startup→menu 1427 ms`，连点设置、外观后立即跳到 `/settings/appearanceview`；
   - release 冷启动日志：`startupStarted → windowReady 252 ms → firstFrame 2 ms → liquidGlassReady 5 ms → appearanceLoaded`，启动不卡；但**进入 premium 界面首次渲染仍要 4 秒左右**（fallback 只在 `fromAsset` 未返回时兜底，Windows 上 `fromAsset` 返回很快，真正编译在其之后，所以兜不住）。
   - 1.31.0 更新日志：`GlassWarmUpMode` 的 `auto` 在 Web/Windows/Linux 跳过 premium 预加载；Windows/Linux 默认档位是 standard。
7. **当前结论与落地**：
   - 预热策略改回平台判断：Android/iOS/macOS 在支持 shader filter 时 `always`，Windows/Linux 保持 `auto`（不再强制预热 premium）；`initializeLiquidGlass()` 在 Windows 仍放首帧后执行，非 Windows 维持 `runApp` 前。见 `liquid_surface.dart`。
   - 新增外观设置「玻璃渲染」三档：`GlassRenderMode.auto`（默认，移动端 premium / 桌面 standard）、`premium`（最高）、`standard`（标准）；存于 `AppSettings`，随 `settingsProvider` 在存储恢复后生效；`LiquidSurface` 和主页展示页都跟随该档位（`glassQualityProvider` / `liquidGlassQuality`）。
   - Windows 默认（auto）走 standard，首次渲染不卡；用户主动选「最高」时接受首次 premium 编译的几秒。彻底消除要等 `#193048` / `#193419` 落地后升级引擎。
   - 冷进程集成测试在 `app/integration_test/liquid_glass_windows_test.dart`：第一个用例必须放启动点击（premium 着色器一旦在本进程编译过，后续用例就测不到冷卡顿）。


## 2. 慢在哪

5 样本中位的顺序：

```
引擎入口 37 ms → main() 231 ms（两个 await）
→ runApp → 首帧构建 233 ms（节点 9，只有图层树）→ 光栅化 +231 ms（节点 10，GPU 画完）→ 窗口显示 ≈0（节点 11）
```

`StorageGate` 仍然值得关注，但在这份中位里它不是主因：`appearanceLoaded` 在 257 ms，比首帧构建的 233 ms 晚约 24 ms，也就是存储门闩在首帧之后很快放行。存储四步（打开、迁移、清理、外观读取）在冷缓存下是否变慢，要等冷启动采样后再判断，不能沿用 debug 日志的结论。

两个仍然成立的可疑点：

- `migrateThemeFolders()` 看起来是**无条件执行**的目录扫描；没有「已完成」哨兵就会每次重扫。
- 外观偏好挂在 `jsonSqlStorageProvider` 上，颜色被迫等数据库；冷缓存时这一段会变长。

## 3. 目标与判定

先有冷启动中位，再定目标。下面是基于 5 样本热启动中位的**提议**，不是承诺：

| 指标 | 本次 | 提议目标 | 说明 |
|---|---|---|---|
| 进程创建 → 首帧构建 | 270.4 ms | ≤ 200 ms | 主要砍 `main()` 的 231 ms |
| 进程创建 → 首帧光栅化 | 501.5 ms | ≤ 450 ms | 光栅化段只能靠减少首帧内容/着色器预热，需另测 |
| 光栅化 → 窗口显示 | ≈0（≤5 ms） | ≤10 ms | 保持现状即可 |
| `main()` → `appearanceLoaded` | 257.0 ms | 不劣化 | 冷缓存下单独看 |
| **进程创建 → 窗口显示** | **626.1 ms** | 先不设 | 冷启动数据回来再说 |

## 4. 候选改动（按本次样本重排）

### 4.1 `main()` 两个 `await` 收敛（本次样本里收益最大）

`configureDesktopWindow()` 现在 `await` 了 `waitUntilReadyToShow`，占了 241 ms 的绝大部分（见 §1.4）；`initializeLiquidGlass()` 只有 2~3 ms，Windows 已放首帧后执行（见 §1.5）。把前者移到 `runApp` 之后（窗口无需在首帧前完成 show），预计能拿回 231 ms 的大头。

### 4.2 外观偏好与存储解耦

外观只决定颜色与字体，不需要等数据库：

- 首帧用默认调色板直接渲染，`appearanceLoaded` 后应用（改动最小，推荐）；
- 或把外观偏好镜像到各平台轻量存储（如 `SharedPreferences`），首帧前同步读取，数据库就绪后对齐。

本次样本里存储门闩没挡住首帧，所以这一项的收益要等冷缓存数据确认，排序下调。

### 4.3 迁移加哨兵、过期清理延后

- `migrateLegacyPreferences` / `migrateThemeFolders` 完成后写版本哨兵，命中即跳过；
- `deleteExpired()` 移到首帧之后。

### 4.4 存储/文案就绪的呈现

`StorageGate`、`L10nGate` 已并入 `root-gate` 的启动管线（`/gate`），等待期由插画壳承担，不再有整屏转圈或空白。本条只保留验收口径：从壳出现到内容出现之间，不出现白屏、转圈或第二次跳变。

### 4.5 光栅化段（新增，需实测）

283.5 ms 的 `built → rasterized` 不在 Dart 里。候选：减少首帧的模糊/阴影层数、确认 Impeller 首帧着色器编译是否落在关键路径。**先测再改**，不要凭感觉删视觉。已知 premium 玻璃首次编译的排查见 §1.5；wide 首帧本身不含玻璃，那个问题发生在进入玻璃页面时，不在启动节点里。

### 4.6 首帧后逐帧留痕（测量能力，不是优化）

回答「首帧之后屏幕还在不在变」：白屏、闪烁、渐显、内容分批出现，启动节点表都看不出来。

做法：`main.dart` 在 `OASX_FRAME_TRACE=true` 时给整棵树套一层 `RepaintBoundary`，首帧的 post-frame 回调开始，每次渲染抓一帧**原始 RGBA**（应用进程里不编码 PNG），抓满 2 秒；静态界面不会自己再出帧，所以每抓一张就 `scheduleFrame()` 保持出帧，并且把下一帧先排上，让渲染与 GPU 回读重叠。抓帧走的是 Flutter 自己的图层，不读屏幕像素，因此窗口压在最底层、被别的窗口盖住也抓得到。

| 产物 | 内容 | 入库 |
|---|---|---|
| `app/build/frame-trace/latest/frame-*.rgba` | 每帧原始 RGBA，报告生成时转成同名 PNG 后删除 | 否（`**/build/` 已忽略） |
| `frames.jsonl` | 每帧一行：序号、文件名、尺寸、vsync 偏移、墙钟、回读耗时、字节数 | 否 |
| `run.json` | 抓到帧数、期间渲染帧数、未抓到数、分辨率、缩放、格式、起止时间 | 否 |
| `diff/diff-*.png` | 仅在相邻帧被判为「变了」时生成 | 否 |
| `changes.jsonl` | 变化清单：帧号、距首帧、变化像素、占比、平均差、包围盒 | 否 |
| `summary.json` | 帧数/未抓到/阈值/单帧回读/窗口尺寸/启动中位 + 变化数组 | 是（`docs/assets/performance/frame-trace.json`） |
| `report.html` | 时间轴 + 缩略图 + 变化表；图像只放链接，不内嵌（HTML 保持十几 KB） | 是（`docs/assets/performance/frame-trace.html`） |

差分判据（`app/lib/dev/frame_diff.dart`，唯一来源）：单通道差 > 8 记为变化像素；变化像素占比 > 0.05% 记为这一帧变了；同时给出变化区域包围盒与平均差。差分图用灰底 + 差异放大 + 青色包围盒。

代价与口径：

- 每帧一次 GPU 回读（本机中位 15.7 ms），抓帧期间帧率低于正常渲染；回读没结束就到的帧直接放弃并计入「未抓到」，**不补抓、不伪造时间戳**。报告写「抓到 / 渲染」两个数，不假装 60 fps。
- PNG 编码、差分、报告全部在工具进程里跑（`dart run tool/frame_trace_report.dart`），不在应用进程里做；48 帧约 5 s。
- 抓帧在首帧之后才开始，**同一次运行的启动计时不受影响**，不需要另跑一次。
- 报告给两种读者：`summary.json` / `changes.jsonl` 给 agent（不需要打开图片），`report.html` 给人。

本次实测（2026-12-19 21:09，profile，5 样本，窗口外框 1200×800、渲染面 1184×791，缩放 1.0×）：2 s 抓到 53 帧、期间渲染 63 帧（≈27 / ≈32 fps），单帧回读中位约 15 ms；两处变化——447 ms 一次全屏 79.0%，1097 ms 一块 30×30 的小控件 0.09%，其余帧静止、零假阳性。同机不同时段抓到的帧数在 34–53 之间波动（机器负载影响回读速度），报告里「抓到 / 渲染」两个数如实分开写。渲染面比窗口外框小一圈，是自绘标题栏与系统边框占掉的 16×9；抓帧抓的是客户区，也就是 Flutter 真正画出来的那一块。60 fps 做不到：每帧 GPU 回读是硬成本，要更多帧只能调小 `OASX_FRAME_TRACE_SCALE`。

启动报告（`startup-report.html`）在节点图**下面**单列一段「首帧之后」：抓到 / 渲染帧数、时段轴、变化时刻的红线，不与启动节点挤在同一行；`startup.md` 同步这一段。没开抓帧时这一段不出现，报告里不留空壳。

### 5. 首帧依赖清单

| 项 | 首帧前必须？ | 理由 |
|---|---|---|
| `WidgetsFlutterBinding.ensureInitialized()` | 是 | 框架前置 |
| 窗口尺寸/居中/标题栏样式 | 是（但不含 `show()`/`focus()`） | 首帧就按最终尺寸绘制，避免跳变 |
| 窗口位置/大小记录读取（Windows） | 否（在存储就绪后、窗口可见前应用） | 走 store 门面的 KV 记录；实测存储阶段 11–18 ms，早于首帧光栅化完成，窗口显示前写好边界；规则见 §10 |
| 默认调色板与字体 | 是 | 首帧的底色 |
| 液态玻璃初始化 | 否，可延后 | 首批玻璃控件出现前完成即可 |
| 外观偏好读取 | 否 | 首帧用默认值，就绪后切换 |
| 存储打开与迁移 | 否 | 内容区就绪后再填充 |
| 语言包加载 | 取决于 `L10nGate`：若首帧文案依赖它，则必须 | 当前 `L10nGate` 在树内，需确认是否阻塞 |

## 6. 对照 dsh-Go 的做法

`D:\Project\dsh-Go\docs\design\runtime-cold-start.md` 的写法值得照搬：

| 他们的做法 | 我们采纳的形态 |
|---|---|
| 开头一张「结论表」：慢在哪、其余多少、做了什么、什么没用 | 本文 §1 的两个读数 + §2 的顺序图 |
| 阶段表写清「起点 → 终点 + 数据来源」 | 本文 §1 的基线表，每行标字段名 |
| warm / cold 两种冷，分组各 3–5 次取中位 | 我们目前只有热启动单样本，冷启动要 `drop_caches` 等价条件，任务里补 |
| 端到端表 + 引擎单表分开（点图标→列表 vs 引擎→就绪） | 我们对应「P0→可交互」与「P1→首帧」两张表 |
| 每个优化都带 A/B 数字，试过不采纳的也列出来 | §4 的候选改动要补「测了没用」的结论，别只写成功的 |
| 明说数字是快照，附日期、设备、样本数 | 本文 §1 的快照头 |

差异：他们是 Android 单端 + proot 运行时，启动大头在引擎侧；我们六端、桌面还有窗口与着色器，所以多出「光栅化」一段。他们用原生 `StartupTimeline.kt` 往诊断包写一行 `[dsh-app] startup: app … ms, prepare … ms, dsh … ms`；我们用 `--trace-startup` + Dart 日志，不需要原生代码。

## 7. 代码质量管理体系

- **格式与静态检查**：`cd app && dart format --output=none --set-exit-if-changed lib/main.dart lib/ui/skeleton/gate/storage_gate.dart`；`cd app && flutter analyze`。
- **单测守卫**：首帧依赖清单写成测试——`testWidgets` 断言「外观未加载时首帧可以渲染且无异常」；`StorageGate` 的 loading/error 两分支各有测试，避免把延后项写成永久转圈。
- **架构守卫**：`app/test/arch` 增加规则：`main.dart` 中每个 `await` 必须在登记清单里，清单外的 `await` 使测试失败。
- **CI 挂载**：`flutter analyze` + `flutter test` + `python -m unittest discover -s tool/tests -p "test_*.py"`。性能数字不在 CI 重测，但仓库里那份最新启动报告有预算守卫（≤ 700 ms），跑慢了提交不进去。
- **验证矩阵**：六个平台（Android、iOS、Linux、macOS、Web、Windows）各至少一次；速度用 profile，Web 用浏览器 Performance；鸿蒙同流程后续补。

## 8. 风险

| 风险 | 处理 |
|---|---|
| 单样本被当成结论 | 所有目标标注「待 5 次中位」，低于 5 次不进基线表 |
| 外观切换可见闪烁 | 首帧用与默认主题一致的底色；切换只改强调色，不改背景 |
| 延后项失败导致内容区永久空白 | 失败时显示既有错误与重试入口（`_StorageFailed`），不新增静默分支 |
| 迁移哨兵写错导致漏迁移 | 哨兵带版本号，版本变更即重跑；迁移本身保持幂等 |
| 把「首帧」和「可交互」混为一谈 | 两个指标分开记录，报告里分别给数 |
| 光栅化段归因错误 | 先测（§4.5），拿不到证据不动视觉 |

## 9. 回滚

所有改动都是「挪动时机」而非改语义；回滚方式是恢复 `await` 与迁回 `deleteExpired()` 位置，无数据迁移。

## 10. 窗口位置与大小的启动恢复（Windows）

只处理启动侧的读取、校验与恢复；退出时如何捕获与保存归 [app-shutdown](../app-shutdown/design.md) 第 8 节。现状是 `main()` 在首帧前 `await configureDesktopWindow()`（`platform/desktop/desktop_host.dart`），Windows 固定 `1200×800`、`center: true`、隐藏原生标题栏；本次把初始边界改为来自窗口记录，默认值保留为回退。

### 10.1 记录内容与归属

- 记录保存普通窗口的位置与大小（`x`、`y`、`width`、`height`）、版本号和 `maximized` 标记，坐标口径与 `window_manager` 的窗口边界一致。
- 最大化时保存的是最大化前的普通边界与 `maximized: true`，不保存最大化的全屏矩形；最小化与全屏状态不保存也不恢复。
- 记录的键、版本与 JSON 格式归窗口域，经 store 门面的 KV（`StructuredStore` 的 `kv` 表，例如键 `window.bounds`、`domain=window`）读写，不把窗口业务字段混入 `store/` 通用层。
- 读取发生在根门 `runStorageStage` 通过 `storageReadyProvider` 之后：2026-12-21 Windows profile 实测 5 次，存储阶段（数据库打开/迁移/清理）中位约 14 ms（11–18 ms），结束时首帧构建刚过去约 15 ms，而窗口显示要等首帧光栅化（基线约 +230 ms），因此在窗口可见前应用边界。
- 读取不到、损坏、缺字段或版本不匹配按「无记录」处理；只记日志，不把读取失败当作启动失败。旧记录缺少 `maximized` 字段时按未最大化兼容。
- 最大化标记在启动时不作为独立分支写盘：`restoreSavedWindowBounds` 在设置校验后的普通边界后调用 `host.maximize()`；最小化与全屏不恢复。

### 10.2 启动顺序

首帧前窗口配置保持默认 `1200×800` 居中，不把数据库打开或迁移加到 `configureDesktopWindow()` 前面。根门存储阶段完成（`storageReadyProvider`）后立即从 store 的 KV 读取窗口记录：有有效记录就按记录边界 `setBounds`，记录带 `maximized` 时随后 `maximize()`；此时首帧已构建但窗口尚未光栅化完成、尚未显示，用户看到的第一眼就是记录边界。无记录或读取失败保持默认边界。读取失败或解析失败记录原因，不阻塞后续路由判定与首帧光栅化。不能在 `show()`/`focus()` 上增加等待。

`window_manager.maximize()` 在 Windows 上通过 `WM_SYSCOMMAND` 异步最大化，窗口尚未可见时 runner 后续的 `Show()` 可能把它重置为普通状态；因此 `DesktopHost.maximize()` 在 `isVisible()` 为假时先挂起，待窗口可见后（聚焦回调或短轮询）再最大化，恢复逻辑不直接依赖 `show()` 等待。

### 10.3 有效性校验

恢复前按当前显示器工作区和窗口最小尺寸校验记录，校验只影响本次启动的应用结果，不改写记录文件：

- 宽高非正或小于最小尺寸：整条记录按无效，走默认边界。
- 位置使窗口与所有显示器工作区都不相交，或标题栏无法点到：把窗口移入最近的可见工作区。
- 窗口尺寸大于所在工作区：收缩到工作区大小，保证标题栏可见。

显示器变化、不同分辨率或 DPI 下，校验都以本次启动时的实际工作区为准；不假设记录来自同一块屏幕。

### 10.4 平台边界与验证

- 仅 Windows：只有 `usesCustomWindowChrome` 为真的平台走自绘标题栏和 `configureDesktopWindow()`；其他桌面与移动、Web 平台不读取也不应用窗口记录，初始配置保持现状。
- 起点实测依据（2026-12-21，Windows profile，现有 `oasx.sqlite` 32 KB）：`storageReadyProvider` 5 次为 14.4 / 12.3 / 10.9 / 17.8 / 17.4 ms，其中迁移部分 2.4 / 3.3 / 1.7 / 3.8 / 3.5 ms；新建空库首次打开 12–17 ms（首次样本 61 ms），重开 2–4 ms。存储阶段相对首帧光栅化（约 230 ms）很短，足以在窗口显示前完成 KV 读取与应用。
- 单元测试覆盖：有效记录解码、损坏/缺字段/版本不符回退默认、越界修正、无记录默认、非 Windows 不读取、最大化标记恢复。
- Windows 实机覆盖：正常重启恢复、最大化退出后重启恢复最大化、首次启动、改分辨率或拔掉副屏后恢复；结果记入 `docs/testing/`。
