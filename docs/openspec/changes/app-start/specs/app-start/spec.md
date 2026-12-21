# App Start

## Purpose

定义 OASX 冷启动链路的阶段划分与首帧依赖约束，使「首帧什么时候出现」可被单独讨论和验证：首帧只等必要项，其余在首帧后补齐，且任何延后项都不阻塞界面。

## ADDED Requirements

### Requirement: 冷启动阶段定义

系统 SHALL 用 11 个节点描述一次启动（节点表见 `design.md` §1.1），其中至少 6 个为可测点：进程创建（P0）、引擎入口（P1）、Dart `main()`（P2）、首帧构建、首帧光栅化、窗口显示。可测点之间的时长 SHALL 由 `performance-measurement` 域的口径计算，本域不另立零点。

#### Scenario: 报告一次冷启动
- **WHEN** 描述一次冷启动的耗时
- **THEN** 每个可测点给出时长或 `unknown`，并标明哪一段是本次的主要开销

#### Scenario: 热启动
- **WHEN** 进程已存在、应用从后台回到前台
- **THEN** 不属于冷启动，不套用本阶段的判定与目标

### Requirement: 时刻必须分清

文档与报告 SHALL 区分三个时刻：首帧构建完成（只有图层树，未绘制）、首帧光栅化完成（GPU 画完，未上屏）、窗口显示（用户看见）。任何「首帧时间」MUST 标明属于哪一个。

#### Scenario: 报告首帧时间
- **WHEN** 报告给出「首帧 621 ms」
- **THEN** 同时注明这是光栅化完成，不是用户看见；用户看见需要窗口显示时刻，未测则写 `unknown`

#### Scenario: 窗口显示早于光栅化
- **WHEN** 窗口在首帧光栅化之前显示
- **THEN** 视为缺陷：用户会先看到空白或半成品

### Requirement: 首帧只等必要项

首帧渲染 MUST NOT 依赖以下任何一项完成：外观主题加载、存储迁移、非首屏资源、网络请求。这些项 SHALL 在首帧之后补齐。

#### Scenario: 外观主题尚未加载
- **WHEN** 首帧时外观主题仍在读取
- **THEN** 首帧使用默认调色板与字体渲染，主题就绪后再应用，不得等待主题读取完成

#### Scenario: 存储迁移耗时较长
- **WHEN** 启动时的迁移超过首帧预算
- **THEN** 首帧照常渲染，迁移在后台继续，迁移完成前所有读写走既有兼容路径

#### Scenario: 延后项失败
- **WHEN** 主题读取、迁移或资源加载抛错
- **THEN** 界面保持可交互，错误按既有日志约定记录，不得因此白屏或退出

### Requirement: 阻塞首帧的初始化必须显式

`main()` 中每个 `await` MUST 有明确理由说明它必须在首帧前完成；无法说明的 SHALL 移到首帧之后。

#### Scenario: 新增一个启动期 await
- **WHEN** 开发者往 `main()` 或首帧前的 provider 里加入新的 `await`
- **THEN** 代码注释写明它阻塞首帧的理由，并在冷启动文档的阶段表中登记

#### Scenario: 窗口配置
- **WHEN** 桌面窗口的初始尺寸、位置、居中与标题栏样式在首帧前设置
- **THEN** 初始边界使用启动时读取的窗口记录（见「启动恢复窗口位置与大小」），无有效记录时使用默认 1200×800 居中；允许等待「窗口可显示」的最小前置，但 MUST NOT 等待 `show()`/`focus()` 完成

### Requirement: 首帧可见性

桌面窗口 SHALL 在首帧渲染后变为可见，不得以透明或空白窗口先于内容出现。

#### Scenario: 首帧尚未渲染
- **WHEN** 应用进程已启动但首帧未完成
- **THEN** 窗口不提前显示空白内容；首帧完成后再显示

### Requirement: 启动恢复窗口位置、大小与最大化状态（Windows）

