# Tasks

## 1. 设计

- [x] 1.1 确认以 exui 为基础，styled_widget 全部链式能力为必需范围，按需补充 exui 基础方法。
- [x] 1.2 明确原生属性保留、等价测试和按实际支持范围启用 lint 的要求。
- [x] 1.3 同步 proposal、design、spec 与映射表。

## 2. 依赖与 API 核对

- [x] 2.1 添加 exui 直接依赖，使用本地修正的 1.0.11，并移除 styled_widget 直接依赖。
- [x] 2.2 按 styled_widget 0.4.1 公开 API 核对完整映射，包含 TextSpan、动画选项、手势组合及每项参数语义，关联可调用实现与效果测试。
- [x] 2.3 核实当前 Container、ClipPath、IntrinsicWidth、IntrinsicHeight、Hero 补充候选的参数范围，确定选用项并登记对应方法、等价测试和 lint 条件。
- [x] 2.4 对 exui 丢属性或缺参数的必需能力补最小适配或定点修正，保留其余完整可用实现。

## 3. 能力补齐与迁移

- [x] 3.1 已将现有可等价表达的 Padding、DecoratedBox 与主要布局包装迁移到 exui，包含 common/surfaces。
- [x] 3.2 已迁移 Row、Column、Stack、Wrap 的适用列表构造。
- [x] 3.3 补齐 Text 与 Text.rich 的属性保留和连续链式调用，修正 textElevation 遗漏的缩放、语义标识与 hyphens 等字段。
- [x] 3.4 补齐 styled_widget 的 TextSpan 链式能力，保留 span 树与其他原生属性，并核对 Icon 扩展的属性保留。
- [x] 3.5 补齐 styled_widget 的动画能力、各方法动画参数和 onTapChange 手势组合。
- [x] 3.6 核对每处迁移的值、key、默认参数、主题表达式、组件顺序与行为，记录暂留原生构造对应的参数限制与待补项。

## 4. lint、测试与 CI

- [x] 4.1 已挂载 prefer_exui_chain，具备 Widget 包装、列表规则及独立插件测试。
- [x] 4.2 规则表按实际实现与等价测试收敛，结合参数类型、key、可空 child 与命名构造判断，覆盖 Hero.tag 和 Container.decoration 等合法输入边界。
- [x] 4.3 对 styled_widget 每项必需能力及选定 exui 基础方法补齐默认值、自定义参数、child、key 与树形顺序测试。
- [x] 4.4 文字测试验证连续修改后其他全部属性保持原值，动画与手势用 Widget 测试验证实际行为。
- [x] 4.5 插件逐项测试已启用规则的违规与合法替代写法、超出支持范围的原生参数和同名自定义类型，并验证真实 SDK 挂载及退出码。
- [x] 4.6 完整性检查对照 styled_widget 必需清单和选定 exui 基础方法，确认实现、效果测试和 lint 条件对应，必需缺项时失败。
- [x] 4.7 应用分析、插件格式检查、分析与测试已接入 CI，packages/** 改动会触发。

## 5. 文档与验证

- [x] 5.1 更新架构约定、提案、设计、规范、映射表与任务，已有验证结果保留在 docs/testing/。
- [x] 5.2 完成上述实现后，在 app/ 执行依赖解析、格式检查、flutter analyze --no-fatal-infos、样式测试、架构测试和全量 flutter test。
- [x] 5.3 完成上述实现后，在 packages/style_lints/ 执行 dart pub get、格式检查、dart analyze 和 dart test。
- [ ] 5.4 Windows、Web、Android 运行迁移页面，按相同配置核对视觉与交互，并记录实际结果或有环境证据的未运行原因。

本轮代码与自动检查已完成。5.4 已完成 Windows 当前页面检查，Web 已启动但界面检查被工具 URL 校验阻断，Android 构建失败于 dynamic_color 的 Kotlin 引用。三平台记录见 docs/testing/windows-ui-style.md、web-ui-style.md、android-ui-style.md，跨平台视觉验收继续保持未完成。
