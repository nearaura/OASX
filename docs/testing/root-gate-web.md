# 根门 Web 验证

验证时间为 2026-12-20（UTC+08），基线为 `a11dc929` 加当前工作树，Chrome 159。

## 浏览器执行

`flutter test --platform chrome test/ui/skeleton/gate_test.dart` 的测试 iframe 停滞，输出为 `Diagnosis: [Iframe JS Execution Stalled]`，中止后退出码 1。

随后使用 `test/ui/skeleton/gate_platform_runner.dart`，先初始化 `IntegrationTestWidgetsFlutterBinding`，再调用同套测试的 `main()`。执行命令为 `cd app && flutter run -d chrome -t test/ui/skeleton/gate_platform_runner.dart --web-port 8891 --no-pub`，Chrome 输出 `All tests passed!`。12 个根门用例全部通过，框架另计一个 teardown，最终计数为 13。

覆盖范围与 Windows、Android 的同套用例一致，包含冷启动深链查询参数和 fragment、显式入口、错误恢复、延迟引导恢复以及后续链接。测试使用可控内存存储与事实输入。

## 启动壳

临时预览入口 `gate_preview.dart` 使用同一根门和路由，让事实读取保持 pending。执行 `flutter run -d chrome -t test/ui/skeleton/gate_preview.dart --web-port 8892 --no-pub`。

访问 `http://localhost:8892/#/` 后观察到 `#/gate`，截图确认等待态显示现有图标与 OASX 字标。临时预览入口在验证后删除，平台测试入口保留以便复跑。

真实 Web 数据库与凭据存储恢复未尝试。
