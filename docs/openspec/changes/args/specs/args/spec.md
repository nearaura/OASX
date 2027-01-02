# Spec Delta

## Purpose

`args` 域负责 OAS 任务参数设置的界面：从 args schema 读取字段描述和元数据，按字段类型分发到对应控件，显示当前值，接受编辑并产生写回动作。本变更由假数据接口提供假数据，不接真实网络。它还要保留一份可增长的组件清单，使 OAS 后续新增字段类型时能按清单补齐，而不是在页面里临时拼接或忽略。旧 OASX 数据与动作的兼容只在独立兼容层处理，见 `compatibility.md`；本 capability 不识别旧 schema 类型。

## ADDED Requirements

### Requirement: 参数设置归属独立的 args 域

系统 SHALL 把参数主视图、参数字段组件和参数域内状态放在 `ui/args/`（跨页状态放 `state/args/`）；参数页 SHALL 不再由 `ui/config/` 或其他业务域持有。域内 SHALL 按 OAS 对象模型分为 `components/`（字段组件与分发）、`groups/`（分组/字段行 UI）、`tasks/`（任务级页面）和 `common/`（通用字段展示件）；两个夹具 mainarea 入口留在域根目录，生产参数页在 `tasks/`。路由 `/instances/:instanceId/argsview/:taskId` 和菜单入口 SHALL 保持不变。`ui/args/` SHALL 只引用本域、`ui/common/`、`ui/themes/` 和 `ui/` 外的公共目录，不直接引用其他业务域。域内依赖 SHALL 只允许根页面引用四个子目录，以及 `tasks/` → `groups/` → `components/` → `common/` 向下引用（可跨级）；同层可互引，禁止反向引用和子目录引用域根页面；根上的旧版兼容适配只由根页面或旧调用边界引用。

#### Scenario: 打开任务参数

- **WHEN** 用户从任务菜单进入 `instances/:instanceId/argsview/:taskId`
- **THEN** 页面由 `ui/args/` 的参数主视图渲染，并按实例与任务显示对应的参数分组

#### Scenario: 域间依赖

- **WHEN** 审查 `ui/args/` 与 `state/args/` 的 import
- **THEN** 不存在对其他业务域实现的直接引用，实例/任务等跨域数据通过 `state/` 或 `ui/common/` 的公共接口取得

#### Scenario: 域内目录依赖

- **WHEN** 审查 `ui/args/` 内各目录的 import
- **THEN** 根页面可以引用 `tasks/`、`groups/`、`components/`、`common/`；四个子目录只向下引用，禁止 `common/` 或 `components/` 反向引用上层，也禁止子目录引用域根页面或根上的 `args_legacy_compat.dart`

#### Scenario: 参数页迁移

- **WHEN** 参数主视图迁入 `ui/args/`
- **THEN** 旧 `ui/config/args_view.dart` 不再存在，路由仍指向 `ui/args/tasks/args_view.dart` 且路径不变

### Requirement: 字段由 args schema 驱动且类型完整

系统 SHALL 以 args schema 的 `type` / `input` 组合分发字段组件，并 SHALL 覆盖组件清单登记的全部当前组合：`Input` 的 int、float、str、secret_str、file、path，`InputArea` 的 str、secret_str，`Slider` 的 int、float，以及 `Switch`、`Button`、`Option`、`Options`、`Time`、`TimeDelta`、`DateTime`、`Cron`。每个字段 SHALL 显示其当前值，并保留 schema 携带的元数据和约束。

#### Scenario: 渲染每一种已支持字段

- **WHEN** 任务 schema 中出现清单登记的任一 `type`/`input` 组合
- **THEN** 页面为该字段渲染对应组件，显示当前值，且不会因为字段类型被跳过

#### Scenario: 值来自当前配置而不是默认值

- **WHEN** 字段同时有 `default` 和当前配置值，且两者不同
- **THEN** 字段显示当前配置值，默认值只作为重置参照和“是否改动”的比较基准

### Requirement: 未知类型必须显式降级

系统 SHALL 为无法识别的 `type`/`input` 组合渲染 `args.unknown-field` 降级组件：保留字段标题，显示原始类型和只读值，并给出客户端暂不支持的提示。未知字段 MUST NOT 被隐藏、替换为空白控件、导致页面崩溃，或在用户不知情时被修改。

#### Scenario: 出现新字段类型

- **WHEN** schema 包含当前客户端未实现的新 `type` 或 `input`
- **THEN** 该字段显示为只读降级项，其它字段仍可正常显示和编辑

#### Scenario: 解析单个字段失败

- **WHEN** 某个字段的 schema 不足以构造控件
- **THEN** 页面只把该字段显示为错误/降级状态，其它分组继续渲染

### Requirement: 组件清单完整且可持续扩展

系统 SHALL 在 `docs/openspec/changes/args/catalog/components.md` 维护组件清单，登记页面容器、字段控件、选择器、字段状态、域内支撑和扩展位。每个组件 SHALL 有稳定 ID、职责、触发方式和状态；清单 SHALL 是唯一的组件盘点入口。新增 schema 类型或元数据时，SHALL 先登记清单，再增加分发与实现，并补对应样例与测试；删除或不再支持时 SHALL 只改状态，不复用旧 ID。旧 OASX 兼容不属于组件清单，归 `compatibility.md`。

