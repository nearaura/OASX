# 任务：应用启动

## 1. 先量

- [x] 1.0 完成首个 profile 样本（2026-12-19，Windows 桌面）：产物 `app/build/start_up_info.json`、`app/build/performance/startup-20261219-174654.json`，读数见 `design.md` §1；现已由探针报告覆盖（`docs/assets/performance/startup.md`）
- [x] 1.8 启动探针 `tool/startup_probe.py`（Windows）：跑 N 次 profile，采节点 + 日志桩，输出 `docs/assets/performance/` 下 HTML / MD / JSON；5 样本中位 626 ms
- [x] 1.1 同一构建采 5 次热启动：中位 626.1 ms（608–648 ms），明细见 `docs/assets/performance/startup.md`
- [ ] 1.2 采 5 次冷启动（重启或清页缓存后的第一次），与热启动分开记
- [ ] 1.3 拆 `main()` 的 226 ms：`configureDesktopWindow()` 与 `initializeLiquidGlass()` 各占多少
- [x] 1.4 节点 10 → 11（窗口显示）已测：≈0（≤5 ms，轮询精度内）；首样本偶见进程创建 → 引擎入口 223 ms 的离群，保留并看中位
- [x] 1.5 外部计时：进程创建与窗口显示已由探针覆盖（`GetProcessTimes` + `EnumWindows`），不再单独写脚本
- [x] 1.6 5 次中位已写回 `design.md` §1.2，单样本标注已删除
- [ ] 1.7 记录「试过但不采纳」的结论（照 dsh-Go 的做法，失败项也要留档）
- [ ] 1.9 拆光栅化的 230 ms：首帧着色器编译、阴影层数、Impeller 路径（先测再改）
- [x] 1.10 启动预算入库：进程创建 → 窗口显示中位 ≤ 700 ms（≥3 样本），`app/tool/tests/test_startup_baseline.py` 读仓库里最新的 `startup-latest.json` 守住（不重测）

## 2. 首帧依赖收敛

- [ ] 2.1 首帧不再等待外观偏好：用默认调色板渲染，`appearanceLoaded` 后应用
- [ ] 2.2 `initializeLiquidGlass()` 从 `main()` 的 `await` 链中移出，改为首批玻璃控件出现前完成（或首帧后立即执行）
- [ ] 2.3 `configureDesktopWindow()` 不再等待 `show()`/`focus()`；若 `waitUntilReadyToShow` 可延后则一并延后
- [ ] 2.4 `migrateLegacyPreferences` / `migrateThemeFolders` 增加版本哨兵，命中即跳过
- [ ] 2.5 `deleteExpired()` 移到首帧之后
- [x] 2.6 driver 扩展改为 `--dart-define=OASX_DRIVER` 门控（默认关；profile 下原本必崩，见 `performance-measurement/agent-tools.md` 陷阱 5）

## 3. 感知层

- [ ] 3.1 确认 `/gate` 的插画壳覆盖存储与文案等待期；`StorageGate`/`L10nGate` 不再出现在路由外层（归 `root-gate`）
- [ ] 3.2 确认文案读取失败走内置表、不阻塞壳（归 `root-gate`）
- [ ] 3.3 首帧与外观切换之间不出现可见闪烁（截图对比）

## 4. 测试

- [ ] 4.1 新增 widget 测试：外观未加载时首帧可渲染、无异常
- [ ] 4.2 新增 widget 测试：存储失败时显示错误与重试，不永久转圈
- [ ] 4.3 新增 `app/test/arch` 规则：`main.dart` 的 `await` 必须在登记清单内
- [ ] 4.4 `cd app && flutter analyze`、`cd app && flutter test` 通过

## 5. 复测与验收

- [ ] 5.1 改动后重采 5 次，与 1.1/1.2 的基线对比，出前后对照表
- [ ] 5.2 断言不低于 `design.md` §3 的目标（或明确记录未达成及原因）
- [ ] 5.3 六个平台各一轮：桌面冷/热，移动端与 Web 至少各一次，确认延后项不白屏；鸿蒙按同一流程后续补
- [ ] 5.4 把结果写回 `design.md` 并更新 `docs/testing/` 下对应平台的启动记录

## 6. 首帧后逐帧留痕

- [x] 6.1 抓帧开关 `OASX_FRAME_TRACE`（默认关、非 release），首帧 post-frame 起 2 秒；`scheduleFrame()` 保持出帧，抓不过来就跳过并计数
- [x] 6.2 差分判据进 `app/lib/dev/frame_diff.dart`：通道差 > 8、占比 > 0.05%、包围盒、平均差；差分图灰底 + 放大 + 青框
- [x] 6.3 `frames.jsonl` / `run.json` / `changes.jsonl` / `summary.json` 落 `app/build/frame-trace/latest/`；`report.html` 双份（build + docs，图片链接指向 build）
- [x] 6.4 探针 `--frame-trace`：透传 dart-define、等 `run.json` 再杀进程、调 `tool/frame_trace_report.dart`
- [x] 6.5 守卫：`app/test/dev/frame_diff_test.dart`（6 个）+ `app/tool/tests/test_startup_probe.py`（20 个）+ `test_startup_baseline.py`（5 个），CI 跑 `python3 -m unittest discover -s tool/tests`
- [ ] 6.6 用真实运行校准阈值：首帧之后是否长期存在 0.05% 以下的变化（抗锯齿、光标、渐显）
- [ ] 6.7 移动端与 Web：Web 没有 `dart:io` 落盘，需要另定导出方式；鸿蒙同流程后续补

## 7. 后续（不在本次范围）

- [ ] 6.1 预编译/预热的可行性评估（AOT 之外）
- [ ] 6.2 首屏内容骨架屏设计
- [ ] 6.3 Android 冷启动主题与 splash 交接（另立）
