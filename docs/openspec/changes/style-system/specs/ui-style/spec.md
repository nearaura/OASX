# Spec Delta

## Purpose

以 exui 为基础，完整覆盖 styled_widget 链式能力，并补充选定的 exui 基础方法。迁移保留原配置值、原生组件特性和用户可见行为，通过等价测试与 lint 约束使用。

## ADDED Requirements

### Requirement: 完整支持 styled_widget 链式能力

应用 SHALL 依赖锁定版本的 exui，并优先复用其公开 API。styled_widget 原有的全部链式能力 SHALL 有对应的新链式写法，包括 Widget、Text、TextSpan、Icon、List、动画选项与手势组合。方法名可以不同，效果及参数语义必须等价。exui 缺失效果、参数或属性保留能力时，SHALL 提供最小适配或定点修正。

#### Scenario: 任一原有链式能力有可用实现

- **GIVEN** styled_widget 0.4.1 公开 API 清单中的任一能力
- **WHEN** 检查新方案的映射、实现与测试
- **THEN** 该能力有可调用的 exui 方法、适配或修正实现
- **AND** 对应测试验证参数和原生效果
- **AND** 当前页面没有调用的能力也满足以上要求

#### Scenario: 动画和手势组合保持效果

- **GIVEN** 原能力使用动画参数或 onTapChange 与其他手势回调组合
- **WHEN** 使用新链式写法
- **THEN** 过渡参数、动画效果和回调行为与原能力一致

### Requirement: 补充选定的 exui 基础方法

项目 SHALL 在映射表登记选用的 exui 基础补充方法、参数范围、等价测试及 lint 条件。每个选用项 SHALL 按相同要求验证原生效果。本次选用 Container、ClipPath、IntrinsicWidth、IntrinsicHeight、Hero，按映射表的参数范围验证。

#### Scenario: 新增基础方法

- **GIVEN** 项目选用 styled_widget 必需能力之外的 exui 基础方法
- **WHEN** 将该方法加入支持范围
- **THEN** 映射表登记原生构造、链式方法和参数范围
- **AND** 等价测试验证原生效果，lint 测试覆盖适用与放行条件

### Requirement: 迁移保留原有值与原生特性

迁移 SHALL 保留固定值、默认值、主题与配置读取、调用点覆盖、key、child、组件顺序和用户可见行为。Text、Text.rich、TextSpan、Icon 的链式方法 SHALL 只修改指定属性并保留其他全部属性，支持连续调用。测试 SHALL 与迁移前的标准 Flutter 组件及参数对照。

#### Scenario: 包装顺序和参数保持一致

- **GIVEN** 原组件树包含 Padding、DecoratedBox 等多层包装
- **WHEN** 改为已支持的链式写法
- **THEN** 原参数、key、child 及组件树顺序完全相同

#### Scenario: 文字连续调用保持原属性

- **GIVEN** Text 或 Text.rich 设置了内容、span 树、样式及非默认属性
- **WHEN** 连续调用修改字重、颜色等属性的链式方法
- **THEN** 只改变明确指定的属性
- **AND** 原 key、缩放、对齐、换行、省略、行数、语义、宽度基准、行高行为、hyphens、选择颜色等属性保持原值

#### Scenario: 原生参数超出当前链式支持范围

- **GIVEN** 原生组件的某个参数或行为尚无完整等价链式写法
- **WHEN** 迁移该调用
- **THEN** 允许保留原生组件及全部参数
- **AND** 属于 styled_widget 必需能力的缺口仍在映射表和任务中标为待完成

### Requirement: lint 约束已完整支持的链式写法

项目 SHALL 提供 `prefer_exui_chain` analyzer 插件规则。规则 SHALL 依据已实现且通过等价测试的方法与参数范围报告原生写法，覆盖适用的 Widget 包装和列表构造。规则 SHALL 使用解析后的实际元素身份、参数类型与值判断等价性。严重度 SHALL 使 `flutter analyze --no-fatal-infos` 在违规时失败。

#### Scenario: 已有完整替代的原生构造被报告

- **GIVEN** 页面构造的 Flutter 组件及参数位于已经验证的链式支持范围
- **WHEN** 运行应用 lint
- **THEN** 输出 prefer_exui_chain 并提示可用方法，命令退出码非零

#### Scenario: 列表构造使用已支持的链式方法

- **GIVEN** Row、Column、Stack 或 Wrap 的参数位于已验证范围
- **WHEN** 运行 lint
- **THEN** 提示相应的 row、column、stack 或 toWrap 列表扩展

#### Scenario: 尚未支持的参数组合通过

- **GIVEN** 页面使用可空 child、命名构造或其他超出当前链式支持范围的参数组合
- **WHEN** 运行 lint
- **THEN** 允许该原生写法，保持其特性

#### Scenario: 业务组件与布局占位通过

- **GIVEN** 页面使用业务或材质组件、布局占位或同名自定义类型
- **WHEN** 运行 lint
- **THEN** 根据已登记的适用条件通过检查

### Requirement: 测试与 CI 验证支持范围

项目 SHALL 对照 styled_widget 必需清单和选定 exui 基础方法核对实现、等价测试和 lint 条件。lint 插件 SHALL 有独立测试，覆盖每个启用条目的正反例、参数边界、元素来源、多行、命名构造、列表与真实 Flutter 工程挂载。CI SHALL 运行应用分析、插件格式检查、插件静态分析、插件测试和应用测试，并通过 ci-ok 汇总。

#### Scenario: 必需能力缺失被识别

- **GIVEN** styled_widget 必需项缺少链式实现或效果测试
- **WHEN** 执行能力完整性检查
- **THEN** 检查失败，并保持对应任务为未完成

#### Scenario: lint 回归阻断 CI

- **GIVEN** lint 漏报已支持构造、误报合法参数组合或插件挂载失败
- **WHEN** CI 执行插件测试和应用分析
- **THEN** 相应检查失败并使 ci-ok 失败