#### Scenario: 新增一种字段类型

- **WHEN** OAS 的 args schema 新增了一个类型或 `input`
- **THEN** 组件清单先出现该类型到组件的映射和落点，Dart 分发表有对应条目，且存在覆盖该类型的测试；在此之前它按未知类型降级

#### Scenario: 新增字段元数据

- **WHEN** 字段 schema 新增一个元数据键
- **THEN** 清单的元数据表先记录其处理方式，字段行统一处理该键，不只在某一个控件里单独分支

#### Scenario: 组件 ID 稳定

- **WHEN** 某个组件被替换或废弃
- **THEN** 原 ID 标记为废弃或替换，不把原 ID 重新分配给另一个组件

### Requirement: 夹具与 OAS schema 可验证地对齐

系统 SHALL 使用 OAS 侧提交的 args schema 和配置值产物生成展示与测试夹具。OAS 侧产物 SHALL 由可重复运行的生成器从 OAS 模型导出并提交，并由同步测试证明与 OAS 模型一致；OASX SHALL 用复制/校验工具把该产物同步到自己的资源目录，并记录 OAS commit 和内容校验。OAS 侧 SHALL 输出独立的 `args_schema.json` 与 `args_data.json` 两个 JSON，前者是 schema，后者包含任务当前值和展示用 `cards`；两个文件 SHALL 各自校验，OASX 加载器 SHALL 能分别报告 schema 或 data 的解析失败。OASX 入仓夹具 SHALL 按来源分目录：`app/assets/fixtures/args/solana/` 只放 OAS 新产物 `args_schema.json`、`args_data.json` 和 `args_fixture.manifest.json`，`app/assets/fixtures/args/legacy/` 只放本地旧 OASX 形状夹具 `args_legacy.json`；只有 `solana/` 的新产物拆成 schema/data 两个 JSON，旧夹具 SHALL 保持旧单文件响应形状；两类 MUST NOT 混放，根目录 MUST NOT 保留合并夹具。系统 MUST NOT 用手工复制 OAS 临时输出（如 `show-tmp`）的方式维护夹具。

UI mainarea 的展示夹具 `DebugTask` SHALL 把任务 group 按 11 个组件类型组织：`Input`、`InputArea`、`Slider`、`Time`、`TimeDelta`、`DateTime`、`Cron`、`Switch`、`Button`、`Option`、`Options`；`Input` / `InputArea` / `Slider` 的全部 `input` 变体 MUST 保留。`list[Time]` 数组、嵌套对象、动态分组实例（值用 `field@index` 地址）和 `depends` 条件样例（同组、跨组和 Task 作用域）SHALL 放在既有的 `DebugSecondTask` 或独立覆盖任务中验证，作为覆盖夹具而不是第二个 UI 任务夹具；OASX 的测试 SHALL 仍覆盖这些结构。夹具及其合成 schema 测试 SHALL 覆盖组件清单已登记的字段 `type` / `input` 组合和关键元数据场景，并 SHALL 包含每种已知数值/字符串约束及边界、Option/Options 的 string/int/float/bool 值、时间边界、隐藏/只读样例、会在常见宽度溢出的长说明和 `cards` 卡片数据。OAS 新增字段类型、输入组合或影响展示的元数据时，夹具校验 SHALL 失败，直到组件清单、分发、夹具和测试补齐；清单明确登记为预留的 `array` / 嵌套对象结构字段按 `args.unknown-field` 降级，不视为遗漏。

#### Scenario: OAS 提交产物更新

- **WHEN** OAS 提交产物与入仓夹具比较
- **THEN** 一致时校验通过；不一致时报出差异并要求更新夹具；OAS 模型与产物失配时由 OAS 侧同步测试失败

#### Scenario: 出现未登记的新类型

- **WHEN** OAS schema 出现组件清单尚未登记的 `type` / `input` 组合
- **THEN** 夹具校验失败并指出缺失的清单/分发项；实现补齐前该字段仍按 `args.unknown-field` 降级

#### Scenario: 夹具被手改

- **WHEN** 入仓夹具的内容或内容哈希与来源清单不一致
- **THEN** 校验失败，不能把被修改的快照当作与 OAS 对齐

#### Scenario: OAS 侧生成器与 OASX 工具链路

- **WHEN** OAS 侧模型增加字段范围或元数据
- **THEN** OAS 侧的同步测试要求重新生成并提交 `args_schema.json` 与 `args_data.json`；OASX 的复制/校验工具在任一夹具未更新或哈希不一致时失败，mainarea 和测试仍读取 `solana/` 下的同一对入仓夹具

#### Scenario: 夹具按来源分目录

- **WHEN** 审查 `app/assets/fixtures/args/` 的资源布局
- **THEN** `solana/` 只包含 OAS schema、data 和对应 manifest，`legacy/` 只包含旧 OASX 形状夹具；两个来源的文件不混放，根目录不再保留合并夹具

### Requirement: 夹具 mainarea 使用生产任务主区

