# Tasks

## 1. 设计

- [x] 1.1 确定自写薄扩展，写清原组件与参数的等价迁移规则。
- [x] 1.2 写清文字保留要求、测试、守卫及 CI 挂载方式。
- [x] 1.3 同步 proposal、design 与 spec。

## 2. 实现扩展与测试

- [x] 2.1 检查 app/lib/ui/ 的现有样式调用，逐项确定对应扩展与需要传递的原参数。
- [x] 2.2 在 app/lib/ui/common/style/ 实现对应的 Widget 和 Text 扩展，复用原组件。
- [x] 2.2.1 首批包含 Padding 与 DecoratedBox，分别保留原 key、padding 或 decoration、position 及 child，对照原构造器测试。
- [x] 2.3 在 app/test/ui/common/style/ 对照原写法测试组件类型、默认值、参数、child 与行为。
- [x] 2.4 覆盖普通 Text 与 Text.rich，确认文字内容、字号、字重、颜色、换行、省略、行数及其他属性与原写法一致。

## 3. 迁移与约束

- [x] 3.1 按目录迁移现有样式调用，逐处传入原值并保持原组件顺序。
- [x] 3.1.1 将 ui/common/surfaces/ 的 Padding、DecoratedBox 同样换成对应扩展。
- [x] 3.2 添加 app/test/arch/style_boundary_test.dart，逐项对应已迁移构造器与扩展，页面绕过扩展时失败。
- [x] 3.3 为守卫补通过和失败用例，覆盖内部实现、多行、命名构造、注释和字符串。
- [x] 3.4 移除 styled_widget，运行 flutter pub get 更新锁文件。
- [x] 3.5 新增 `packages/style_lints` 分析器插件（`StyleLintsPlugin` + `PreferStyleChainRule`，规则 `prefer_style_chain`），设置 warning 严重度，在 `app/analysis_options.yaml` 的 `plugins:` 挂载并启用 diagnostics。
- [x] 3.6 按 `prefer_style_chain` 报告迁移 `app/lib/ui/` 现有页面写法，`flutter analyze --no-fatal-infos` 不再报该规则。
- [x] 3.7 使用 AnalysisRuleTest 为插件提供独立测试，覆盖 Padding、DecoratedBox、材质包装层、多行、命名构造、import 前缀、合法扩展、内部实现、布局占位、注释字符串和自定义同名组件。
- [x] 3.8 添加插件挂载测试，用临时 Flutter 工程验证合法写法分析成功，违规写法报告 prefer_style_chain 且退出码非零，随插件 dart test 执行。
- [x] 3.9 在既有 CI analyze job 的 packages/style_lints/ 工作目录运行插件依赖、格式、静态分析和测试命令，由 ci-ok 汇总结果。

## 4. 验证与文档

- [x] 4.1 从 app/ 运行格式检查、flutter analyze --no-fatal-infos、flutter test test/ui/common/style、flutter test test/arch 与 flutter test，记录实际结果。
- [ ] 4.2 在 Windows、Web、Android 运行迁移页面，与原配置下的效果对照，记录实际验证及缺失环境。
- [x] 4.3 同步 docs/architecture.md、能力清单及 docs/testing/。
- [x] 4.4 从 packages/style_lints/ 运行 dart pub get、dart format --output=none --set-exit-if-changed lib test、dart analyze 和 dart test，记录实际命令与结果。
