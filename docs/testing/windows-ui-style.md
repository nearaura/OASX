# Windows · exui 链式样式

本轮在 feat/ui-style-extensions 工作树实施，Flutter 3.50.1、Dart 3.14.0，代码尚未提交。

## 实现

应用改为 path 依赖 packages/exui，保留完整 exui 1.0.11 与 LICENSE。修复 Text / Text.rich / Icon 重建丢字段、Decoration 参数限制、Object Hero.tag、包装 key、GestureDetector.onTapMove 和装饰 shape 遗漏。TextSpan、手势组合与动画适配位于 app/lib/ui/common/style。

styled_widget 0.4.1 的 Widget 48、Text 16、TextSpan 12、Icon 2、List 4 项共 82 项关联到可执行效果测试。五项 exui 基础补充为 Container、ClipPath、IntrinsicWidth、IntrinsicHeight、Hero。prefer_exui_chain 覆盖 32 个构造。扩展定义位置和依赖边界由架构测试检查。

本次新增迁移限于同步基线后出现的 star_prompt_dialog，以及带 key 的标题栏手势包装。原值、表达式、key 与组件顺序由 diff 和测试核对。

## 自动检查

| 命令与目录 | 结果 |
| --- | --- |
| app 下 flutter pub get | 通过，exui 改为本地路径，其他依赖版本保持锁定值 |
| app 下 dart format lib test | 通过 |
| app 下 flutter analyze --no-fatal-infos | 通过，无 error / warning，9 条既有 info |
| app 下 flutter test test/ui/common/style | 47 项通过，覆盖静态方法、属性保留、动画中间帧、手势与完整性 |
| app 下 flutter test test/arch | 25 项通过 |
| app 下 flutter test | 438 项通过 |
| app 下 flutter test --dart-define=OASX_STAR_PROMPT=true test/state/community/star_prompt_test.dart test/ui/community/star_prompt_test.dart | 33 项通过 |
| packages/style_lints 下 dart pub get、格式检查、dart analyze | 通过，分析无问题 |
| packages/style_lints 下 dart test | 32 项通过，含全部 32 条规则的真实 SDK 原生违规及链式通过用例 |
| packages/exui 下 flutter pub get、格式检查、flutter analyze --no-fatal-infos | 通过，只有上游 material.dart 与兼容旧 textScaleFactor 的弃用 info |

CI 增加本地 exui 的依赖解析、格式检查及静态分析，应用测试包含能力完整性与效果测试。CI 本身尚未远程执行。

## 页面运行

执行 flutter run -d windows --no-pub 后正常进入应用。查看实例总览的卡片、任务列表、日志，以及外观页的列表、按钮和文字，未观察到溢出或异常布局。打开设置菜单并进入外观页正常。运行时错误工具未发现异常，热重载通过。

本轮检查当前页面的布局与基本导航，未执行迁移前后逐像素截图比对，也未遍历全部主题与交互。

Web 和 Android 的实际结果分别记录在 web-ui-style.md、android-ui-style.md。跨平台视觉验收任务继续保持未完成。