系统 SHALL 在“主页 → 组件”下提供两个独立的夹具 mainarea：OAS 夹具页 `argsfixtureview`（`ui/args/args_fixture_view.dart`）和旧版兼容夹具页 `argslegacyfixtureview`（`ui/args/args_legacy_fixture_view.dart`）。两个页面的参数主区 SHALL 使用与生产参数页相同的 `ArgsTaskView`、分组列表/分组卡、字段行、字段控件和说明展示；MUST NOT 另建展示专用控件或把主区改成验收专用的字段行为。原先规划的“参数组件”页、`argscomponentsview` 和固定 11 张组件卡 MUST NOT 建立。

OAS 夹具页 SHALL 分别读取 `app/assets/fixtures/args/solana/args_schema.json` 与 `app/assets/fixtures/args/solana/args_data.json`，按 schema 的分组和字段顺序渲染，分组来自 `DebugTask` 的 11 个组件类型，`Input` / `InputArea` / `Slider` 的全部 `input` 变体都保留。字段可见性、隐藏选项、只读和仅写按生产语义处理：`hide` 字段不显示，隐藏的 `Option` / `Options` 成员不显示且不可选，只读字段可见但不可编辑，`writeOnly` 的数据接口当前值不显示、不回写。页面 MUST NOT 为隐藏字段或隐藏选项成员显示“隐藏”徽标或“隐藏”说明；隐藏选项成员的值可保留在状态中，但不回显其标题。夹具页的修改和重置 SHALL 通过共享假数据接口模拟。展示页 MAY 在内存中补充多行文本和选项图标样例，不修改同步的 schema/data 产物；页面外层 MAY 提供数据接口切换和夹具专用的测试控件，但 MUST NOT 改变主区的生产显示或交互语义，也 MUST NOT 冒充真实 `ConfigArg` 连接或实时数据。

旧版兼容夹具页 SHALL 读取本地的 `app/assets/fixtures/args/legacy/args_legacy.json`（旧 OASX 的 group/字段/值形状），经 `ui/args/args_legacy_compat.dart` 单向转换后交给同一个 `ArgsTaskView`；它 MUST NOT 从 OAS 生成，不补造旧数据没有的卡片、结构或选项元数据。两个页面 SHALL 有加载、空和失败可重试状态；OAS 页面加载失败时 SHALL 能区分是 schema 文件还是 data 文件的问题。

#### Scenario: 打开 OAS 夹具主区

- **WHEN** 用户从“主页 → 组件 → 参数夹具”进入页面
- **THEN** 页面读取入仓的两个夹具文件，并把组件类型分组、字段、当前值和元数据交给生产任务主区渲染；页面不请求 OAS 实时 schema

#### Scenario: 两个 mainarea 与生产共用主区

- **WHEN** 审查 OAS 夹具页、旧版兼容页和生产参数页的主区实现
- **THEN** 三个入口使用的是同一个 `ArgsTaskView` 和同一套分组/字段控件；夹具页没有为展示另建一套字段行为，也没有 11 张固定组件卡页面

#### Scenario: 夹具使用生产字段语义

- **WHEN** 夹具中出现隐藏字段、隐藏选项成员、只读字段或仅写字段
- **THEN** 隐藏字段不显示，隐藏选项成员不显示且不可选，只读字段显示但不可编辑，仅写字段初始为空且不显示数据接口当前值；页面不显示“隐藏”徽标；夹具页不为了展示而绕过这些规则

#### Scenario: 夹具加载失败

- **WHEN** schema 或 data 文件读取/解析失败
- **THEN** 主区显示可重试的失败状态，并指出失败的是 schema 还是 data；不把空值当作可编辑参数

#### Scenario: 旧版兼容主区独立运行

- **WHEN** 用户从“主页 → 组件 → 旧版兼容参数夹具”进入页面
- **THEN** 页面读取本地旧格式夹具，经兼容层转换后使用生产任务主区显示；页面不从 OAS 拉取数据，也不补造旧夹具没有的内容

#### Scenario: 夹具写回使用假数据接口

- **WHEN** 在任一夹具 mainarea 中修改合法字段
- **THEN** 页面先记录本地草稿，再由共享假数据接口接收动作、返回操作结果和更新后的假数据，控件据此刷新；该流程不建立 WS/RPC 连接、不接触真实 OAS

### Requirement: schema、数据与操作结果走统一数据接口

系统 SHALL 通过统一数据接口读取 args schema 和 data；schema MUST 与 data 同包，一次返回时 MUST 同时提供两者，MUST NOT 依赖另一次单独的 schema 获取动作。设置或重置后，接口 SHALL 返回操作结果，客户端 SHALL 用现有 `showFeedback` 轻提示成功/失败。本变更的数据接口 SHALL 由假数据接口实现：输出假 schema/data 和假操作结果；假接口 SHALL 接收 `set` / `reset` / `group_reset` 和分组批量写入，可在内存中保存/更新假值；成功时返回更新后的假 schema/data，失败时不返回快照。假接口 MUST NOT 建立 WS/RPC 连接或调用真实 `ConfigArg`；页面和控制器 MUST NOT 直接依赖假接口的具体实现。成功时客户端 SHALL 以接口返回的最新 schema/data 刷新，并按字段版本保留比响应更新的本地草稿；失败时接口不提供新快照，客户端 MUST NOT 修改当前数据，只显示操作结果。真实网络接入后续单独实现，并沿用 schema/data 同包和操作结果的契约。

#### Scenario: schema 与数据同包

