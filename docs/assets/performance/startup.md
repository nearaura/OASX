# 启动报告

- 采集时间：2026-12-19T21:09:53+08:00
- 机器：DESKTOP-QI2UOMV · AMD64 Family 25 Model 97 Stepping 2, AuthenticAMD
- 系统：Windows-11-10.0.26300-SP0
- Flutter：Flutter 3.50.1 • channel stable • https://github.com/flutter/flutter.git
- 仓库：58ea4b8（有未提交改动）
- 构建：profile · `build\windows\x64\runner\Profile\oasx.exe`
- 样本：5 次 · 窗口轮询 5 ms

| 阶段 | 第 1 次 | 第 2 次 | 第 3 次 | 第 4 次 | 第 5 次 | 中位 |
|---|---|---|---|---|---|---|
| 进程创建 → 引擎入口 | 148 ms | 123 ms | 238 ms | 144 ms | 166 ms | 148 ms |
| 引擎入口 → main() | 31 ms | 40 ms | 31 ms | 31 ms | 30 ms | 31 ms |
| main() → 首帧构建 | 235 ms | 227 ms | 257 ms | 234 ms | 246 ms | 235 ms |
| 首帧构建 → 光栅化 | 249 ms | 267 ms | 254 ms | 249 ms | 259 ms | 254 ms |
| 光栅化 → 窗口显示 | ≈0（≤5 ms） | ≈0（≤5 ms） | ≈0（≤5 ms） | ≈0（≤5 ms） | ≈0（≤5 ms） | ≈0（≤5 ms） |
| main() → 两次 await 结束 | 232 ms | 225 ms | 254 ms | 232 ms | 244 ms | 232 ms |
| main() → 外观就绪 | 260 ms | 302 ms | 327 ms | 288 ms | 300 ms | 300 ms |
| 进程创建 → 窗口显示（总计） | 665 ms | 658 ms | 781 ms | 660 ms | 702 ms | 665 ms |

## 首帧之后

- 窗口显示之后连抓 2000 ms：抓到 53 帧 / 期间渲染 63 帧，单帧回读 14.3 ms
- 判据：单通道差 > 8、变化像素占比 > 0.05%
- 变化：447 ms · 79.02%（740078 px，包围盒 0,0,1184,791）
- 变化：1097 ms · 0.09%（878 px，包围盒 56,10,86,40）
- 帧图：`frame-trace.html`（图片在 build/，不入库）

「引擎入口」由日志 `startupStarted` 减去框架初始化耗时反推；DLL 加载没有单独标记，含在「进程创建 → 引擎入口」里；「光栅化 → 窗口显示」小于轮询间隔（5 ms）的一律记为 ≈0。
