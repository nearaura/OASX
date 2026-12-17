# Design

## Context

本变更使用 `exui` 提供 Flutter 链式扩展。目标是充分使用该库已有 API 替代界面中的嵌套样式写法，不再维护一套与 exui 重复的自定义 Widget/Text 扩展。

迁移按现有代码逐处进行，原配置值、默认值、主题读取表达式、widget 顺序、文字属性和组件行为保持不变。

## Goals

- 使用 exui 已提供的链式 API，尽可能覆盖现有嵌套样式与布局包装。
- 为 styled_widget 支持的每一种原生 widget 效果提供新链式写法，避免迁移后能力缺失。
- 保留现有界面参数和表现，不借迁移改动设计值。
- 用等价测试确认迁移结果，并用 lint 约束 exui 已覆盖的直接构造写法。

## 一、依赖与 API 使用

应用依赖 `exui: ^1.0.11`，通过 `package:exui/exui.dart` 引入通用扩展。该库提供布局、padding、margin、尺寸、对齐、装饰盒、颜色盒、裁剪、透明度、手势、文字和图标等扩展。实施时以锁定版本的实际 API 为准，逐项核对方法签名和生成的 Flutter widget。

迁移不按最小 API 子集限制使用范围。凡现有写法有语义等价的 exui 方法，就使用该方法，包括但不限于 `paddingAll`、`paddingOnly`、`paddingSymmetric`、`margin`、`center`、`align`、`expanded`、`sizedBox`、`decoratedBox`、`decoratedBoxDecoration`、`coloredBox`、`clip`、`opacity`、`gesture`、文字与图标扩展。

同时从 `app/pubspec.lock` 对应的 styled_widget 版本源码/API 清单逐项盘点它支持的链式方法。每种方法都要映射到 exui 的等价 API 或新方案中的最小适配。方法名可以不同，但生成的 Flutter 原生 widget 效果与参数语义必须能表达并可测试。对照表必须无遗漏项。exui 未覆盖 styled_widget 原有的效果时，补只实现该缺口的薄适配，内部使用对应 Flutter widget，不复制 exui 已有能力。其他无法等价迁移的用法保留原组件，并由 lint 适用表排除。

调用点沿用当前值和表达式。固定值继续传原固定值，主题或配置读取继续使用原表达式。调用链顺序对应原 widget 树的包裹关系，确保 padding、装饰、裁剪与交互的先后不变。

`ThemeSurface`、`GlassSurface`、`LiquidSurface` 等组件承载材质或产品语义，继续由原组件负责行为。调用点可以将其结果继续链式包装。组件内部使用 exui 能表达的包装时也迁移，避免页面 lint 之外的旧写法长期残留。

## 二、现有代码迁移

逐目录检查 `app/lib/ui/` 中的直接构造和嵌套写法，建立“原构造器 → exui 方法”对照表。先覆盖 Padding、DecoratedBox，再根据实际调用扩展到 Center、Align、Opacity、SizedBox、Expanded、裁剪、文字、图标、手势等 API。

每一处迁移保留原参数，包括 key、padding、decoration、position、alignment、尺寸、回调和 child。对 exui API 不支持的原构造参数，选择能保留行为的 exui 组合；若不存在等价组合，则保留原 widget，不为追求链式形式改变行为。

Text 扩展迁移必须保留 Text 与 Text.rich 的内容、span 树、原 TextStyle 及所有非样式属性。对照 SDK 的 Text 字段测试 key、strut、对齐、方向、locale、换行、省略、缩放、行数、语义标识、宽度基准、行高行为和选择颜色。只在 exui API 能保持等价时替换文字样式构造。

不重写 exui 已提供的能力。对于 exui 与 styled_widget 都未提供等价 API 的场景，保留 Flutter 原生组件。对于 styled_widget 原有但 exui 缺失的链式效果，提供最小适配扩展，保证仍能链式表达同一原生 widget 效果。

## 三、代码质量管理体系

### 等价测试

测试先核对 styled_widget API 到新 API 的完整对照表无遗漏，再使用锁定的 exui API 或缺口适配，检查实际生成的标准 Flutter widget 和参数。每种迁移方法至少覆盖默认参数、现有调用点使用的参数、child 及组件顺序。文字测试比较迁移前后内容、样式和属性。对现有页面按相同配置对照视觉效果。

lint 规则表与等价测试 SHALL 一一对应：规则表覆盖的每个构造器或列表写法都有反例与合法替代用例，锁定版 exui 对应的写法不得只靠页面用到后才补测试。