- **WHEN** 客户端从数据接口取得一次参数数据
- **THEN** schema 与 data 在同一次返回中一起提供；客户端不需要另外获取 schema，也不把夹具 schema 冒充实时数据

#### Scenario: 设置后返回操作结果

- **WHEN** 字段 `set`、字段/分组重置完成
- **THEN** 数据接口返回操作结果；客户端用 `showFeedback` 显示成功或失败，字段校验错误仍在字段行内显示

#### Scenario: 设置成功刷新

- **WHEN** 一次设置或重置成功，并返回更新后的 schema/data
- **THEN** 客户端用最新数据刷新已确认值和显示值，合并其它字段变化，并保留比响应更新的本地草稿；`writeOnly` 返回的当前值不成为已确认值

#### Scenario: 设置失败不产生快照

- **WHEN** `set`、`reset` 或 `group_reset` 失败
- **THEN** 数据接口不返回新快照；客户端不修改当前数据，只保留失败前的值/草稿并显示操作结果

#### Scenario: 假数据接口输出假数据

- **WHEN** 开发、夹具页或测试使用假数据接口并修改参数
- **THEN** 假数据接口在内存中模拟设置或重置并返回操作结果；成功时返回更新后的假 schema/data，失败时不返回快照；不建立 WS/RPC 连接、不接触真实 OAS

### Requirement: 字段元数据与状态可见且一致

系统 SHALL 根据 schema 元数据处理字段的标题、说明、图标、`hide`、`readOnly`、`writeOnly`、默认值、约束、`required` 和选项元数据；`depends` 按本 capability 的独立显示条件要求处理。字段说明 SHALL 紧贴标题并按可用宽度自然换行；超过两行 SHALL 默认显示两行摘要并支持展开全文。字段图标 SHALL 只显示可识别的 schema `icon`，未提供时 MUST NOT 根据控件类型自动补图标。字段标签 MUST NOT 显示约束摘要、依赖表达式或只读／只写徽标。滑块 SHALL 以可操作范围和步进体现约束；文本输入不符合约束时 SHALL 在控件侧给出校验提示。`hide` 为真 SHALL 不显示字段；隐藏的 `Option` / `Options` 成员 SHALL 不显示且不可选，页面 MUST NOT 显示“隐藏”徽标；隐藏值可保留在状态中，但不显示其标题。`readOnly` SHALL 禁止编辑和写回。`writeOnly` 字段 SHALL 初始为空，不显示数据接口返回的当前值，不生成占位符或遮蔽符，不提供查看旧值的入口；数据接口的当前值 SHALL NOT 放进可编辑草稿、保留为字段的已确认值、当文本显示、复制、写日志或放进 diff；只有用户本次输入的新值可以形成草稿并写回，未编辑 MUST NOT 写回；写回成功后 SHALL 清空草稿、字段恢复为空，失败时保留用户输入。数据接口返回真实值、空值还是占位值，OASX SHALL 采用同一处理，不据此推断或回写旧密钥。Option 成员自身的 `readOnly` SHALL 作为成员元数据保留，不单独禁用字段选择。字段 SHALL 有加载、禁用、校验错误等状态，页面 SHALL 有加载、空和加载失败可重试状态。写回请求在途的 `pending` 状态 SHALL 只用于内部版本合并与并发控制，字段行 MUST NOT 显示旋转进度指示器或“保存中”文案。

可见的 `Option` / `Options` 成员 SHALL 在各自的选项项内显示可识别的成员 `icon`，支持本地命名图标及 `:name:` Emoji Shortcode，具体支持范围见[参数选项图标](../../catalog/icons.md)。缺失或无法识别时 SHALL 只显示原有选项文字，不占位、不显示原始图标字符串；字段图标 MUST NOT 作为成员图标的兜底。图标 MUST NOT 改变选项的值、可见性或选中状态。

#### Scenario: 选项图标可混排

- **WHEN** 同一个单选或多选字段包含已映射的命名图标、已支持的 Emoji Shortcode，以及未提供或无法识别的图标
- **THEN** 前两类在对应选项文字旁显示图标，后两类仅显示文字；选中状态独立于成员图标：单选通过高亮显示，多选通过标签的主题色显示且不附加对勾；提交的仍是成员原有的 `const` 值

#### Scenario: 只读字段

- **WHEN** 字段带 `readOnly: true`
- **THEN** 控件显示当前值但不可编辑，也不发出写回动作

#### Scenario: 仅写密钥

- **WHEN** 字段带 `writeOnly: true`
- **THEN** 数据接口返回的当前值不进入草稿、不成为已确认值、不以文本显示、不进入日志或复制内容；字段初始为空，不生成占位符或遮蔽符；只有用户本次输入的新值可形成草稿；未编辑不发出写回；写回成功后清空草稿并保持为空，失败时保留输入

#### Scenario: 隐藏字段与隐藏选项成员

- **WHEN** 字段 `hide` 为真，或 `Option` / `Options` 成员 `hide` 为真
- **THEN** 字段或成员不显示且不可选；页面不显示“隐藏”徽标；隐藏不修改或清空模型的当前值

#### Scenario: 长说明可展开

- **WHEN** 字段说明在可用宽度下超过两行
- **THEN** 标题下方显示两行摘要，点击可展开完整说明

