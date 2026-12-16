# Spec Delta

## Purpose

将现有样式换成统一的链式写法，保留原配置值、文字表现和组件行为，通过等价测试与架构守卫约束后续代码。

## ADDED Requirements

### Requirement: 样式通过对应扩展表达

现有样式 SHALL 逐处迁移为对应的链式扩展。扩展 SHALL 使用原组件和原参数，调用顺序 SHALL 对应原组件树。此约定 SHALL 适用于所有已迁移的样式组件。

#### Scenario: 嵌套间距换成链式写法

- **GIVEN** 原写法为 `Padding(padding: EdgeInsets.all(10), child: w)`
- **WHEN** 迁移为 `w.paddingAll(10)`
- **THEN** 生成的组件为 Padding，padding 为 EdgeInsets.all(10)，child 为 w

### Requirement: 保留迁移前的值与行为

迁移 SHALL 保留现有固定值、默认值、参数覆盖、主题与配置读取方式，以及组件行为。测试 SHALL 使用原写法作对照。

#### Scenario: 现有配置继续生效

- **GIVEN** 原组件使用现有固定值或读取主题及配置
- **WHEN** 使用相同参数改为对应扩展
- **THEN** 默认配置与已有配置切换下的参数和行为均与原写法一致

### Requirement: 文字与原写法一致

文字迁移 SHALL 保留原内容、TextSpan 树、样式及所有其他 Text 属性。Text 专用扩展 SHALL 返回 Text，并在 Widget 包装方法前调用。

#### Scenario: 普通文字和富文本等价

- **GIVEN** 迁移前的 Text 或 Text.rich，带原字号、字重、颜色、对齐、缩放、换行、省略、行数及其他属性
- **WHEN** 将其中的样式赋值换成对应扩展调用
- **THEN** 内容、样式、其他属性和显示行为与原写法一致

### Requirement: 已迁移的写法统一使用扩展

页面及材质包装层 SHALL 使用已建立的对应扩展。Padding、DecoratedBox SHALL 纳入首批迁移与约束。架构守卫 SHALL 拦截直接构造这些样式组件，并报告文件、行号与对应扩展。原组件构造 SHALL 允许在扩展与主题实现内部使用。每增加一种样式扩展 SHALL 同步提供等价测试和入口守卫。

#### Scenario: 扩展调用通过

- **GIVEN** 页面使用已定义的样式扩展
- **WHEN** 执行架构守卫
- **THEN** 该调用通过检查

#### Scenario: 直接构造已迁移组件失败

- **GIVEN** 页面直接构造已有对应扩展的样式组件
- **WHEN** 执行架构守卫
- **THEN** 测试失败，并报告应使用的扩展方法
- **AND** 同类构造的多行写法与命名构造同样被检查

#### Scenario: 内部实现与文字内容通过

- **GIVEN** 对应扩展内部构造原组件，或注释和字符串提及该组件
- **WHEN** 执行架构守卫
- **THEN** 检查通过

### Requirement: 自定义 lint 强制链式写法

项目 SHALL 提供独立的 analyzer 插件 `style_lints`，其规则 `prefer_style_chain` SHALL 在 `app/lib/ui/` 中直接构造已有对应链式扩展的样式组件时报告 warning 级诊断。检查 SHALL 覆盖 `ui/common/surfaces/` 中的 Padding 与 DecoratedBox。扩展实现、主题实现与纯布局占位 SHALL 豁免。

#### Scenario: 页面直接构造样式组件被 lint 拦截

- **GIVEN** 页面代码直接构造已有对应扩展的样式组件，如 `Padding(...)`
- **WHEN** 运行 `flutter analyze --no-fatal-infos`
- **THEN** 报出 `prefer_style_chain` 诊断并提示对应的扩展调用
- **AND** 命令退出码非零

#### Scenario: 材质包装层使用对应扩展

- **GIVEN** `ui/common/surfaces/` 直接构造 Padding 或 DecoratedBox
- **WHEN** 执行 lint
- **THEN** 报告对应诊断
- **AND** 改成传递原参数的对应扩展后检查通过

#### Scenario: 扩展实现与布局占位通过

- **GIVEN** `app/lib/ui/common/style/`、`app/lib/ui/themes/` 内的组件构造，或无 `child` 的 `SizedBox` 占位
- **WHEN** 运行 `flutter analyze --no-fatal-infos`
- **THEN** 不报 `prefer_style_chain`

### Requirement: 测试与 CI 自动执行

每个扩展 SHALL 有与原写法对照的有效参数及行为断言。每条守卫 SHALL 有通过和失败用例。等价测试与架构守卫 SHALL 随既有全量测试和 `flutter test test/arch` 执行，并由 `ci-ok` 汇总。

插件 SHALL 提供独立测试，覆盖违规构造、合法扩展、内部实现、布局占位、自定义同名组件及诊断位置。插件测试 SHALL 包含临时 Flutter 工程的挂载检查，断言合法与违规分析的退出码。CI 的既有 analyze job SHALL 在 `packages/style_lints/` 执行 `dart pub get`、格式检查、`dart analyze` 和 `dart test`，并由 ci-ok 汇总。

#### Scenario: 插件自身的测试失败阻断 CI

- **GIVEN** 插件误报合法写法、漏报违规组件，或挂载检查失败
- **WHEN** CI 从插件目录执行 dart test
- **THEN** analyze job 与 ci-ok 失败

#### Scenario: 不等价实现或违规写法阻断 CI

- **GIVEN** 扩展改变原参数或行为，或页面绕过已定义扩展
- **WHEN** CI 执行等价测试和架构守卫
- **THEN** 对应测试失败，ci-ok 失败
