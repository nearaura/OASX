# Tasks

## 1. 设计

- [x] 1.1 确认采用 exui，记录锁定版本、迁移边界及保持原行为的要求。
- [x] 1.2 设计 lint 的“Flutter 构造器到 exui 方法”映射和插件测试方式。
- [x] 1.3 同步 proposal、design 与 spec。

## 2. 依赖与 API 核对

- [x] 2.1 在 app/pubspec.yaml 添加 exui，运行 flutter pub get 并核对锁定版本。
- [x] 2.2 读取锁定版本公开 API，按现有 app/lib/ui/ 调用点整理原组件、exui 方法、参数和等价测试。
- [x] 2.2.1 从 app/pubspec.lock 对应版本的 styled_widget 源码/API 清单逐项盘点，建立完整的 styled_widget → exui 或缺口适配映射表，确认无原生 widget 效果遗漏。
- [x] 2.3 移除重复实现 exui 能力的 app/lib/ui/common/style/widget_style.dart 与 text_style.dart 及对应测试，调用点改用 exui；只为 exui 缺少但 styled_widget 原有的效果保留最小适配。

## 3. 迁移

- [x] 3.1 迁移所有可由 exui 等价表达的 Padding 和 DecoratedBox，包含 common/surfaces。
- [x] 3.2 按调用点扩展迁移到 exui 的 center、align、size、expanded、clip、opacity、gesture、文字和图标等可等价 API。
- [x] 3.3 保留 exui 无法等价表达的原生或业务组件，逐项确认未改变其参数和行为。
- [x] 3.4 迁移后核对 API 对照表无漏项，扫描 app/lib/ui/，确认没有重复实现 exui 已有能力的扩展；记录保留的 Flutter 原生写法及 exui 缺口适配。

## 4. lint、测试与 CI

- [x] 4.1 将 style_lints 的规则改为 prefer_exui_chain，规则表由锁定版 exui 公开 API 全量盘点生成，覆盖所有可等价替代的 Flutter 写法（Widget 包装与 `Row`/`Column`/`Stack`/`Wrap` 等列表构造），不得按页面出现一次再追加一条的方式维护。
- [x] 4.2 lint 以解析后的 Flutter 元素身份判断，覆盖多行、命名构造、`children` 列表与 import 前缀，不误报同名自定义组件、业务组件、带 key 构造与布局占位；豁免仅限固定清单并在映射表写明原因。
- [x] 4.3 补充 exui 链式调用的组件参数与树形顺序测试，文字测试对比原内容、TextSpan、样式和其他属性。
- [x] 4.4 更新 lint 插件正反例与临时 Flutter 工程挂载测试，覆盖完整规则表每项并补规则表完整性测试，验证实际诊断和非零退出码。
- [x] 4.5 更新 CI 中的 lint 名称与插件测试命令，确保 packages/** 改动会触发。
- [x] 4.6 将 `app/lib/ui/` 中尚未改用 exui 列表扩展的 `Column`/`Row`/`Stack`/`Wrap` 写法迁移或列入固定豁免，并确认 `flutter analyze --no-fatal-infos` 无 `prefer_exui_chain` 报告。

## 5. 文档与验证

- [x] 5.1 更新 docs/architecture.md、能力清单和 docs/testing/，记录 exui、覆盖边界及实际平台验证。
- [x] 5.2 在 app/ 执行依赖解析、格式、flutter analyze --no-fatal-infos、flutter test test/arch 和 flutter test。
- [x] 5.3 在 packages/style_lints/ 执行格式、dart analyze 和 dart test。
- [x] 5.4 Windows、Web、Android 运行迁移页面，对照原配置记录结果或未运行原因。