#### Scenario: 只读字段与选项成员

- **WHEN** 字段 `readOnly` 为真，或 `Option` 成员的元数据带 `readOnly: true`
- **THEN** 字段级只读禁止编辑和写回；成员级只读只保留在成员描述中，不单独禁用整个字段的选项选择

#### Scenario: 加载与失败

- **WHEN** 参数数据仍在加载或加载失败
- **THEN** 页面分别显示加载状态或带重试的失败状态，不把空数据当作没有字段

### Requirement: `depends` 按结构化条件控制字段显示

系统 SHALL 按 schema 中字段的 `depends` 条件数组控制字段显示。`depends` 缺省或为 `null` 表示无依赖；出现时 MUST 是非空数组，数组为隐式 AND，不包含 `all` 节点；第一版不包含 `any` / `not` 逻辑节点。每条条件 SHALL 为 `{field, op, value}`，值使用 schema 的实际值而不是显示标题。路径规则：同组写裸字段名，同 Task 跨组写 `组字段名.字段名`，Task 作用域写 `task.group.<组字段名>.<字段名>`；路径只在当前 Task 内解析，MUST NOT 引用外部 Task，也不支持动态组实例路径。OAS 侧 SHALL 将条件原样写入 schema，MUST NOT 因字段不存在、跨组目标、操作符或值类型而改写或拒绝；路径语法不合法的声明可在构造时拒绝。

OASX SHALL 只在字段列表过滤时按当前显示值（`draft` 优先，否则 `confirmed`；`writeOnly` 只用用户草稿）求值，MUST NOT 修改字段值、可编辑性或服务端校验。求值 MUST NOT 读取字段是否可见，也 MUST NOT 级联；`hide: true` 优先。隐藏不修改或清空字段值，条件重新满足后按当前值重新显示。可见性是纯计算结果，MUST NOT 持久化 active/disabled 状态；OAS 服务端不按 `depends` 拒绝写入。无法解析的条件或当前客户端不认识的操作符 SHALL 保守显示（不隐藏字段）并保留原始数据。

#### Scenario: 同组多条件

- **WHEN** 字段的 `depends` 有两个同组条件，数组为隐式 AND，其中一个条件不满足
- **THEN** 字段不显示；两个条件都满足后按当前值显示；没有 `all` 节点参与协议

#### Scenario: 跨组引用

- **WHEN** 当前组字段依赖同任务另一个静态组的字段值，例如 `extra.switch`
- **THEN** 使用任务内组路径解析依赖；该引用不跨任务，也不把组类名当组字段名

#### Scenario: Task 作用域引用

- **WHEN** 条件路径为 `task.group.extra.switch`
- **THEN** 解析当前 Task 的 `extra` 组中的 `switch` 字段；不允许引用外部 Task

#### Scenario: 不支持的动态组实例路径

- **WHEN** 条件路径尝试引用动态组实例，例如 `targets@0.target_enabled`
- **THEN** OAS 拒绝生成该依赖；OASX 收到无法解析的条件时保守显示并保留原始数据

#### Scenario: 隐藏不级联

- **WHEN** 字段 A 依赖字段 B 的值，而 B 因自身 `hide` 或条件暂时不显示
- **THEN** A 仍读取 B 的当前值求值；隐藏不修改 B 的值，也不把 B 的可见性传给 A；字段自身 `hide: true` 时优先不显示

#### Scenario: 未知条件保守显示

- **WHEN** 客户端遇到当前版本不认识的操作符或无法解析的条件
- **THEN** 字段不被隐藏，原始条件数据保留，供后续版本解析

### Requirement: 客户端按 schema 校验约束

系统 SHALL 在字段提交写回前，按 args schema 中该字段实际携带的约束做客户端校验：数值的 `minimum` / `maximum` / `exclusiveMinimum` / `exclusiveMaximum` / `multipleOf`，字符串的 `minLength` / `maxLength` / `pattern`，以及必填、整数/浮点类型解析和枚举成员合法性。客户端 SHALL 在字段行内显示校验错误，并 MUST NOT 为未通过本地校验的值发出 `set`。客户端校验规则 MUST 来自 schema，不复制与 schema 无关的业务规则；OAS 服务端仍是最终校验方，服务端返回的约束错误 SHALL 按字段错误显示且保留用户输入。

#### Scenario: 数值约束

- **WHEN** 用户输入小于 `minimum`、大于 `maximum`、处于排他边界、不是 `multipleOf` 的倍数，或对 `int` 输入非整数
- **THEN** 字段显示对应错误，值不写回；改回合法值后可继续提交

#### Scenario: 字符串与正则约束

- **WHEN** 输入长度小于 `minLength`、大于 `maxLength`，或不匹配 `pattern`
- **THEN** 字段显示长度/格式错误，不发送 `set`，也不吞掉用户输入

#### Scenario: 本地校验失败不进入 pending

- **WHEN** 用户输入未通过 schema 约束
- **THEN** 字段保留该输入并显示错误，不发送 `set`，也不置 `pending`

#### Scenario: 数据接口补充校验

- **WHEN** 本地校验通过但数据接口的 `set` 返回约束错误
- **THEN** 字段显示数据接口返回的错误、保留当前输入，并在用户修正后允许再次提交

