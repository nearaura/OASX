# Proposal

## Why

现有界面通过嵌套 widget 和内联样式表达外观。本变更将这些写法迁移为统一的链式扩展，保留迁移前的配置值、默认值、文字效果和组件行为，并用测试及架构守卫约束后续代码。

## What Changes

- 在 `app/lib/ui/common/style/` 实现现有样式写法对应的扩展，页面统一使用扩展表达这些样式。
- 新增 `packages/style_lints` 分析器插件与 warning 级规则 `prefer_style_chain`，在 `flutter analyze` 中约束已迁移组件的链式写法。Padding、DecoratedBox 纳入首批，覆盖页面及材质包装层。
- 逐处按原组件、原参数、原顺序迁移，沿用现有固定值和主题取值表达式。
- 文字迁移逐项保留原字号、字重、颜色、内容、换行、省略、行数及其他属性。
- 每个扩展配等价测试，已迁移的构造写法配守卫，后续代码绕过对应扩展时测试失败。
- 移除当前 `lib/` 未使用的 `styled_widget`，更新依赖锁文件。
- 将样式守卫接入既有 `flutter test test/arch`，同步架构文档与验证记录。
- 插件提供独立的 lint 正反例及挂载测试，在插件目录执行 `dart test`，通过既有 analyze job 运行并汇入 ci-ok。

## Capabilities

### New Capabilities

- `ui-style` 提供链式样式写法、等价迁移测试及统一入口约束。

### Modified Capabilities

无。

## Impact

- 代码涉及 `app/lib/ui/` 的样式扩展与调用点、`app/test/ui/common/style/`、`app/test/arch/style_boundary_test.dart`、`packages/style_lints/` 分析器插件与 `app/analysis_options.yaml` 的 `plugins:` 挂载。
- 依赖涉及 `app/pubspec.yaml` 与锁文件，沿用已有 Flutter 组件和项目组件。
- 文档涉及 `docs/architecture.md`、能力清单与 `docs/testing/`。
- CI 涉及 `.github/workflows/ci.yml` 的 analyze job，增加插件依赖、格式、静态分析及测试步骤。
