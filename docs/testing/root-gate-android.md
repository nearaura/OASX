# 根门 Android 验证

验证时间为 2026-12-20（UTC+08），基线为 `a11dc929` 加当前工作树，Flutter 3.50.1 / Dart 3.14.0。

本轮 `flutter devices` 输出包含 `SM G9900 (mobile) • emulator-5554 • android-x64 • Android 15 (API 35)`，`adb devices` 显示 `emulator-5554 device`。

| 命令 | 结果 | 覆盖范围 |
|---|---|---|
| `cd app && flutter test integration_test/root_gate_test.dart -d emulator-5554` | 退出码 0，`All tests passed!`，12 项 | Android 模拟器真实 runner 上执行根门、路由、品牌壳、引导/登录/首页、深链参数保留、错误重试、文案降级、延迟恢复和后续链接 |

测试使用内存存储与可控事实输入。系统凭据持久化、真实 OAS 登录与网络同步未尝试。