Windows 桌面启动时，窗口初始边界 SHALL 取自上次退出时保存的窗口记录，并在根门存储就绪后、窗口首次可见前应用到窗口；记录标记为最大化时 SHALL 在设置普通边界后重新最大化。记录缺失、损坏、版本不匹配或读取失败时 SHALL 回退为默认 1200×800 居中，且 MUST NOT 阻塞或中止启动。读取 SHALL 走 store 门面的 KV 记录，不得新增存储类型，MUST NOT 把数据库打开、迁移或网络等待加到首帧构建之前；只恢复普通窗口的位置、大小与最大化状态，最小化与全屏不恢复。其他桌面与移动、Web 平台保持现有初始配置。退出时如何保存记录归 `app-shutdown`。

#### Scenario: 存在有效记录
- **WHEN** Windows 上次退出保存了有效的窗口位置与大小（非最大化），且记录对应当前可见显示器
- **THEN** 窗口首次可见时已是记录的位置与大小，不先按默认尺寸居中再跳到记录位置

#### Scenario: 上次最大化退出
- **WHEN** Windows 上次退出时窗口处于最大化，记录包含普通边界与最大化标记
- **THEN** 启动时先按校验后的普通边界设置窗口，再恢复最大化；不把最大化的全屏矩形当作普通边界

#### Scenario: 首次启动或记录无效
- **WHEN** 没有窗口记录，或记录损坏、版本不匹配、读取失败
- **THEN** 使用默认 1200×800 居中，记录原因按约定写日志，启动照常完成

#### Scenario: 记录落在已不可见的显示器
- **WHEN** 保存的位置来自已移除的显示器，或窗口大部分落在当前显示器工作区之外
- **THEN** 恢复时把窗口移入可见工作区，并保证尺寸不小于窗口最小尺寸；不因记录越界而阻塞启动

#### Scenario: 读取不阻塞首帧
- **WHEN** 应用完成首帧构建、存储门面随后就绪
- **THEN** 在窗口显示前应用记录边界，不把数据库打开、迁移、外观或语言加载、网络请求加入首帧前的等待

#### Scenario: 非 Windows 平台
- **WHEN** 应用在 macOS、Linux、Android、iOS 或 Web 启动
- **THEN** 不读取也不应用窗口记录，窗口初始配置保持现状

### Requirement: 可观测

每个阶段的通过点 SHALL 有对应的启动标记，标记格式由 `performance-measurement` 域的测试锁定。

#### Scenario: 缺少某阶段标记
- **WHEN** 六个阶段中有任意一个没有标记
- **THEN** 报告中该阶段为 `unknown`，且不得用相邻阶段插值

### Requirement: 首帧后逐帧留痕

启动链路 SHALL 支持在首帧之后连续留存一段帧（默认 2000 ms），用于回答「首帧之后屏幕是否还在变」。该能力 MUST 默认关闭，只在 `--dart-define=OASX_FRAME_TRACE=true` 且非 release 时启用；抓帧与帧图 MUST NOT 进入首帧之前的计时区间。

#### Scenario: 打开抓帧
- **WHEN** 以 profile 构建并传入 `OASX_FRAME_TRACE=true`
- **THEN** 首帧之后逐帧保存原始 RGBA 到 `app/build/frame-trace/latest/`，每帧一行写进 `frames.jsonl`，结束时写 `run.json`（抓到帧数、期间渲染帧数、未抓到数、分辨率、缩放、格式、起止时间）

#### Scenario: 抓帧跟不上渲染
- **WHEN** 回读还没结束就有新帧
- **THEN** 放弃该帧并计数，不补抓、不伪造时间戳；「抓到 / 渲染」两个数 SHALL 同时出现在报告里

#### Scenario: 图片编码与差分的位置
- **WHEN** 需要 PNG、差分图与报告
- **THEN** 这些 MUST 在工具进程（`tool/frame_trace_report.dart`）里做，应用进程只做 GPU 回读与原始落盘，避免把编码开销算进抓帧窗口

