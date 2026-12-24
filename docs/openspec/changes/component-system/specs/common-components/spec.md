# Spec Delta

## Purpose

为 OASX 建立主题层之上的通用组件层：统一弹层、列表行、状态、反馈、布局动效与图形等可复用界面单元的形态、目录和依赖边界，并明确不引入声明式组件。

## ADDED Requirements

### Requirement: 组件定义与形态

系统 SHALL 把每个可显示的界面单元视为一个组件，并用唯一的公开 Widget 类或顶层函数提供；弹层、提示、确认等交互入口 SHALL 只有 `show*` / `confirm*` 函数入口。系统 SHALL NOT 新增组件基类、组件注册表或声明式组件协议。

#### Scenario: 新增一个通用组件
- **WHEN** 开发者向 `ui/common/component/` 新增一个可显示组件
- **THEN** 该组件有一个公开的 Widget 类或返回 Widget 的顶层函数；除 `show*` / `confirm*` 入口外，不自行调用 `showDialog` / `showModalBottomSheet`。

#### Scenario: 不引入声明式组件
- **WHEN** 出现解析模型输出或插件 JSON 组件树（dsh-ui 围栏、genui 方言、插件视图）的需求
- **THEN** 不纳入组件系统，不新增节点模型、解析器或渲染器。

### Requirement: 卡片内选项悬停

系统 SHALL 在带多个可点选项的卡片中按选项绘制悬停覆盖；悬停覆盖 SHALL 只铺满当前选项的槽位（含该选项分摊的卡片内边距与行间空隙），SHALL NOT 覆盖同卡其他选项。选项内行 SHALL NOT 再绘制行级 hover 填充；按下高亮与点击目标仍按各自区域处理。

#### Scenario: 设置分组卡片
- **WHEN** 设置页的多行分组卡片中某个选项被鼠标悬停
- **THEN** 浅色覆盖只铺满该选项槽位，同卡其他选项保持底色，不把整张卡片作为悬停区域

#### Scenario: 列表卡片
- **WHEN** 列表卡片中的某一行被鼠标悬停
- **THEN** 浅色覆盖只铺满当前行槽位，其他行保持底色

#### Scenario: 分区点击卡片
- **WHEN** 概览卡这类有多个独立点击区的卡片被鼠标悬停
- **THEN** 只高亮指针所在分区，另一分区保持底色

#### Scenario: 整卡点击卡片
- **WHEN** 卡片只有一个整卡点击区
- **THEN** 继续使用现有整卡 InkWell 的悬停反馈，不叠加第二层卡片级覆盖

### Requirement: 分层与依赖方向

系统 SHALL 维持 `ui/themes/` → `ui/common/` → `ui/<域>/` 的单向依赖：`ui/common/` 只依赖本目录、`ui/themes/` 与 `ui/` 外目录（含 `package:exui` 与 `ui/` 外的 state/l10n 等已登记依赖），不依赖任何业务域 `ui/<域>/`；`ui/common/style/` 只放 exui 缺口的薄适配，不承载组件逻辑与组件实现，不依赖任何组件文件、业务域或 `state/`；`ui/themes/` 不反向依赖 `ui/common/`；业务域之间不直接互引。

#### Scenario: 通用组件引用业务域
- **WHEN** `ui/common/` 下文件 import 任一业务域 `ui/<域>/`
- **THEN** 运行 `flutter test test/arch` 失败，并指出文件与违规边。

#### Scenario: 主题反向依赖组件
- **WHEN** `ui/themes/` 下文件 import `ui/common/`
- **THEN** 运行 `flutter test test/arch` 失败。

#### Scenario: 样式适配引用业务域
- **WHEN** `ui/common/style/` 下文件 import 任一业务域 `ui/<域>/`
- **THEN** 运行 `flutter test test/arch` 失败；引用 `state/` 或组件实现属于设计约束，评审检查。

### Requirement: 样式写法使用 exui 链式扩展

系统 SHALL 按已合入的 `style-system` 编写 `ui/common/` 与 `ui/<域>/` 的界面代码：以本地 `packages/exui`（`package:exui/exui.dart`）的链式方法为基础，覆盖 styled_widget 必需能力及选定的 exui 基础补充（映射表 `docs/openspec/changes/style-system/styled-widget-mapping.md`）。`prefer_exui_chain` 支持范围内的原生构造 SHALL 使用对应链式写法；支持范围外的参数组合 SHALL 允许保留原生构造并在映射表登记缺口。exui 缺口 SHALL 在 `ui/common/style/` 做薄适配（`style_gap.dart` / `style_animation.dart`）或修 `packages/exui`，并同步映射表、`app/test/ui/common/style/` 等价测试与 lint 条件。系统 SHALL NOT 另建样式框架或令牌体系。

#### Scenario: 支持范围内直接构造原生组件
- **WHEN** 通用组件或业务组件在 `prefer_exui_chain` 支持范围内直接写 `Padding(...)` / `DecoratedBox(...)` 等原生构造
- **THEN** `flutter analyze --no-fatal-infos` 报 `prefer_exui_chain` 并提示对应链式方法，命令退出码非零。

