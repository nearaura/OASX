# OAS 手机端（OnmyojiAutoScript-Android）架构分析

> 调研对象：`https://github.com/Jacklove331-source/OnmyojiAutoScript-Android`，本地副本 `D:/Project/OnmyojiAutoScript-Android`（浅克隆 depth=50，2026-12-01）。
> 目的：为「以后可能让 OASX 直接在手机上跑 OAS 后端」这个远期需求，先摸清别人怎么做的、代价在哪、**现在**该在 OASX 里留什么口子。
> 本文只做架构与成本分析。没有运行 APK，没有和上游 OAS 逐行 diff，相关结论标注了依据与局限（见 §10）。

## 0. 一句话结论

这不是「把 OAS 打包进手机」，而是**把 OAS 的手机端重写了一遍**：借了 `tasks/` 和素材，把设备层、OCR、配置读写、HTTP 服务全部换掉，再用 Chaquopy 把 CPython 塞进 APK，用 Shizuku 造一块后台虚拟屏把游戏跑在上面。

对 OASX 的含义有三条：

1. **真正需要兼容的是协议和配置模型，不是实现。** 它的 HTTP 面就是照着 OASX 客户端写的（`/script_menu`、`/<script>/<task>/args`、`PUT .../value`、`/ws/<config>`），但是个**子集 + 设备扩展**。正因为是子集，旧 OASX 界面在新 UI 落地时被绕过而非复用。
2. **它的成本大头在设备层和上游同步，不在打包。** `module/` 只剩 96 个 py 文件、设备层整体重写、4 条并行显示通道，且每次 OAS 上游改动都要靠 26 MB 的补丁包手工搬。
3. **OASX 现在只需要花很小的代价留三个口子**（endpoint 抽象、能力探测、设备端点命名空间），不需要提前实现任何东西。见 §8。

## 1. 仓库事实

| 项 | 数值 | 依据 |
|---|---|---|
| 受版本控制文件 | 3 994 个（不含 `.git`） | 本地统计 |
| Python | 573 个 `.py` | 同上 |
| 任务 | `tasks/` 69 个目录，其中 **63 个含 `script_task.py`** | 同上 |
| 内核 `module/` | 96 个 `.py` | 同上 |
| Flutter | `mobile/lib` 100 个 `.dart` | 同上 |
| 原生 | Kotlin 14 + Java 3 | `mobile/android/app/src/main/{kotlin,java}` |
| 图片资源 | 2 702 个 `.png`（任务图标/素材） | 同上 |
| APK（公开版） | 156 732 730 B ≈ 149 MiB，arm64-v8a / x86_64 | `datapack/manifest.json` |
| 热更补丁 | 26 527 026 B，3 578 个文件 | 同上 |
| Python 运行时 | CPython **3.10**，Chaquopy 16.1 | `app/build.gradle` |
| 平台 | minSdk 24、compile/targetSdk 36、NDK 27.0.12077973 | 同上 |
| 本地端口 | **22267** | `MainActivity.kt`、`lib/ui/api.dart` |

对照 OASX：客户端默认 `127.0.0.1:22288`（`app/lib/api/api_client.dart:56`）。**端口不一致**，说明手机端是独立约定的，不是照抄。

## 2. 运行时：五层

```text
Flutter (lib/ui/*, 新和风界面)
   │ HTTP 127.0.0.1:22267 / WS ws://…/ws/<config>
   ▼
oas_mobile/server.py  —— stdlib BaseHTTPRequestHandler + 手写 WebSocket（oas_mobile/ws.py）
   │ 进程内直接函数调用（不跨进程）
   ▼
oas_mobile/scheduler.py → task_runner.py  —— 单任务线程 + 协作式取消/暂停（runtime.checkpoint）
   │
   ├── tasks/**（63 个真实 OAS 任务，几乎原样）
   ├── module/**（裁剪后的内核：config / atom / ocr / base）
   └── oas_mobile/bridge.py —— Python 调 Kotlin 的唯一门面
   ▼
Chaquopy 内嵌 CPython 3.10（进程 = App 进程）
   ▼
Kotlin：ShizukuShell / ScreenStream / HiddenDisplay / VdHost / OcrBridge / OnnxBridge
   ▼
Shizuku user-service（shell uid）→ 虚拟屏 + 截图 + 注入
```