#### Scenario: 帧图入库
- **WHEN** 提交包含 `app/build/frame-trace/` 下任何 PNG、RGBA 的改动
- **THEN** 视为违规：帧图与差分图只留在本机 `build/`（`**/build/` 已忽略），仓库只收报告与结构化摘要

#### Scenario: 渲染面尺寸
- **WHEN** 报告写分辨率
- **THEN** 同时写窗口外框与渲染面（客户区）两个尺寸；抓到的图等于渲染面，不把外框尺寸当成图片尺寸

### Requirement: 帧差分可判定

相邻两帧的比较 SHALL 使用固定判据：单像素任一通道差超过 8 记为变化像素，变化像素占比超过 0.05% 记为「这一帧变了」。判据 MUST 写在代码常量里并由测试锁定，不得散落在脚本或报告模板中。

#### Scenario: 判定两帧有变化
- **WHEN** 相邻帧的变化像素占比超过阈值
- **THEN** 生成该帧的差分图与一条 `changes.jsonl` 记录（帧号、距首帧、变化像素、占比、平均差、包围盒、差分图文件名）

#### Scenario: 变化在阈值以内
- **WHEN** 只有抗锯齿或抖动级别的差异
- **THEN** 不生成差分图，也不写入 `changes.jsonl`

### Requirement: 逐帧报告同时面向人和 agent

报告 SHALL 同时产出机器可读与人类可读两种形态：`changes.jsonl`、`summary.json` 供 agent 读取；`report.html` 供人查看。仓库里保留的 HTML MUST NOT 内嵌图片，图像一律只放链接并留在 `build/`，避免把几百 KB 的图片塞进仓库。

#### Scenario: agent 读取一次抓帧结果
- **WHEN** agent 需要知道首帧之后发生了什么
- **THEN** 只读 `summary.json` 与 `changes.jsonl` 即可得到帧数、未抓到数、每处变化的时间点与区域，不需要解析 HTML 或打开图片

#### Scenario: 报告里的启动信息
- **WHEN** 生成逐帧报告
- **THEN** 报告顶部包含同一次运行的启动节点中位（进程创建 → 窗口显示等），且与 `startup-latest.json` 同源

#### Scenario: 启动报告带出首帧之后
- **WHEN** 同一次运行带 `--frame-trace`
- **THEN** `startup-report.html` 在节点图**下面**单列一段「首帧之后」（抓到 / 渲染帧数、0–时长轴、变化时刻的红线），MUST NOT 把这段接在节点那一行；`startup.md` 同步；未抓帧时这一段不出现

### Requirement: 启动预算可守

仓库 SHALL 保留一份最新的启动报告 `docs/assets/performance/startup-latest.json`，其中位「进程创建 → 窗口显示」MUST ≤ 700 ms，且 MUST 至少包含 3 次样本（单样本噪声可达 ±130 ms，只配本机调试）。该预算 SHALL 由 `app/tool/tests/test_startup_baseline.py` 守着；调整预算 MUST 同步写进 `design.md`，否则文档检查失败。

#### Scenario: 提交一次更慢的启动报告
- **WHEN** 重采后中位总计超过 700 ms
- **THEN** 守卫测试失败，指出超出的数值，并给出「修或显式调预算」两条路

#### Scenario: 用单样本覆盖入库报告
- **WHEN** 报告只有 1 次样本
- **THEN** 守卫失败，要求重跑默认的 5 样本；探针在样本少于 3 次时也会先打警告

#### Scenario: 调整预算
- **WHEN** 因为目标变化要改 700 ms 这个数
- **THEN** 测试常量与 `design.md` 的预算段落必须一起改，只改一处会失败

#### Scenario: 守卫不在 CI 重测
- **WHEN** CI 运行这条守卫
- **THEN** 它只读仓库里已提交的报告，不启动应用、不测量，避免拿 CI 机器的数字当本机基线
