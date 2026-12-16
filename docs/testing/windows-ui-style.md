# Windows · 样式扩展迁移

- 日期：2026-12-17
- 版本 / 提交：`feat/ui-style-extensions` 工作树（未提交）
- 设备与环境：本机 Windows 构建环境，Flutter 3.50.1；本轮未启动应用做人工对照

## 做了什么

1. 将 `app/lib/ui/` 与 `ui/common/surfaces/` 的 `Padding`、`DecoratedBox` 迁移为 `.padded` / `.paddingAll` / `.paddingSymmetric` / `.paddingOnly` / `.decorated`，参数取原值，组件树顺序不变。
2. 运行应用侧格式检查、`flutter analyze --no-fatal-infos`、`flutter test test/ui/common/style`、`flutter test test/arch` 与全量 `flutter test`；插件侧运行 `dart test`（含临时 Flutter 工程挂载用例）。

## 结果

- `dart format --output=none --set-exit-if-changed lib test`：0 个文件需要格式化。
- `flutter analyze --no-fatal-infos`：退出码 0；9 条既有 info，无 error/warning，`prefer_style_chain` 无报告。
- `flutter test test/ui/common/style`：14 项通过。
- `flutter test test/arch`：30 项通过（含 `style_boundary_test.dart`）。
- `flutter test`：372 项通过。
- `packages/style_lints`：`dart pub get`、格式检查、`dart analyze` 均通过；`dart test` 15 项通过，含临时 Flutter 工程挂载用例（合法写法退出码 0，违规写法输出 `prefer_style_chain` 且退出码非零）。
- 页面效果未做人工对照，见「没覆盖」。

## 没覆盖

- 未运行 `flutter run -d windows` 观察迁移页面：本轮只替换写法，参数与组件树由等价测试逐项覆盖，视觉核对留待桌面环境可用时补。
- Web、Android 未运行：当前没有对应运行环境或设备。迁移不改变参数与组件树，风险集中在 Widget 参数，已由等价测试覆盖。