启动链路（`MainActivity.kt:99` → `OasForegroundService`）：

1. `MainActivity.onCreate` 起 `OasForegroundService`（`foregroundServiceType=dataSync` + 常驻通知 + 任务期间持唤醒锁）。
2. Service 内 `Python.start(AndroidPlatform)`，再 `oas_mobile.server.start(22267)`。
3. Python 起来后 `prepare_workspace()` 把 cwd 切到 `filesDir/oas`，建 `config/ log/ screenshot/`。
4. Flutter 冷启动后立刻请求会吃 connection refused，所以客户端自带 6 次重试（`lib/ui/api.dart:76`），注释写明「Python 服务要 10–20 秒才起得来」。

**这条链路的关键取舍**：Python 活在前台服务里而不是 Activity 里，关界面不停；端口固定在本机回环，不对外开放。也就是说「端上后端」在形态上就是一个本地 HTTP 服务——和现在 OASX 连 PC 上 OAS 的形态**完全同构**，只是 host 从 LAN IP 变成 127.0.0.1。

## 3. 设备层：没有 adb、没有 root 怎么干活

`module/device/device.py` 被整体重写（文件头写明「OAS 设备层的 Android 重实现」），但**保留全部同名方法**，让 63 个任务一行不改。桌面端独有的东西（minitouch、scrcpy、窗口消息点击、录像）一律 no-op。

| 上游 OAS 桌面路径 | 手机端替换 | 备注 |
|---|---|---|
| `adb screencap` | Shizuku 执行 `screencap -p -d <display> <path>`，**落盘再读文件** | 直接读 stdout 会卡死：单帧 4 MB+ 走 Shizuku 管道时整条 HTTP 桥假死（`bridge.py:257`） |
| 实时取帧 | shell 侧 Binder user-service（`RemoteFrameService` / `ScreenStream`）持续压 JPEG | 虚拟屏 owner 是 shell 进程，App 切后台不停出帧 |
| `input tap/swipe` | `ShizukuShell.tap/swipe` 或 Binder `injectTap/injectSwipe` | 只往指定 display 发，绝不发主屏 |
| 应用启停 | `pidof` / `monkey` / `am force-stop` 走 Shizuku | |
| 显示器 | 4 条通道并存：VDM overlay、MediaProjection 隐藏屏、`app_process` 无头宿主（VdHost）、Binder 帧流 | 见下 |
| OCR（onnxruntime + PP-OCR） | **ML Kit 中文识别**（bundled），Kotlin `OcrBridge`，Python 侧 `ppocronnx.predict_system` 只保留两个方法签名 | `ppocronnx/predict_system.py:1` 明说「手机上没有 onnxruntime」 |
| 百鬼夜行检测（oashya） | 原生 ONNX Runtime 1.23.2，`OnnxBridge.infer`，Python 只做预处理与后处理 | 有 `selftest.run_detector()` 和参考张量做数值对账 |
| 模板匹配 | `cv2.matchTemplate` 多尺度 0.8–1.25，帧先降到 540 宽再匹配 | 注释实测：主屏原图直接匹配要几分钟 |

坐标约定：**素材按 1280×720 制作，虚拟屏也建 1280×720**，坐标直接透传。原生帧是 1600×900 时会按 `720/native_h` 反算归一坐标（`device.py:41` 附近）。

四条显示通道的现实（这是复杂度来源，也是最容易踩坑的地方）：

- **VDM overlay**：`VirtualDeviceManager` 建屏，主屏能看见小窗；Android 14+ 带 `FLAG_PRIVATE`，`screencap -d` 返回空字节。
- **MediaProjection 隐藏屏**：主屏完全看不见，但 `screencap` 同样无效，只能用自家 `ImageReader` 抓；Android 14+ 必须先有 `mediaProjection` 类型前台服务，否则 `start()` 抛 `SecurityException`；默认关闭（避免每次启动弹授权框）。
- **VdHost（`app_process`）**：owner 是 shell，App 切后台不受影响。
- **Binder 帧流**：MAA-Meow 方案，App ↔ shell user-service 走 Binder 传帧，因为 App 与 shell 进程之间不能走 abstract socket。

