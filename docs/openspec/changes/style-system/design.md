# Design

## Context

本变更将现有界面的嵌套样式写法迁移为链式扩展。迁移以现有代码为依据，原配置值、默认值、主题读取方式、文字属性及组件行为逐项保留。

## Goals

- 现有样式逐处换成对应的链式写法。
- 扩展生成与原写法等价的组件和参数。
- 每种已迁移写法都有测试与守卫，后续统一使用对应扩展。

## 一、候选库对比

### 1. styled_widget 0.4.1

- 形态：扩展挂在 `Widget` / `Text` / `Icon` / `TextSpan` / `List<Widget>` 五类上，每个方法包一层 Flutter widget。
- 现状：2022 年后零提交，依赖里含已弃用 API（`textScaleFactor`）；当前仓库 `lib/` 零调用，只剩 `lib-bak/` 的 14 处历史引用。
- 判断：形态对、维护死；继续留着等于把已弃用 API 留在依赖里。

### 2. exui 1.0.11

- 形态：200+ 链式扩展，装饰方法挂在任意 `Widget` 上，`Text(...).paddingAll(8).decoratedBoxDecoration(...)` 能一路链到底。
- 约束：`Text` 扩展返回 `Text`，Widget 扩展返回 `Widget`，所以文字方法仍必须排在 Widget 方法之前。
- 判断：形态可用，但社区极小、约 10 个月没更新；引入后方法命名与顺序规则都不由我们控制。

### 3. awesome_extensions 2.2.0

- 活跃、无 token 要求，但装饰方法挑类型：`withRoundCorners` 只声明在 `Container` 上，而 `paddingAll` 返回 `Padding`，两者接不上。
- 判断：不满足「任意控件一路链到底」，排除。

### 4. Mix（已否）

- `theme` 变更已移除 Mix 依赖与 `mix_lint`（任务 2.3 完成），并明确不新增替代样式框架。
- 本变更只提供方法级扩展，不引入 token / scope / Styler，不重新评估。

### 5. 其他

- `tailwind_flutter`：整套 `TwColors` / `TwSpacing` 令牌且必须包 `TwTheme`，与诉求冲突。
- `niku` / `velocity_x` / `flumpose` / `utils_x` / `modifx`：停更、社区极小或平台不全。

### 结论

| 方案 | 一路链到底 | 无令牌 | 活跃 | 可控 |
| --- | --- | --- | --- | --- |
| styled_widget | ✅ | ✅ | ❌ | ❌ |
| exui | ✅ | ✅ | ⚠️ | ❌ |
| awesome_extensions | ❌ | ✅ | ✅ | ❌ |
| 自写薄扩展 | ✅ | ✅ | ✅ | ✅ |

**选自写薄扩展。** 诉求只是「一套写法、少嵌套」，首批按实际调用点实现；没有第三方停更风险、没有类型断点，方法名与顺序规则自己定。

## 二、写法约定

每个扩展包装原组件，逐项传递原参数。例如原来是 `Padding(padding: EdgeInsets.all(10), child: w)`，迁移后写 `w.paddingAll(10)`。

颜色、间距、圆角、字号和字重沿用当前取值。原来使用固定值的位置直接传原值，原来读取主题或配置的位置继续使用原表达式。调用顺序按原组件树从内到外转换。

这条规则适用于所有已建立对应扩展的样式组件。以 Card 为例，若为原 Card 建立 `.card(...)`，扩展内部就构造原 Card 并传入原参数，调用点改用该扩展。具体组件对应哪个扩展，由现有调用点决定。

文字方法挂在 Text 上，返回 Text，排在通用 Widget 方法之前。实现时合并原 TextStyle，保留普通 Text 和 Text.rich 的内容及其他全部属性。迁移前后字号、字重、颜色、对齐、缩放、换行、省略、行数、语义和选择行为逐项一致。

扩展集中放在 `app/lib/ui/common/style/`，按 Widget 和 Text 等实际接收者组织。直接复用当前组件，依赖遵循 `docs/architecture.md` 的方向规则。

