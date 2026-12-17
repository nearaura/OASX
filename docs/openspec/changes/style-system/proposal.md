# Proposal

## Why

现有界面通过嵌套 widget 和内联样式表达外观，写法分散，新增页面难以复用。采用 `exui` 作为统一的 Flutter 链式扩展库，利用它已有的广泛 API 覆盖布局、间距、装饰、裁剪、文字和交互写法，减少自维护的扩展代码。

## What Changes

- 将 `exui` 加入 `app/pubspec.yaml`，页面从 `package:exui/exui.dart` 使用其扩展。
- 逐项盘点 styled_widget 支持的链式 API，为每种原生 widget 效果提供新写法。方法名可以不同，优先使用 exui；exui 缺失时补最小适配，保证效果可表达。
- 对照现有调用点，使用 exui 中可对应的 API 迁移嵌套样式与布局写法，优先覆盖更多已有用法，不自行重写 exui 已提供的扩展。
- 按锁定版 exui 公开 API 建立完整等价写法映射；新增页面不再依赖逐个构造器补登记。
- 原有颜色、间距、圆角、字号、默认值、参数、组件顺序和文字行为保持不变。
- 保留 `ThemeSurface`、`GlassSurface` 等有业务和材质语义的现有组件，通过 exui 链接这些组件，不替换其内部行为。
- 添加 `prefer_exui_chain` lint，按完整等价映射检查 `app/lib/ui/` 中所有可由 exui 链式表达的原生写法（含 `Row`/`Column`/`Stack`/`Wrap` 列表构造与 Widget 包装），不采用出现一次再登记一条的方式。exui 无等价写法或固定豁免的业务组件、带 `key` 构造、无 child 占位不报。
- 为迁移前后行为和 lint 正反例补充测试，并接入现有 CI。
- 移除当前 lib 未使用的 `styled_widget`。

## Capabilities

### New Capabilities

- `ui-style` 统一使用 exui，保持现有 UI 行为，并通过测试和 lint 约束使用方式。

### Modified Capabilities

无。

## Impact

- 应用依赖与调用点：`app/pubspec.yaml`、`app/pubspec.lock`、`app/lib/ui/`。
- 测试与 lint：`app/test/ui/`、`app/test/arch/`、`packages/style_lints/`、`app/analysis_options.yaml`。
- CI 与文档：`.github/workflows/ci.yml`、`docs/architecture.md`、能力清单与 `docs/testing/`。
