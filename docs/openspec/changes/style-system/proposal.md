# Proposal

## Why

现有界面通过嵌套 widget 和内联样式表达外观。采用 exui 作为链式扩展基础，以 styled_widget 的全部链式能力作为必须覆盖的范围，再补充选定的 exui 常用基础方法。迁移保留现有配置值与原生特性。

## What Changes

- 页面继续通过 `package:exui/exui.dart` 使用 exui，版本以锁文件为准。
- 逐项盘点 styled_widget 支持的全部链式 API，包括 Widget、Text、TextSpan、Icon、列表、动画与手势组合。每项都有等价链式写法及测试，方法名可以不同。
- 优先复用 exui 的完整实现。缺少效果、参数或属性保留能力时，允许最小适配或定点修正，保留原生组件的效果与参数。
- 在映射表登记选用的 exui 基础补充方法及支持的参数范围，随方法一起补充等价测试和 lint 适用条件。
- 原有颜色、间距、圆角、字号、默认值、参数、组件顺序和文字行为保持不变。
- ThemeSurface、GlassSurface 等现有组件继续承担业务和材质职责。
- `prefer_exui_chain` 按已经完整实现并通过等价测试的方法及参数范围约束 `app/lib/ui/`。支持范围内统一使用链式写法。超出已支持参数范围的原生构造、业务组件与布局占位允许使用，并测试 lint 的报告与放行行为。
- 为迁移前后行为和 lint 正反例补充测试，并接入现有 CI。
- 移除当前 lib 未使用的 styled_widget 直接依赖。

## Capabilities

### New Capabilities

- `ui-style` 以 exui 为基础，完整覆盖 styled_widget 链式能力并补充选定基础方法，保持原生特性，通过测试和 lint 约束使用。

### Modified Capabilities

无。

## Impact

- 应用依赖与调用点包括 `app/pubspec.yaml`、`app/pubspec.lock`、`app/lib/ui/`。
- 测试与 lint 包括 `app/test/ui/`、`app/test/arch/`、`packages/style_lints/`、`app/analysis_options.yaml`。
- CI 与文档包括 `.github/workflows/ci.yml`、`docs/architecture.md`、能力清单与 `docs/testing/`。