## 三、迁移

先检查 `app/lib/ui/` 的实际调用点，为使用中的嵌套样式建立对应扩展，再按目录迁移。现有 Padding、DecoratedBox、文字样式和表面组件均按原组件与参数转换。布局组件按原结构组织。

Padding 和 DecoratedBox 纳入首批扩展与 lint 约束，`ui/common/surfaces/` 中的用法也迁移。Padding 扩展传递原 key、padding 和 child；DecoratedBox 扩展传递原 key、decoration、position 和 child，支持原有完整 Decoration 参数。测试对照原构造器逐项验证。

TextSpan 上的 TextStyle 继续用于 span 的原样式，Text 扩展处理 Text 自身的样式。逐项核对原文字表现。

扩展实现与主题定义内部保留其组件构造。页面及材质包装层中已有对应扩展的样式统一使用扩展。后续加入一种样式扩展时，同步迁移对应用法并补齐测试和守卫。

## 四、代码质量管理体系

### 等价测试

测试放在 `app/test/ui/common/style/`。对每个扩展，用原来的嵌套写法作预期，对照生成的组件类型、参数、child 和实际行为。覆盖默认参数及现有调用点的覆盖值。

文字测试使用迁移前的 Text 或 Text.rich 作对照，核对内容、原样式和其他属性。边框、裁剪、材质和手势测试按原组件已有行为验证。迁移页面在相同配置和窗口尺寸下对比效果。

### 守卫规则

守卫放在 `app/test/arch/style_boundary_test.dart`，使用已有 analyzer 解析源码。

| 检查 | 约束 |
| --- | --- |
| 已迁移的样式构造 | 页面统一使用对应扩展，直接构造被迁移组件时报文件、行号和替代方法 |
| 扩展定义 | 样式扩展集中在 `ui/common/style/` |
| 内部构造 | 扩展与主题实现可构造其内部组件，材质包装层的 Padding、DecoratedBox 同样使用扩展 |
| 依赖方向 | 沿用既有架构规则 |
| 样式库 | 移除 styled_widget，沿用自写薄扩展 |

受限构造器与替代扩展在测试中一一对应。每条规则验证正确扩展调用通过、直接构造失败，覆盖多行和命名构造，注释与字符串按文字处理。

### 自定义 lint（style_lints）

`packages/style_lints` 是独立的 analyzer 插件包，名字表示它约束样式写法，不绑定 OASX。

- 文件与类：`lib/main.dart` 通过顶层 `plugin` 变量提供 `StyleLintsPlugin extends Plugin`，在 `register` 中调用 `registry.registerLintRule(PreferStyleChainRule())`；`lib/src/prefer_style_chain.dart` 的 `PreferStyleChainRule extends AnalysisRule` 用 `LintCode('prefer_style_chain', ..., severity: DiagnosticSeverity.WARNING)`，通过 `RuleVisitorRegistry.addInstanceCreationExpression` 访问 `InstanceCreationExpression`。
- 判定：`app/lib/ui/` 中直接构造已被链式扩展替代的样式组件（来自 `package:flutter/` 或 `package:material_ui/`）时，报 `prefer_style_chain` 并提示对应扩展方法。通过解析后的类型及其定义来源识别组件。规则按扩展登记表判定，当前登记 `Padding` 与 `DecoratedBox`；`Container`、`ClipRRect`、`Align`、`Center`、`Opacity`、带 `child` 的 `SizedBox` 在建立对应扩展后再登记，未登记的组件（如无 `child` 的 `SizedBox`）不报告。`app/lib/ui/common/style/`、`app/lib/ui/themes/` 豁免；`app/lib/ui/common/surfaces/` 中的 Padding、DecoratedBox 纳入检查。
- 挂载：`app/analysis_options.yaml` 顶层增加 `plugins:`：

```yaml
plugins:
  style_lints:
    path: ../packages/style_lints
    diagnostics:
      prefer_style_chain: true
```