#### Scenario: 支持范围外与既有例外
- **WHEN** 代码使用可空 child、命名构造等超出支持范围的参数组合，或业务/材质组件（`ThemeSurface`、`GlassSurface`、`LiquidSurface`）、布局占位、同名自定义类型
- **THEN** `prefer_exui_chain` 放行，允许保留原生写法。

#### Scenario: exui 缺口
- **WHEN** 组件需要 exui 还没有等价写法或等价参数的效果（如 `animate` 作用域、部分手势组合、`TextSpan` 属性）
- **THEN** 在 `ui/common/style/` 做最小适配或修 `packages/exui`，在 `app/test/ui/common/style/` 补与原写法对照的等价测试、登记映射表并同步 lint 条件，再在组件中使用；不在组件文件里另造样式工具。

### Requirement: 通用组件目录与迁移处置

系统 SHALL 在 `catalog/common-components.md` 维护 dsh-Go `ui/common/` 全部 46 个文件及其公开组件的目录（组件、含义、OASX 落点与处置：并入现有入口 / 迁入 / 复用 / 不迁 / 延后），处置计数合计 SHALL 等于 46（并入 2、迁入 31、复用 2、不迁 2、延后 9）。处置为「迁入」的组件 SHALL 落到 `ui/common/component/` 子目录并按目录实现，不散落到 `ui/common/` 根层；处置为「并入现有入口」的 SHALL 并入既有唯一入口；处置为「复用」的 SHALL 直接 import `ui/themes/interaction/` 的实现、不复制同名类；处置为「不迁」的 SHALL 沿用 OASX 现有实现且不建占位；处置为「延后」的 SHALL NOT 提前创建空壳或占位类。`ui/common/` 根层的现有入口、外壳、导航与写法层文件保持原位，不因迁入而移动。复制 dsh-Go 源码 SHALL 逐文件保留 SPDX 与版权声明，并在 `THIRD_PARTY_NOTICES.md` 登记（仓库 AGPL-3.0，部分文件 MIT）。

#### Scenario: 调整组件处置
- **WHEN** 迁入、合并、延后或删除某个 dsh-Go 通用组件
- **THEN** 同步更新 `catalog/common-components.md` 对应行的处置与落点。

#### Scenario: 弹层与轻提示入口唯一
- **WHEN** 迁入 dsh-Go 的 `app_dialog`、`brief_notice`
- **THEN** 分别并入 `app_overlay.dart` 的 `showAppDialog` 与 `feedback.dart` 的 `showFeedback`，不新增同名或同职责的第二个入口；`app_sheet` 的弹层机制（route / 拖拽持有 / 短屏策略）不采用，现有 `showAppSheet` 保持实现与签名不变。

#### Scenario: 复用主题层已落地的组件
- **WHEN** 通用组件或展示页需要按压回弹（`Pressable`）或 UI 追踪（`UiTrace` / `uiTrace`）
- **THEN** 直接 import `ui/themes/interaction/` 的现有实现；`ui/common/component/` 中不出现同名副本，目录里这两项处置为「复用」。

#### Scenario: 处置计数自洽
- **WHEN** 审查目录的处置列
- **THEN** 各处置的文件数合计为 46，且「迁入」项与 `design.md` §4 的 `component/` 目录树逐文件对得上。

### Requirement: 主题令牌与动效接入

系统 SHALL 让通用组件只从 `ui/themes/` 读取颜色、圆角、形状与材质，并从 `AppMotion` 读取动效时长与档位，不在组件内硬编码这些值；系统或设置关闭动画时 SHALL 直接到终态。

#### Scenario: 关闭动画
- **WHEN** 系统请求减少动画或设置关闭动画
- **THEN** 通用组件的展开、淡入、按压与状态切换不播放动画而直接到终态，可点性与行为不变。

#### Scenario: 主题切换
- **WHEN** 明暗、配色或材质切换
- **THEN** 通用组件随主题变化，不保留旧配色或自建颜色常量。

### Requirement: 业务组件边界

系统 SHALL 把业务组件留在各自 `ui/<域>/` 内，不放入 `ui/common/`；只有去掉业务语义、可跨域复用的组件才允许上提到 `ui/common/`。

#### Scenario: 业务域想复用另一域的组件
- **WHEN** 某业务域需要另一业务域内的组件
- **THEN** 先把业务语义改成入参与回调并上提到 `ui/common/`，否则留在原域内，不跨域直接 import。

### Requirement: 业务组件清单

系统 SHALL 在 `catalog/business-components.md` 记录 dsh-Go `ui/` 41 个业务域（另有 `common` 通用目录）的职责与公开业务组件含义，作为各域实现时的参照，不要求逐类照搬。

#### Scenario: 某业务域开始实现
- **WHEN** 某业务域开始实现页面与专用组件
- **THEN** 先对照清单中对应域的组件含义，决定自建或上提到 `ui/common/`，不复制 dsh-Go 域间耦合代码。