### Requirement: 编辑、写回与重置

系统 SHALL 通过 args 动作接口写回参数：字段级 `set`、字段重置 `reset` 和分组重置 `group_reset`；本变更由假数据接口承接这些动作，真实 `ConfigArg` 和网络接入后续单独处理。用户每次编辑 SHALL 先更新字段草稿、草稿版本和字段错误；本地校验不通过的输入 SHALL 保留在字段内，但 MUST NOT 置 `pending` 或发送 `set`。校验通过并真正发出 `set` 后，才为该字段记录请求版本并置 `pending`；`pending` SHALL 只由已发出的 `set` 驱动，输入或本地校验阶段 MUST NOT 置 `pending`；字段行 MUST NOT 显示旋转进度指示器或“保存中”文案。写回成功后 SHALL 以数据接口返回的最新 schema/data 为准，更新当前 schema、已确认值和显示值，并合并 `post_edit` 等附加事件；schema 中已移除的字段丢弃状态，仍有更新本地草稿的字段保留草稿；迟到的旧版本回显 MUST NOT 覆盖更新的本地草稿。`writeOnly` 字段例外：成功不显示返回的当前值，不把它存为已确认值，清空草稿并保持为空，失败时保留输入。写回失败 SHALL 保留用户输入并显示数据接口返回的错误。字段行 SHALL 提供字段重置入口；分组重置点击即执行，成功后 SHALL 用轻提示指明分组；系统 MUST NOT 提供任务级或卡片级重置入口或动作（`card_reset`）。重置成功后应用数据接口返回的数据，MUST NOT 在前端按字段默认值自行计算重置结果。夹具 `cards` 仅供展示。保存和重置结果 SHALL 通过现有 `showFeedback` 反馈，不新建第二套提示入口。

#### Scenario: 修改字段成功

- **WHEN** 用户修改一个可编辑字段且数据接口的 `set` 成功
- **THEN** 字段显示数据接口确认后的值，控件刷新到返回的值，页面合并返回的其它字段变化，并给出保存反馈

#### Scenario: 数据接口回显覆盖更新的本地值

- **WHEN** 同一字段已提交版本 1，用户又提交版本 2，之后版本 1 的回显才到达
- **THEN** 版本 1 不回写控件显示值；版本 2 的 pending/草稿继续保留，直到版本 2 的响应或失败处理它

#### Scenario: `post_edit` 影响其它字段

- **WHEN** 一次 `set` 成功且数据接口返回的数据包含其它字段的新值
- **THEN** 这些没有更新在途写回的字段刷新为新值；有更新在途写回的字段保留更新的草稿

#### Scenario: 修改字段失败

- **WHEN** 数据接口的 `set` 返回校验错误或操作失败
- **THEN** 用户输入不丢失，字段显示错误，页面不把本地值当作已保存值

#### Scenario: 重置字段

- **WHEN** 用户点击字段标签标题行右侧的重置入口
- **THEN** 调用字段 `reset`，成功后字段回到默认值并刷新控件；失败时数据接口不提供快照、当前值不变，并用 `showFeedback` 提示失败

#### Scenario: 重置分组

- **WHEN** 用户点击分组头的重置图标
- **THEN** 调用 `group_reset`，成功后该组字段回到默认值；失败时数据接口不提供快照、当前值不变，并用 `showFeedback` 提示失败

#### Scenario: 任务和卡片不提供重置

- **WHEN** 用户查看参数任务或夹具卡片
- **THEN** 不提供任务级或卡片级重置入口，仅保留字段与分组重置

#### Scenario: 取消选择器

- **WHEN** 用户打开日期、时间、选项或文件选择器后取消
- **THEN** 字段保持原值，不发出写回

### Requirement: 时间相关字段只用滚轮选择器

`Time`、`TimeDelta` 与 `DateTime` SHALL 显示当前值文字，不提供字符串输入；可编辑值在鼠标悬停时 SHALL 使用主题色并略微放大。点击 SHALL 用 `showAppDialog` 居中打开滚轮选择器，回显当前值而不是从底部弹出。`Time` SHALL 提供时、分、秒和「设为当前时间」，后者直接提交设备本地时间并关闭；`TimeDelta` SHALL 提供正负号、天、时、分、秒，不提供当前时间按钮。`DateTime` SHALL 提供年、月、日、时、分、秒和「设为当前时间」；日列 SHALL 按所选年月更新，超出当月时收至月末。三个选择器 SHALL 支持鼠标滚轮和左键拖动，同时保留触摸滚动。滚轮调整 SHALL 仅改变对话框草稿；确认才提交，取消、关闭和只读不写回。

#### Scenario: 一键使用当前时间

- **WHEN** 用户在 `Time` 或 `DateTime` 选择器点击「设为当前时间」
- **THEN** 立即按字段格式写回设备本地时间（`DateTime` 同时写入本地日期）并关闭对话框，不要求再次确认

### Requirement: 选择器与域内组件复用现有能力