- 依赖：插件只依赖 `analysis_server_plugin` 与 `analyzer`，不 import Flutter 或应用代码；`app` 通过 `plugins:` 的相对路径引用插件。
- 与守卫分工：`style_lints` 在 `flutter analyze` 与 IDE 实时报告；`test/arch/style_boundary_test.dart` 继续覆盖源码文本扫描场景。

### lint 插件测试

测试放在 `packages/style_lints/test/prefer_style_chain_test.dart`，使用 `analyzer_testing` 的 `AnalysisRuleTest` 与 `test_reflective_loader`，通过 `assertDiagnostics` 验证诊断及位置，通过 `assertNoDiagnostics` 验证合法写法。这些包及 `test` 放在插件的 dev_dependencies。测试通过临时包提供 Flutter 与 material_ui 类型定义，插件自身保持纯 Dart。

| 用例 | 预期 |
| --- | --- |
| 页面直接构造已迁移组件，包括 Padding、DecoratedBox | 报对应 lint，并提示替代扩展 |
| surfaces 目录直接构造 Padding、DecoratedBox | 报对应 lint |
| 多行、命名构造和带 import 前缀的构造 | 按解析后的组件类型报告 |
| 调用对应扩展，或在扩展、主题实现中构造原组件 | 通过 |
| 未登记扩展的组件（如无 `child` 的 `SizedBox`），以及注释或字符串中的组件名 | 通过 |
| 自定义同名 Padding、DecoratedBox 等组件 | 通过 |

另用临时 Flutter 工程加载本地插件，分别分析合法写法与直接构造 Padding、DecoratedBox 的违规写法。断言合法工程分析成功，违规工程输出 `prefer_style_chain` 且退出码非零，验证插件挂载、warning 严重度和 `--no-fatal-infos` 下的阻断行为。将此用例纳入插件测试，CI 使用同一套 Flutter SDK 执行。

### lint 与 CI

沿用现有内置 lint。自定义 `style_lints` 的 `prefer_style_chain` 随 `flutter analyze --no-fatal-infos` 执行。架构守卫通过既有 `analyze` job 的 `flutter test test/arch` 执行，等价测试通过 `test` job 的全量 `flutter test` 执行，结果由 `ci-ok` 汇总。

在既有 `analyze` job 增加插件验证步骤，工作目录显式设为 `packages/style_lints`，依次执行 `dart pub get`、`dart format --output=none --set-exit-if-changed lib test`、`dart analyze` 和 `dart test`。步骤失败使 analyze job 和 ci-ok 失败。既有路径过滤包含 `packages/**`，插件单独改动也会触发验证。

### 验证矩阵

命令按表中目录执行。

| 改动面 | 目录 | 验证 |
| --- | --- | --- |
| 应用格式 | `app/` | `dart format --output=none --set-exit-if-changed lib test` |
| 应用静态分析 | `app/` | `flutter analyze --no-fatal-infos` |
| 扩展等价 | `app/` | `flutter test test/ui/common/style` |
| 写法约束 | `app/` | `flutter test test/arch` |
| 应用回归 | `app/` | `flutter test` |
| 插件依赖 | `packages/style_lints/` | `dart pub get` |
| 插件格式 | `packages/style_lints/` | `dart format --output=none --set-exit-if-changed lib test` |
| 插件静态分析 | `packages/style_lints/` | `dart analyze` |
| lint 正反例与挂载 | `packages/style_lints/` | `dart test`，含临时 Flutter 工程分析的退出码断言 |
| 页面效果 | `app/` | Windows、Web、Android 运行迁移页面，对比原配置下的效果，在 docs/testing/ 记录实际验证及缺失环境 |

## 五、验收

- 现有样式调用完成对应的链式迁移，配置值、默认参数、文字表现和组件行为与原写法一致。
- 每个迁移扩展的等价测试通过。
- 已迁移的写法有对应守卫，后续页面绕过扩展时测试失败。
- 插件测试通过，直接构造 Padding、DecoratedBox 会触发 warning 并使分析命令失败，合法写法与内部实现通过。
- 静态分析、架构守卫与回归测试通过，平台结果按实际执行情况记录。
