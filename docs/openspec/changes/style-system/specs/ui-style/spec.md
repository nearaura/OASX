# Spec Delta

## Purpose

采用 exui 作为 Flutter 链式扩展库，尽可能替换可等价迁移的嵌套写法，并保持原配置值、文字表现和组件行为。通过等价测试和自定义 lint 约束使用方式。

## ADDED Requirements

### Requirement: 使用 exui 提供的链式扩展

应用 SHALL 依赖锁定版本的 exui，并从其公开入口使用扩展。styled_widget 原先支持的每种链式效果 SHALL 在新方案中有对应写法，方法名可以不同，但生成的原生 Flutter widget 效果及参数语义必须能表达并由测试验证。优先使用 exui 已有方法；仅对 exui 缺少的 styled_widget 效果提供最小适配扩展。不得重复实现 exui 已有能力。其他原生样式或布局包装在存在语义等价 exui 方法时 SHALL 迁移为链式调用。新方案无法等价表达的非 styled_widget 用法 SHALL 保留原组件。

#### Scenario: Padding 用 exui 方法表达

- **GIVEN** 原写法用 Padding 包裹 child
- **WHEN** exui 有匹配的 padding 方法
- **THEN** 调用点使用 exui 扩展，并保留原 padding、key 和 child

#### Scenario: 多种包装按原树顺序链接

- **GIVEN** 原组件树包含多个可由 exui 表达的包装
- **WHEN** 迁移为链式调用
- **THEN** 生成 widget 的嵌套顺序、参数和行为与原树一致

#### Scenario: styled_widget 的每种原生效果都有新写法

- **GIVEN** styled_widget 原有公开链式 API 清单中的任一方法
- **WHEN** 检查迁移对照表
- **THEN** 该方法映射到 exui API 或最小缺口适配
- **AND** 对应测试验证生成的 Flutter widget 类型与参数语义
- **AND** API 清单中不存在未映射项

#### Scenario: exui 无等价 API 时保留原组件

- **GIVEN** Flutter 组件的某个参数或行为不能由锁定版 exui 等价表达
- **WHEN** 迁移该调用
- **THEN** 保留该原生组件及其参数，不改变行为，也不新增重复的自定义扩展

### Requirement: 迁移保留原有值与文字行为

迁移 SHALL 保留固定值、默认值、主题与配置读取、调用点覆盖、组件顺序和用户可见行为。Text 与 Text.rich SHALL 保留原内容、span 树、TextStyle 和其他全部属性。测试 SHALL 与迁移前的标准 Flutter widget 及参数对照。

#### Scenario: 现有样式参数不变

- **GIVEN** 原组件使用现有间距、颜色、圆角、位置或尺寸
- **WHEN** 使用 exui 的对应扩展迁移
- **THEN** 生成组件的值与原组件完全相同

#### Scenario: 文字迁移保持属性

- **GIVEN** 原 Text 或 Text.rich 设置了内容、样式及非默认属性
- **WHEN** 迁移为 exui 提供的文字扩展
- **THEN** 内容、span 树、字号、字重、颜色、对齐、缩放、换行、省略、行数、语义及其他属性保持相同

### Requirement: lint 全覆盖 exui 可等价替代的写法

项目 SHALL 提供 `prefer_exui_chain` analyzer 插件规则。规则 SHALL 基于解析后的 Flutter 组件与列表写法，按锁定版 exui 公开 API 的完整等价映射报告所有原生写法，包括 Widget 包装构造（Padding、DecoratedBox、Center、Align、Expanded、Flexible、SizedBox（带 child）、ConstrainedBox、ColoredBox、Opacity、ClipRRect、ClipOval、Positioned、SafeArea、FittedBox、GestureDetector 等）以及可等价为列表扩展的 `Row`、`Column`、`Stack`、`Wrap` 构造。规则表 SHALL 随锁定版 exui API 全量维护，不得以“页面用到一次再补一条登记”的方式逐项追加；遗漏 exui 已有等价写法 SHALL 视为规则缺陷。规则严重度 SHALL 使 CI 的 `flutter analyze --no-fatal-infos` 在违规时失败。

#### Scenario: 可替换的原生构造被报告

- **GIVEN** 页面直接构造规则表中的任一组件，例如 Padding、DecoratedBox、Center、Expanded、SizedBox（带 child）或 Column
- **WHEN** 运行 `flutter analyze --no-fatal-infos`
- **THEN** 输出 `prefer_exui_chain` 并提示锁定版本中可用的 exui 方法，命令退出码非零

#### Scenario: 列表构造被报告

- **GIVEN** 页面直接构造带 `children` 的 `Row`、`Column`、`Stack` 或 `Wrap`
- **WHEN** 运行 lint
- **THEN** 输出 `prefer_exui_chain` 并提示 `[...].row()`、`[...].column()`、`[...].stack()` 或 `[...].toWrap()`

#### Scenario: 规则表完整覆盖

- **GIVEN** 锁定版 exui 提供等价写法的某种 Flutter 原生写法
- **WHEN** 执行插件规则表完整性测试
- **THEN** 该写法必须在规则表与正反例测试中有对应项，缺项时测试失败

#### Scenario: 豁免项与无等价写法通过

- **GIVEN** 页面使用 exui 无等价写法的 Flutter 组件、带 `key` 无法等价的构造、业务组件或无 child 的尺寸占位
- **WHEN** 运行 lint
- **THEN** 不报告 `prefer_exui_chain`；豁免项仅能来自固定且写明原因的清单

#### Scenario: 同名自定义类型通过

- **GIVEN** 页面构造同名但不是 Flutter SDK 类型的自定义组件
- **WHEN** 运行 lint
- **THEN** 不报告 `prefer_exui_chain`

### Requirement: lint 测试和 CI 执行插件验证

插件 SHALL 有独立测试，覆盖完整规则表的正反例、元素来源、多行及命名构造、列表构造、豁免项与插件挂载，并校验规则表相对锁定版 exui 公开 API 无缺项。CI SHALL 运行应用 lint、插件格式检查、插件静态分析、插件测试和应用测试，并通过 `ci-ok` 汇总。

#### Scenario: lint 插件回归阻断 CI

- **GIVEN** 插件漏报规则表中的构造、规则表遗漏 exui 等价写法、误报业务类型，或插件挂载失败
- **WHEN** CI 执行应用静态分析和插件测试
- **THEN** 相应检查失败并使 `ci-ok` 失败
