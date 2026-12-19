# Design

## Context

本变更以 exui 为链式扩展基础，完整覆盖 styled_widget 支持的链式能力，并补充选定的 exui 常用基础方法。迁移按现有代码逐处进行，保留原配置值、默认值、主题表达式、组件顺序、文字属性和交互行为。

## Goals

- styled_widget 支持的每一种链式效果都有对应写法，方法名可以不同。
- 选用适合项目的 exui 基础方法，覆盖范围登记在映射表。
- 链式方法保留原生组件特性，调用时只修改明确指定的属性。
- 等价测试验证效果和参数，lint 约束已支持完整的调用。

## 一、依赖与 API 使用

应用通过 `package:exui/exui.dart` 使用 exui。app/pubspec.yaml 以 path 依赖 packages/exui，目录保留完整上游 1.0.11 源码与 LICENSE，定点修复属性和参数遗漏。采用本地依赖是为了让这些修复与应用、lint 和测试一起验证。

### styled_widget 必需能力

按 styled_widget 0.4.1 的公开 API 逐项建立对照，覆盖 Widget、Text、TextSpan、Icon、List 以及各方法的动画选项、回调组合和参数语义。当前页面没有调用的能力也要提供对应链式写法。完成条件是有可调用的实现和独立效果测试。

优先使用 exui 已能完整表达的实现。exui 缺少某种效果时，在 `ui/common/style/` 补薄适配。已有方法丢属性或参数范围较窄时，允许对该缺口做最小适配或定点修正。适配内部复用 exui 或对应原生 Flutter 组件。本次修正位于 packages/exui，缺口适配为 style_gap.dart 的 TextSpan、手势组合与 Widget 方法，以及 style_animation.dart 的原生动画包装。方法名和参数对应见映射表。

### exui 基础补充

在必需能力之外，按项目实际需要选用 exui 的基础方法。本次选用 Container、ClipPath、IntrinsicWidth、IntrinsicHeight、Hero，参数范围已核实并写入映射表。每项登记原生构造、链式方法、参数限制、等价测试和 lint 条件。后续新增基础方法沿用相同要求。

### 原生特性保留

链式包装保留 child、key、默认值和所有传入参数。方法的参数类型应能表达登记范围内的原生输入。对 exui 当前无法接受的原生输入，在支持补齐前允许沿用原生构造。

styled_widget 必需能力中的实现缺口保持为待办。调用点暂留原生构造时，在映射表记录尚缺的效果或参数以及对应任务。业务和材质组件继续承担自身职责，例如 ThemeSurface、GlassSurface 与 LiquidSurface。

## 二、现有代码迁移

依照映射表迁移 `app/lib/ui/` 与 `ui/common/surfaces/` 的嵌套写法，包括 Padding、DecoratedBox 和列表布局等。相同配置生成的组件树顺序、尺寸、颜色、边距、裁剪和交互保持一致。固定值继续使用原固定值，主题或配置读取继续使用原表达式。

Text 与 Text.rich 的样式方法只改变指定属性，其余属性完整保留。支持连续链式调用，保留 data 或 span 树、原 TextStyle、key、strutStyle、对齐、方向、locale、换行、省略、textScaleFactor 或 textScaler、行数、语义标签与标识、宽度基准、行高行为、hyphens 和选择颜色。TextSpan 与 Icon 的方法同样保留原对象其他属性。

动画适配验证参数变化后的过渡行为。手势适配验证回调组合，包括 styled_widget 的 onTapChange 与原回调共同使用的情况。优先保留原有调用行为。

## 三、代码质量管理体系

### 等价测试

styled_widget 必需清单中的每项能力都对应实现与测试。选用的 exui 基础补充方法也满足同样要求。测试将链式结果与直接构造的原生 Flutter 组件对照，覆盖默认值、自定义参数、child、key 和组件顺序。期望值直接来自原生构造或迁移前代码。

文字测试覆盖连续调用和非默认属性，确保改变一个样式属性后，其他属性保持原值。动画与手势通过 Widget 测试验证实际过渡和回调。原生输入超出链式方法当前支持范围时，测试确认 lint 放行。

测试位于 `app/test/ui/`。style_coverage_test.dart 从映射表读取 82 项必需能力及五项 exui 基础补充，对照具体效果测试的 tags。`app/test/arch/style_boundary_test.dart` 继续检查扩展定义位置和样式库依赖边界。原生构造是否应改为链式由 lint 判断。

### 自定义 lint（style_lints）

保留 `packages/style_lints` 的 `prefer_exui_chain` 规则。规则表对应 styled_widget 必需能力和选用的 exui 基础补充中，已经实现完整且通过等价测试的写法。

- 根据 analyzer 解析后的实际元素身份判断，支持 import 前缀、多行、命名构造和 children 列表。
- 结合实际参数与类型判断能否等价替换，包括 key、可空 child、Decoration 类型和 Hero.tag 类型等。
- 已支持范围内的原生构造报告对应链式方法。尚未支持的参数组合、业务或材质组件、布局占位以及同名自定义类型通过检查。
- styled_widget 必需能力尚缺实现时，映射表与任务保持未完成状态，补齐后同步等价测试和 lint 条件。
- 使用 warning 严重度，使 `flutter analyze --no-fatal-infos` 在违规时退出非零。IDE 与 CI 使用同一规则。

插件测试覆盖每个启用条目的违规构造、合法链式写法与参数边界。完整性检查对照 styled_widget 必需清单和已选用的 exui 基础方法，确认实现、效果测试和 lint 条件对应。临时 Flutter 工程测试验证真实 SDK 下的插件挂载、诊断文本和退出码。

### CI 挂载

复用 `.github/workflows/ci.yml`。应用执行 `flutter analyze --no-fatal-infos`、架构测试和应用测试。插件在 `packages/style_lints/` 执行依赖解析、格式检查、静态分析和测试，由 `ci-ok` 汇总。本地 exui 额外执行 flutter pub get、lib 格式检查及 flutter analyze --no-fatal-infos，其效果由应用样式测试验证。

### 验证矩阵

| 改动面 | 目录 | 验证 |
| --- | --- | --- |
| 应用依赖 | `app/` | `flutter pub get` |
| 应用格式 | `app/` | `dart format --output=none --set-exit-if-changed lib test` |
| 应用 lint | `app/` | `flutter analyze --no-fatal-infos` |
| 链式效果与属性 | `app/` | `flutter test test/ui/common/style` |
| 架构边界 | `app/` | `flutter test test/arch` |
| 全量回归 | `app/` | `flutter test` |
| 插件依赖 | `packages/style_lints/` | `dart pub get` |
| 插件格式 | `packages/style_lints/` | `dart format --output=none --set-exit-if-changed lib test` |
| 插件分析与测试 | `packages/style_lints/` | `dart analyze`、`dart test` |
| 能力覆盖 | 对照表与测试 | styled_widget 全部能力和选定 exui 基础方法对应实现、效果测试及适用的 lint 条件 |
| 页面效果 | `app/` | Windows、Web、Android 运行迁移页面，按相同配置核对并记录实际结果 |

## 四、验收

- styled_widget 全部链式能力都有等价实现和测试，包含 TextSpan、动画和手势组合。
- 选用的 exui 基础方法及其支持范围已登记并验证。
- 原配置值、默认值、主题读取、组件顺序、文字属性与用户可见行为保持原样。
- lint 只在已有完整等价链式写法时要求替换，对合法原生参数组合给出正确结果。
- 等价测试、插件测试、应用检查和 CI 通过，实际平台验证情况如实记录。
