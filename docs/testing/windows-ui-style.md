# Windows · exui 链式样式迁移

- 日期：2026-12-17
- 版本 / 提交：`feat/ui-style-extensions` 工作树（本轮改动未提交）
- 设备与环境：本机 Windows 构建环境，Flutter 3.50.1 / Dart 3.14.0；本轮未启动应用做人工视觉对照

## 做了什么

1. `app/pubspec.yaml` 增加 `exui: ^1.0.11`，`flutter pub get` 锁定 1.0.11；删除 `ui/common/style/widget_style.dart`、`text_style.dart` 及其测试，链式写法改用 `package:exui/exui.dart`。
2. 迁移 `app/lib/ui/` 与 `ui/common/surfaces/` 的 60 处包装：Padding 家族、DecoratedBox、Center、Align、SizedBox（带 child）、Expanded、Flexible、Positioned、SafeArea、ConstrainedBox、ColoredBox、Opacity、ClipRRect、ClipOval、GestureDetector；原参数、主题表达式与组件树顺序不变。
3. exui 未覆盖而 styled_widget 原有的效果集中到 `ui/common/style/style_gap.dart`（21 个 Widget 方法、`Text.textElevation`、`List<Widget>.toWrap`），逐项对照见 `docs/openspec/changes/style-system/styled-widget-mapping.md`。
4. `app/test/arch/style_boundary_test.dart` 改为守卫扩展定义位置与样式库依赖；新增 `app/test/ui/common/style/exui_mapping_test.dart` 与 `style_gap_test.dart` 做等价测试。

## 结果

- `dart format lib test`、`dart format --output=none --set-exit-if-changed lib test`：通过。
- `flutter analyze --no-fatal-infos`：退出码 0，无 error/warning；仅有既有 info（`main.dart` 的 `material_ui` 依赖提示、`theme_library_*`、`backdrop.dart`、`pressable.dart` 等），`prefer_exui_chain` 无报告。
- `flutter test test/ui/common/style`：28 项通过。
- `flutter test test/arch`：25 项通过（含 `style_boundary_test.dart`）。
- `flutter test`：381 项通过。
- `packages/style_lints`：`dart pub get` 通过；`dart format --output=none --set-exit-if-changed lib test` 0 个文件需要格式化；`dart analyze` No issues found；`dart test` 20 项通过，含临时 Flutter 工程挂载用例（合法写法退出码 0，直接构造 `Padding` 输出 `prefer_exui_chain` 且退出码非零）。

## 没覆盖

- 页面人工对照**未执行**（Windows / Web / Android 均未启动应用）。此前一轮误写为“无环境/无设备”，现已按 AGENTS.md「平台验证」规则纠正：本轮实际检查环境，`flutter devices` 输出 `Windows (desktop) • windows • windows-x64`、`Chrome (web) • chrome`、`Edge (web) • edge`；`flutter emulators` 输出 `Medium_Phone • Medium Phone • android`。环境存在，属于“未尝试”，不是“无法运行”。
- 本轮只替换包装写法，固定值、主题读取和组件顺序由等价测试逐项核对；页面视觉与交互核对留待实际启动后补。
- `ui/themes/` 与需要 `key` 的包装按设计保留原生构造；Text 样式调用点未迁移（exui 文本方法会重建 `Text`，只保留 data/style，带其他属性或 `Text.rich` 时保留原生），现状记录在映射表。