系统 SHALL 把单选、多选、日期、时间、时间差和 Cron 编辑放在独立选择器中，通过现有弹层入口进入；选择器 SHALL 支持确认与取消两种退出。文件与目录字段 SHALL 使用与日期相同的无下划线路径文字入口；启用时鼠标悬停 SHALL 以主题色高亮并略微放大而不改变布局，点击整段文字 SHALL 用 `file_picker` 打开原生单文件或目录选择器。Web SHALL 通过同一入口打开应用手输模态；原生选择器不可用或不能提供路径时 SHALL 提示原因并提供同一手输模态。只读或禁用状态 MUST NOT 打开选择器。选择或手输确认后按现有校验立即提交路径字符串，取消不改值；不读取文件内容、不新增权限、不在页面拼绝对路径，根目录与权限由平台选择器负责。字段行、分组卡、展开动画、反馈和主题色 SHALL 复用 `ui/common/` 与 `ui/themes/` 的既有组件和令牌，不复制第二套通用组件或主题。分组卡是字段行的唯一卡片容器：字段行 MUST NOT 再套第二层卡片、描边或独立底色，组内字段之间 SHALL 仅用间距区分，不加分隔线；字段恢复默认 SHALL 用小尺寸、低强调箭头，紧跟标题文字右侧，MUST NOT 占用控件行尾。字段图标 SHALL 弱于分组图标；宽屏字段控件 SHALL 共用一列并与标签留出间距，文本输入统一左右边界，使用无填充的下划线，不绘制外框。开关 SHALL 紧凑显示，保持原点击区域和辅助功能语义，不附加“开／关”文字。`Button` SHALL 使用按钮而非开关，点击切换并提交持久的布尔选中状态。组头不新增主题色填充。

系统 SHALL 将参数页分组卡片的外边缘宽度限制在 `800` 逻辑像素以内，不计页面留白和右侧大纲。主内容列足够宽时卡片在列内居中；空间不足时 SHALL 随可用空间缩窄，不改变右侧大纲布局。

#### Scenario: 复用现有弹层与反馈

- **WHEN** 用户打开选择器或完成一次写回
- **THEN** 底部选择器复用 `showAppSheet` / `SheetTitleBar` / `SheetNavigator`，时间、时间间隔与日期时间使用 `showAppDialog`，写回反馈使用 `showFeedback`

#### Scenario: 主题变化

- **WHEN** 用户切换浅色/深色或配色
- **THEN** 参数页和字段组件随当前主题重绘，不持有自己的主题状态

#### Scenario: 窄屏与宽屏

- **WHEN** 同一参数页在窄屏和宽屏布局下显示
- **THEN** 卡片不超过 `800` 逻辑像素，空间不足时随主区缩窄；字段行按卡内可用宽度排布，标题、说明、控件和错误均可见且不被截断为不可操作

#### Scenario: 字段重置与视觉层级

- **WHEN** 宽屏参数页显示多个分组和可编辑字段
- **THEN** 页面标题、分组标题、字段标题依次形成清晰层级；字段重置图标位于字段标签标题行，不占控件行尾；宽屏控件有可读最大宽度，不拉满卡片

### Requirement: Cron 通过运行计划模态编辑

`Cron` 字段 SHALL 在参数行显示当前运行计划的自然语言摘要，并使用应用居中模态编辑。模态框正文的第一项 SHALL 是当前草稿的语义摘要，位于快捷按钮和表单之前，并随草稿更新。快捷按钮 SHALL 只提供「每天」「每周」「每小时」，与「重复方式」下拉共用同一选择；点击快捷按钮 MUST NOT 写回。基础模式 SHALL 只提供「每小时」「每天」「每周」「每月」，按所选周期显示每小时的第几分钟、每日运行时间、星期几（可多选）和运行时间、或每月几号和运行时间，不显示「每年」。每月所选日期在某月不存在时 SHALL 跳过该月，摘要 SHALL 说明此行为。

高级模式 SHALL 支持编辑原始五段式表达式；不能无损转换为基础模式的已有值 SHALL 按高级模式打开并保留原表达式。有效草稿 SHALL 仅在确认时写回；非法表达式 SHALL 提示且不写回，取消或关闭 SHALL 保留原值。

#### Scenario: 切换 Cron 快捷周期

- **WHEN** 用户在 Cron 模态中点击「每周」，选择周一、周三、周五和 `08:00`
- **THEN** 「重复方式」为「每周」，语义摘要在正文最上方更新为「每周一、三、五 08:00 运行」，参数值在确认前不变

#### Scenario: 月份没有指定日期

- **WHEN** 用户将重复方式设为「每月」并选择 31 日
- **THEN** 摘要提示没有 31 日的月份跳过，不将日期改成该月最后一天

#### Scenario: 打开现有按年表达式

- **WHEN** 用户打开已有的按年运行的五段式表达式
- **THEN** 模态按高级模式打开并保留原表达式，基础模式不提供「每年」

### Requirement: 分组 JSON 导入与导出

系统 SHALL 导出当前分组已确认的可编辑参数值为字段 ID 到值的 JSON 对象，并写入剪贴板；系统剪贴板确认写入成功后 SHALL 轻提示“已复制”。隐藏、只读、仅写及密码字段 MUST NOT 导出或批量导入。导入 SHALL 在模态窗口接收同格式的非空 JSON 对象；取消不写入，只更新列出的字段，组外字段或任一无效值 MUST NOT 导致部分写入。全部校验通过后 SHALL 只发一次组内批量写入，成功刷新，失败保留 JSON 并提示。