代码里到处是「这条失败退回那条」的分支（`display_ensure_app`、`capture_display_png`、`display_screenshot`），**这是长期维护成本的主要来源**，也是被 Android 版本反复打断的地方（注释里记着 Android 16 / OriginOS 的真机修复）。

## 4. 内核被改了多少

| 部分 | 状态 |
|---|---|
| `tasks/**` | 基本原样（63 个任务），少量适配：`tasks/Restart/login.py` 把登录改成手机链路；`Chess` 里留了 uiautomator2 死分支 |
| `module/config/**` | 保留，含 `argument/args.json`、`i18n/zh-CN.json`——**OASX 的参数页契约就来自这里** |
| `module/atom/**` | 保留（click / image / ocr / swipe 等） |
| `module/ocr/**` | 改成 `ppocronnx` 薄封装，走 ML Kit |
| `module/device/**` | **整体重写**，只导出 `Device` |
| `module/server/**` | 只剩 `i18n.py` / `setting.py`，上游那套 Web 服务没有保留 |
| 服务端 | **重写**：stdlib `BaseHTTPRequestHandler` + 手写 WS 帧解析，无 pywebio / tornado / aiohttp 依赖（aiohttp 只作可选备用实现） |
| `pydantic` / `PIL` | **就地 vendor 纯 Python 版**（`python/pydantic`、`python/PIL`），因为 Chaquopy 装不上原生依赖 |
| `deploy/**` | 残留（Dockerfile、`oas-gui.bat`、requirements），手机端**不使用 `config/deploy.yaml`** |
| `pydantic_impl.py`、`winerror.py` | 兼容垫片 |

结论：**内核被裁到能跑任务的最小面**。`module/` 96 个 py 对上游是大幅删减；`server` 层等于另写一份。这也解释了为什么它有底气不用 OASX 的旧界面——它本来就没实现 OASX 依赖的全部服务端端点（§5）。

## 5. 协议面：OASX 契约 vs 手机端实现

OASX 客户端实际调用的端点（`app/lib/api/api_client.dart`）与手机端实现的对照：

| OASX 调用 | 手机端 | 说明 |
|---|---|---|
| `GET /test` | ✅ | 返回 `success` |
| `GET /script_menu` | ✅ | 由 `module/config/argument` 现算 |
| `GET /home/home_menu` | ✅ | 硬编码 `{"Home": ["Scheduler","Update"]}` |
| `GET /config_list` | ✅ | |
| `GET /config_new_name` | ✅ | |
| `GET /<script>/<task>/args` | ✅ | 用 OAS 自己的 `Config` 模型生成，附带中文标签 |
| `PUT /<script>/<task>/<group>/<arg>/value` | ✅ | 写回 config json |
| `WS /ws/<script>` | ✅ | `start` / `stop` / `get_state` + 2 秒 tick |
| `GET /config_all` | ❌ | 新建配置模板列表 |
| `POST /config_copy` | ❌ | |
| `DELETE /config`、`PUT /config` | ❌ | 删除 / 重命名配置 |
| `GET /home/update_info`、`/home/execute_update` | ❌ | OAS 自更新 |
| `POST /home/kill_server`、`/home/notify_test` | ❌ | |
| `GET /home/export_diagnostic` | ❌ | 对应手机端自建 `/diag/*` |
| `PUT /home/chinese_translate`、`GET /home/additional_translate` | ⚠️ 桩 | 前者一律 `true`，后者返回空表 |

手机端**额外**加的端点（PC 版 OAS 不存在）：

- 设备：`/vd/{create,ensure,launch,move,tap,swipe,keyevent,release,screenshot,probe,host,frame}`、`/hidden`、`/shizuku/request`、`/target`
- 后台：`/background/{start,foreground}`、`/monitor/{start,stop,status,frame}`、`/pause`、`/resume`
- 调度：`/scheduler/{start,stop,status,queue,pin}`、`/task/{run,stop,status}`、`/config_tasks`、`/state`
- 运维：`/health`、`/ota/*`、`/diag/*`、`/guard/*`、`/log/{files,tail}`、`/frame/latest`、`/match`、`/assets*`
- 自检：`/selftest`、`/ocr_selftest`、`/match_self`、`/detector_selftest`、`/core_import`、`/task/audit`

