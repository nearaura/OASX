# 根门 Windows 验证

验证时间为 2026-12-20（UTC+08），基线为 `a11dc929` 加当前工作树，Flutter 3.50.1 / Dart 3.14.0。

## 自动与应用验证

| 命令 | 结果 | 覆盖范围 |
|---|---|---|
| `cd app && flutter test integration_test/root_gate_test.dart -d windows` | 退出码 0，`All tests passed!`，12 项 | 在真实 Windows runner 执行根门与路由，使用可控的内存存储和事实输入，覆盖引导、登录、首页、冷启动深链及参数、显式入口、错误恢复、文案降级、延迟恢复、热启动链接和冷启动中更新链接 |
| `cd app && flutter run -d windows --no-pub` | 启动成功 | 实际应用与存储链路，日志为 `startupDecided`、`path=/setup`、`reason=setup:first-run` |
| 运行中输入 `R` | `Restarted application in 964ms.` | 热重启后再次进入 `/setup`，启动管线正常 |

> 2026-12-20 起该路由改名为 `/onboarding`，reason 改为 `onboarding:first-run`；上表保留改名前的实际运行输出。

自动用例的持久化与网络边界使用测试输入。真实 OAS 登录尚未接入，默认凭据存在性为 false。

## 执行中遇到的失败

第一次机器模式启动遇到 `could not resolve the kernel binary`。重新构建后正常启动。

带 `--dart-define=OASX_DRIVER=true` 的启动遇到已有驱动入口的 `Binding is already initialized to WidgetsFlutterBinding`。移除驱动开关后正常启动，本轮通过普通运行输入 `R` 验证热重启。