#### Scenario: 分组导出后重新导入

- **WHEN** 用户导出一个分组并将复制的 JSON 粘贴到同组导入弹窗，确认导入
- **THEN** 导出只复制已确认、可传输的字段；导入只写回 JSON 中列出的值，不改变其他组或未列出的字段

#### Scenario: 导入内容无效

- **WHEN** JSON 不是非空对象，含有组外或不可导入的字段，或字段值不符合 schema
- **THEN** 弹窗保留原文并显示错误，不写入任何字段

### Requirement: 分组可折叠且宽屏提供右侧分组大纲

系统 SHALL 让每个参数分组卡默认展开。分组头的图标、标题、标题区空白及折叠箭头 SHALL 切换展开/收起，折叠 SHALL 使用现有 `ExpandReveal`，MUST NOT 为此引入新的展开组件依赖。分组标题字号 SHALL 大于组内字段标题，分组图标和折叠箭头 SHALL 使用更大的尺寸与明确的主题色，与组内字段形成层级；分组头与字段内容之间 SHALL 有可见分隔。分组头右侧 SHALL 依序显示重置、导入、导出、展开或折叠；前三项 SHALL 与折叠点击区分离；字段行 MUST NOT 再套第二层卡片，组内字段之间使用间距区分。折叠状态 SHALL 按分组保持，不因页面重建而无故全部复位。

当且仅当屏幕宽度 `MediaQuery.sizeOf(context).width >= 1200` 时，任务主区右侧 SHALL 显示分组大纲；该判断是逻辑像素的绝对宽度，MUST NOT 使用宽高比，也不使用 `WindowLayout.forSize` 的比值。大纲 SHALL 显示当前 schema 的分组数量和分组标题列表，并作为标准文档大纲工作：主内容滚动、分组展开/收起或布局变化后 SHALL 根据当前视口位置更新当前分组并高亮对应大纲项；点击大纲项时若该分组处于折叠状态 SHALL 先展开，再滚动到分组位置，并把高亮切到目标分组；大纲自身 SHALL 随之滚动，保证高亮项可见。分组列表 MUST 来自 schema，不得写死 11 个组件项；大纲 MUST NOT 使用 `showAppMenu` 或右上角按钮；屏幕宽度小于阈值时 MUST NOT 显示大纲。1200 是集中定义的常量 `kArgsGroupNavMinScreenWidth`，后续可调整数值，但不得改成比例判断。

#### Scenario: 默认展开与折叠

- **WHEN** 参数主区首次显示分组
- **THEN** 每个分组默认展开；点击分组头的图标、标题、标题区空白或箭头后，用 `ExpandReveal` 收起，再点可恢复展开

#### Scenario: 重置不触发折叠

- **WHEN** 用户点击分组重置入口
- **THEN** 只处理重置，不切换该分组的展开状态

#### Scenario: 宽屏显示右侧分组大纲

- **WHEN** 屏幕宽度达到 1200 逻辑像素且主区有分组
- **THEN** 主区右侧显示大纲，显示 schema 中的分组数量和分组标题列表；不使用右上角按钮或弹层菜单

#### Scenario: 窄屏或窗口缩放

- **WHEN** 屏幕宽度低于 1200 逻辑像素，或窗口从宽屏缩到阈值以下
- **THEN** 右侧分组大纲不显示

#### Scenario: 大纲跟随滚动

- **WHEN** 用户向下或向上滚动任务主内容，使某个分组成为当前视口所在分组
- **THEN** 大纲高亮该项；当前项原本不在大纲可见区域时，大纲自动滚动使其可见

#### Scenario: 从大纲跳到分组

- **WHEN** 用户从右侧分组大纲选择一个当前已折叠的分组
- **THEN** 该分组先展开，随后滚动到其位置；目标分组可见，且高亮切到目标分组

#### Scenario: 从大纲跳到已展开分组

- **WHEN** 用户从右侧分组大纲选择一个已经展开的分组
- **THEN** 主内容滚动到该分组位置，并高亮该分组，不改变其它分组的折叠状态

#### Scenario: 大纲不使用比例判断

- **WHEN** 一个很窄但宽高比很高的窗口显示参数页
- **THEN** 仍按绝对宽度判断，不因宽高比大而显示右侧分组大纲

### Requirement: 组件清单覆盖预留扩展位

组件清单 SHALL 为夹具已覆盖、但尚未实现完整交互的结构保留扩展位：`array` / `list[T]` 编辑、嵌套对象编辑、动态分组实例管理、一次性命令动作和未知扩展键。保留项 SHALL 有 ID 和计划落点；已有夹具数据用于展示和能力验证，但在组件补齐前 MUST NOT 创建空壳编辑页面、假按钮或假装已支持写回。

#### Scenario: 出现列表或嵌套对象

- **WHEN** 夹具或 schema 输出 `array`/`list[T]` 或嵌套对象字段
- **THEN** 在编辑组件补齐前，该字段按 `args.unknown-field` 降级并显示原始类型和只读值；补齐后按清单中的扩展位实现

#### Scenario: 动态分组

- **WHEN** 任务包含动态分组 `field@index`
- **THEN** 已有实例通过 `args.group-instance` 显示；新增、删除、排序等动作等 OAS 提供对应动作后再启用