**这就是最重要的一条架构观察**：手机端选择了「协议子集 + 设备扩展」，于是旧 UI 跑不起来，只能另写一套 `lib/ui/*`（`main.dart` 里 `kUseNewUi = true`，旧 `views/`、`controller/` 全部保留但不可达）。同一个仓库里两套 UI、两套 API 客户端（`lib/api/api_client.dart` 与 `lib/ui/api.dart`）并存——**这是债，不是设计**。

对 OASX 的直接启示：如果客户端对服务端端点的依赖是硬编码散落在页面里的，那么任何「换后端」都会退化成「换 UI」。现在 OASX 的调用点集中在 `api_client.dart` + 少量页面，还算可控，但先得把「哪些端点是必需的、哪些是可选的」写清楚。

## 6. 更新与分发

- 数据包热更：`datapack/oas-patch.zip` + `manifest.json`，运行时解到 `<workspace>/ota_overlay` 并挂到 `sys.path[0]`，原子切换 + 一键回滚（`ota_updater.py`）。
- 校验：SHA256 + zip-slip 防护 + 顶层目录白名单 `("tasks","module","oas_mobile")` + 解压体积上限 256 MB（防 zip 炸弹）。
- 双源：GitHub / GitCode，公开库免令牌；APK 自更新走同一 manifest 的 `apk` 段。
- 覆盖安装新 APK 时自动停用旧 overlay（避免新包跑旧代码）。
- 真实含义：**每次 OAS 上游变更，都要人工打成 3 578 个文件的补丁包发出去**。这是这个项目最重的长期负担。

## 7. 成本与风险（为什么该放到很后面）

| 风险 | 具体表现 |
|---|---|
| 构建不可复现 | `build.gradle` 里 `buildPython "D:/3D/YYS2/OnmyojiAutoScript-easy-install-1/toolkit/python.exe"` 是作者本机绝对路径；Chaquopy wheel 靠本地 `--find-links ../mobile-wheels*` 离线补 |
| 上游同步 | `module/` 裁到 96 文件、`tasks/` 63 个，任何上游改动都要手工判断「要不要搬、搬了会不会破设备层」 |
| 系统版本脆弱 | 虚拟屏 / 截屏 / 前台服务在 Android 12→16 每版都有新限制，注释里全是「实测 2026-11-22 又坏了」 |
| 依赖门槛 | 必须装并授权 Shizuku；Android 11+；64 位；电池策略要手动放宽 |
| 分发性 | 依赖 shell 权限 + 虚拟屏 + 自动点击，**不可能上 Google Play**，只能侧载 |
| 体积 | APK 149 MiB（模型 + Python + Flutter + 素材），补丁 25 MiB |
| 性能 | 注释里的实测：全 ROI OCR 单次 5–36 s（战斗中曾 36.6 s）；模板匹配 >8 s 会告警；因此只能低频抽检弹窗 |
| 调试 | 主要靠真机 + `adb logcat` 过滤 python.stderr；主机侧只能跑 16 个 python 测试 + 8 个 dart 测试 |
| 许可 | Chaquopy 对开源项目免费、闭源商用需授权（**待核实**当前条款）；本仓库 GPL-3.0，与 OASX 一致 |

一句话：这不是「多做一个平台」，而是**多养一条产品线**。

## 8. 对 OASX 的建议：现在只留三个口子，不动实现

目标不是提前做端上后端，而是让将来接进来时**不用重写 UI**。三件事都很小：

### 8.1 endpoint 抽象（成本：小，改 2 个文件）

现在 `ApiClient.address` 是字符串，`WebSocketService` 直接 `ws://${ApiClient().address}/ws/$name` 拼。建议在 `service/` 层引入一个 `OasEndpoint`（host / port / scheme / kind: `remote|localHosted|onDevice`），页面只持有它。