测试文件放在 `app/test/ui/` 对应目录。测试值独立取自迁移前代码，不通过生产扩展自身计算期望值。

### 自定义 lint（style_lints）

保留独立 analyzer 插件 `packages/style_lints`，将规则改名为 `prefer_exui_chain`。

- 规则针对 `app/lib/ui/` 中锁定版 exui 提供可等价链式写法的全部 Flutter 原生写法，而不是只针对已经迁移或刚好用过的那几个构造器。按 analyzer 解析后的实际元素来源判定，处理 import 前缀、命名构造、多行构造与 `children` 列表写法。
- 覆盖范围 SHALL 包括：Widget 包装构造器（Padding、DecoratedBox、Center、Align、Expanded、Flexible、SizedBox、ConstrainedBox、ColoredBox、Opacity、ClipRRect、ClipOval、Positioned、SafeArea、FittedBox、GestureDetector 等）以及 `List<Widget>` 上可等价为 `row()` / `column()` / `stack()` / `toWrap()` 的 `Row` / `Column` / `Stack` / `Wrap` 构造；锁定版 exui 的其他等价写法同样纳入，不限于本清单。
- 规则表 SHALL 由锁定版 exui 公开 API 全量盘点得出，并与 `styled-widget-mapping.md` 保持对应。新增映射或升级 exui 时重新核对整表；禁止以“页面出现一次再补一条登记”的方式维护。规则表遗漏 exui 已覆盖写法即视为规则缺陷，由插件测试拦截。
- 插件不报告 exui 无从等价表达的原生组件、仅承担业务或材质语义的组件，以及明确的布局占位。豁免项只能是固定清单，并在映射表中写明原因，不得按调用点临时追加。
- lint 使用 warning 严重度，使 `flutter analyze --no-fatal-infos` 遇到违规时退出非零。IDE 与 CI 使用同一规则。

插件测试使用 `AnalysisRuleTest` 和 `test_reflective_loader`。正例覆盖 exui 链式调用、原生业务组件、固定豁免项、布局占位和自定义同名类型。反例覆盖完整规则表：每项构造器与列表写法的直接构造均需验证，包含多行、命名构造、`children` 列表和 import 前缀。另加规则表完整性测试，对照锁定版 exui 公开 API 清单确认无缺项，防止退回按使用点追加。额外的临时 Flutter 工程测试确认插件挂载、诊断文本和退出码。

### CI 挂载

复用 `.github/workflows/ci.yml`。应用 lint 与页面代码由 `flutter analyze --no-fatal-infos` 检查。插件自身在 `packages/style_lints/` 执行依赖解析、格式检查、静态分析和 `dart test`。架构及应用组件测试仍由现有 `flutter test test/arch` 和全量 `flutter test` 执行，由 `ci-ok` 汇总。

### 验证矩阵

| 改动面 | 目录 | 验证 |
| --- | --- | --- |
| 应用依赖与迁移 | `app/` | `flutter pub get` |
| 应用格式 | `app/` | `dart format --output=none --set-exit-if-changed lib test` |
| 应用 lint | `app/` | `flutter analyze --no-fatal-infos` |
| exui 等价测试 | `app/` | `flutter test test/ui` 与 `flutter test test/arch` |
| 全量回归 | `app/` | `flutter test` |
| 插件格式与分析 | `packages/style_lints/` | `dart format --output=none --set-exit-if-changed lib test`、`dart analyze` |
| styled_widget API 覆盖 | `app/` | 核对原 API 对照表无遗漏，并测试每项映射的 Flutter widget 效果 |
| lint 规则表全量覆盖 | `packages/style_lints/` 与 `app/` | 对照锁定版 exui 公开 API 校验规则表无缺项，逐项正反例与页面无违规写法 |
| lint 正反例与挂载 | `packages/style_lints/` | `dart test` |
| 页面效果 | `app/` | Windows、Web、Android 运行迁移页面，对照原配置并记录实际验证 |

## 四、验收

- styled_widget API 对照表无遗漏，每种原生 widget 效果都有新链式写法，映射到 exui 或最小缺口适配。
- 使用 exui 覆盖其已提供的样式和布局包装，不重复实现 exui 已有能力。
- 固定值、主题读取、默认参数、组件顺序、文字属性和用户可见行为保持迁移前状态。
- lint 按锁定版 exui 的完整等价映射覆盖全部可链式化的 Flutter 写法，不按调用点逐项补登记；豁免清单仅含固定且有据的项，合法的业务组件与布局占位通过。
- exui 等价测试、lint 插件测试、应用测试和 CI 全部通过。
- Windows、Web、Android 的运行情况如实记录。