理由：端上后端的 host 是 `127.0.0.1:22267`，PC 是 `192.168.x.x:22288`，Windows 托管是本机进程——三者只差地址和生命周期，不该在 UI 层区分。

### 8.2 能力探测 + 降级（成本：小，新增一个 service）

`/test` 通过之后，再探测一次可选能力（`/health`、`/state`、`/vd/*` 是否存在），结果放进 `ServerCapabilities`，UI 按能力显示/隐藏入口。

理由：手机端这套扩展端点在 PC 版 OAS 上都是 404。**把「服务器一定有 PC 全套能力」写死，是将来最先挡路的东西**——比如 `killServer`、`execute_update`、`deploy.yaml` 校验（`server_runtime.dart` 强制要求 `config/deploy.yaml` + `deploy/installer.py`），在手机端全都不成立。

### 8.3 设备端点作为独立命名空间（成本：零，只是约定）

约定 `/vd/*`、`/monitor/*`、`/background/*`、`/scheduler/*`、`/task/*`、`/state` 属于「端上后端扩展」，PC 版 OAS 不实现；客户端只在 capability 为真时调用。将来手机端直接插进来即可复用。

### 8.4 一条硬约束：把契约写下来

`docs/architecture.md` §5 已经把 `contracts/` 列为「待建」。这次调研正好证明它必要：**现在没人说得清 OASX 到底依赖哪些端点、哪些是必需的**。建议用 openspec 起一份 `server-api` 能力规范，分 core / optional 两组，标注每个端点的调用点。写完这一份，「换后端」才是一个可评估的工程量，而不是重写 UI。

## 9. 如果将来真做，两条路线

| | A. 照抄 Chaquopy 内嵌 | B. 端上跑真 OAS（Termux/proot / adb over wireless） |
|---|---|---|
| 后端 | 改写版内核（设备层/OCR/服务端全换） | 原版 OAS，几乎不改 |
| 上游同步 | 手工搬补丁 | 直接拉上游 |
| 性能 | 好（原生 OCR/ONNX） | 差（adb 截图 + Python OCR），且需 adb 权限 |
| 后台 | 虚拟屏，主屏无感 | 依赖系统 / 需前台 |
| 门槛 | Shizuku | Termux + root/无线调试 |
| 工程量 | 大（设备层 + 协议 + UI） | 中（打包 + 权限 + 生命周期），但体验差 |
| 适用 | 产品化 | 自用 / 验证 |

不建议第三条路「手机只做前端 + PC 常开」——那正是 OASX 现在做的事，不构成新能力。

## 10. 未验证 / 局限

- 没有安装运行 APK，没有真机复现任何行为；所有运行时描述来自源码与注释。
- 没有克隆上游 OAS 做逐行 diff，「内核被裁减」的结论基于 `module/` 文件数与本仓库内的残留（`deploy/`、`module/server/`）。
- Chaquopy 许可条款、GitCode 镜像可用性未核实。
- 性能数字全部引自代码注释中的实测记录，非本次测量。
- 端口 22267 与 OASX 22288 的差异只做了事实记录，未确认是否有历史原因。

## 附：要读代码时的入口

| 想知道 | 看 |
|---|---|
| 服务端全部端点 | `mobile/android/app/src/main/python/oas_mobile/server.py`（`do_GET` / `do_PUT` / `do_POST`） |
| Python↔Kotlin 边界 | `oas_mobile/bridge.py` |
| 设备层怎么替换 | `module/device/device.py` 文件头 + `_ensure_display` / `_screenshot` |
| 任务怎么跑 | `oas_mobile/task_runner.py`、`scheduler.py` |
| 登录 | `oas_mobile/login.py`（OCR 判页面，不用 adb） |
| 热更 | `oas_mobile/ota_updater.py` 文件头 |
| 原生显示通道 | `ScreenStream.kt`、`HiddenDisplay.kt`、`VdHostDisplay.kt`、`RemoteFrameService.java` |
| 构建 | `mobile/android/app/build.gradle`（Chaquopy 段） |
| 主机侧测试 | `mobile/test/host/*.py`（16 个）、`mobile/test/*.dart`（8 个） |
