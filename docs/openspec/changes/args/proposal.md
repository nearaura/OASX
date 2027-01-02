# Proposal

## Why

OAS `solana` 的新 args 系统把参数定义从少量基础字段扩成了按 JSON Schema 描述的一组组件：`Input`（int、float、str、secret_str、file、path）、`InputArea`、`Slider`、`Switch`、`Button`、`Option`、`Options`、`Time`、`TimeDelta`、`DateTime`、`Cron`，字段还带 `title`、`description`、`icon`、`hide`、`depends`、`readOnly`、`writeOnly`、`default` 与数值/字符串约束；任务和分组本身也参与 schema 组装。来源为 `D:\Project\solana\OnmyojiAutoScript`（solana，`372ccc3d`）的 `oas/config/models/args.py`、`base.py` 与 `oas/config/show/debug_models.py`。

OASX 现在的参数主视图只有 `app/lib/ui/config/args_view.dart` 里的一个占位输入框，没有参数字段组件，也没有一份能持续增长的组件清单；已合入的 `component-system` 只解决通用组件，未覆盖表单字段、选择器、参数分组和参数写回。若直接开始写页面，容易把分组、字段行和每种字段控件分散在业务页里，遇到新 schema 类型时又只能临时拼装或静默丢弃。

因此先建立独立的 `args` 业务域，并在变更目录里维护一份覆盖全部已知类型、同时留出扩展位的组件清单；后续实现和新增字段都以这份清单为准。

## What Changes

- 新建业务域 `args`：生产参数页、字段组件与域内状态落在 `app/lib/ui/args/`（跨页状态按现有约定进 `state/args/`）。域内 UI 按 OAS 的对象模型拆为 `components/`（字段组件与分发）、`groups/`（分组/字段行 UI）、`tasks/`（任务级页面）和 `common/`（通用字段展示件），两个夹具 mainarea 入口留在域根目录；域内只允许向下引用，具体规则和守卫见 `design.md` §1、§3 与 `docs/architecture.md` §2.5。现有参数主视图从 `ui/config/` 迁入 `ui/args/tasks/`，路由路径 `/instances/:instanceId/argsview/:taskId` 与菜单入口保持不变。
- 两个夹具 mainarea（OAS 夹具、旧版兼容夹具）各自独立成页，参数主区都复用生产用的 `ArgsTaskView` 与分组/字段控件；不另建与生产 UI 不同的展示控件，也不建立原先规划的“参数组件”11 张卡页面。
- 分组卡默认展开、可折叠，交互参照旧 OASX 的 `ExpansionTileGroup` 语义但复用现有 `ExpandReveal`；在绝对屏幕宽度达到阈值（初始 1200 逻辑像素，不按宽高比）时，任务主区右侧显示常驻分组大纲，显示 schema 分组数量和标题列表，点击后展开并跳到对应分组，窄屏不显示。
- 新建 capability `args`：约定该域拥有参数设置页与参数组件，字段由 args schema 驱动；未知类型必须显式降级，不得静默消失。
- 在变更目录建立 `catalog/components.md` 作为组件清单唯一入口：按页面容器、字段控件、选择器、状态与动作、域内支撑分类，列出组件 ID、schema 触发方式、职责、计划和状态，并给出新增组件时必须同步的扩展步骤。清单一经确定只增不减：新增类型先登记再实现，删除类型只改状态，不复用旧 ID。旧 OASX 兼容不进入组件清单，单独写在 `compatibility.md`。
- 组件清单覆盖当前 schema 的全部 `type`/`input` 组合、18 个字段组件、选择器、字段元数据与状态；OAS 覆盖任务保留 `array`（`list[Time]`）、嵌套对象、动态分组实例（`targets@0` / `targets@1`）和 `depends` 条件样例，列表/对象编辑、动态分组管理、未知扩展键和一次性命令动作保留扩展位。
- `depends` 采用结构化显示条件数组：数组隐式 AND，每条条件为 `{field, op, value}`，不使用显式 `all` 节点；同组用裸字段名，同 Task 跨组用 `组字段名.字段名`，Task 作用域用 `task.group.<组字段名>.<字段名>`，不支持外部 Task 和动态组实例路径。OAS 作者侧用 `Depends.on(...)` 链式构造器生成条件，字段路径按订阅字符串原样写入 schema，不做字段对象 token 反查；OAS 只序列化条件，不校验字段存在性、操作符或值类型。OASX 按当前值计算显示，不级联、不持久化 active 状态，隐藏不改值，无法解析时保守显示。
- 复用 `ui/common/` 与 `ui/themes/`：分组展开用 `ExpandReveal`，底部选择器用 `showAppSheet` / `SheetTitleBar` / `SheetNavigator`，时间与时间间隔用居中的 `showAppDialog`，保存反馈用 `showFeedback`，样式遵循 `style-system` 的 exui 链式写法与现有主题令牌；不复制第二套通用组件。
- 字段标题与说明紧贴，说明自然换行，超过两行可展开；字段之间用留白区分，不加行分隔线。宽屏控件共用一列，文本输入统一左右边界，恢复默认箭头紧跟标题。
- 客户端执行 schema 约束校验（数值上下界、开区间、步进、字符串长度与正则），校验不通过时不写回并在字段内提示；OAS 服务端仍是最终校验依据，不是“只让服务端校验”。客户端校验规则只来自 schema，不复制业务规则。
- 建立 args 夹具契约：OAS 侧输出独立的 `args_schema.json` 和 `args_data.json` 两个产物，前者是 `DebugTask.model_json_schema()`，后者含 `version` / `task` / `values` / `cards`；生成器从模型生成并提交，OASX 用工具复制两个文件并校验来源、manifest 和各自哈希。`show-tmp` 是被忽略的临时输出，不得作为夹具真源。OASX 的夹具资源按来源分目录：`app/assets/fixtures/args/solana/` 放 OAS 新产物和 manifest，`app/assets/fixtures/args/legacy/` 放本地旧 OASX 形状夹具，不在根目录混放。UI 夹具的 `DebugTask` 改为 11 个组件类型分组，各 `input` 变体全部保留；`list[Time]`、嵌套对象、动态分组实例和 `depends` 的结构覆盖放到既有的 `DebugSecondTask`/独立覆盖任务，不作为第二个 UI 任务夹具。
- 在“主页 → 组件”下保留“参数夹具”mainarea：路由 `argsfixtureview`，加载 OAS 的 `solana/` schema/data 两个文件，通过生产用的 `ArgsTaskView` 渲染；夹具页的修改和重置走共享假数据接口，只在主区外提供数据接口切换和测试控件，不另写展示专用字段行为。分组来自 schema 的组件类型组，分组可折叠，宽屏在右侧显示分组大纲。
- 增加独立的“旧版兼容参数夹具”mainarea：路由 `argslegacyfixtureview`，读取 `legacy/args_legacy.json` 的本地旧 OASX 格式夹具，经 `ui/args/args_legacy_compat.dart` 转换后使用同一个 `ArgsTaskView`。旧夹具不从 OAS 生成，不伪装成新 OAS schema；旧数据没有的卡片/结构信息不补造。
- 数据契约是 args schema 与 data 同包，后续真实网络每次返回数据时同时提供两者；设置/重置后返回操作结果，客户端用现有 `showFeedback` 轻提示；成功时用返回的最新 schema/data 刷新，失败时不提供新快照，前端不修改数据。本变更不实现 WS/RPC 网络，也不接 `ConfigArg`；当前只实现输出假数据的假数据接口，输出假 schema/data 和假操作结果，成功返回更新后的假数据、失败不返回快照。
- 修改字段后先保存本地草稿，合法值发往数据接口；接口返回最新 schema/data 后，用最新值刷新对应控件。并发编辑时，旧请求的回显不得覆盖更新的本地草稿。
- 为旧 OASX 建立单向兼容层：转换代码落在 `ui/args/args_legacy_compat.dart`，旧 `getScriptTask`、`putScriptArg` 以及触发器和执行请求在边界转换为新 schema/values（夹具）和新动作；新 args 的 schema 解析、控件、状态和组件清单不识别旧类型。旧数据的内容是 args 新模型的子集，不建立第二套控件；细节只写在 `compatibility.md`。
- 本变更现在进入 apply：OAS 侧实现 `depends` 结构化条件、调整展示夹具 `DebugTask` 的分组组织和夹具生成器，提交 schema/data 两个产物及同步测试；数据包契约不变，网络接入不在本次范围。OASX 侧实现域骨架、契约、控件、写回状态、假数据接口、两个夹具 mainarea 和测试。域目录、schema 适配、控件实现、夹具生成与验证由 `tasks.md` 列出。

## Capabilities

### New Capabilities

- `args`：参数设置域的归属与边界、schema 到组件的分发、字段元数据与状态、数据接口与操作结果反馈、写回与重置、组件清单的完整性与可扩展性。

### Modified Capabilities

无。现有 `args-view` 只有标题占位，本变更实施后由 `args` 取代；归档时再处理该占位目录。

## Impact

规划与清单落在 `docs/openspec/changes/args/`，旧 OASX 兼容说明落 `compatibility.md`；实现阶段会新增 `app/lib/ui/args/`（按 `components/`、`groups/`、`tasks/`、`common/` 分目录并加域内守卫）、`app/lib/state/args/`、`app/test/ui/args/`、`app/assets/fixtures/args/solana/` 与 `app/assets/fixtures/args/legacy/` 及夹具校验，两个夹具 mainarea 共用生产 `ArgsTaskView`，并把参数页从 `ui/config/` 移出，路由与侧边菜单路径不变。写回动作是 `set` / `reset` / `group_reset`，不做任务级或卡片级重置；本变更由假数据接口承接这些动作，真实 `ConfigArg` 和网络后续接入。数据契约是 schema 与 data 同包、设置返回操作结果；展示/测试使用 OAS 侧生成器提交、OASX 工具复制的 `args_schema.json` / `args_data.json` 版本化夹具，夹具不冒充实时数据源。OAS 侧修改 `depends` 模型元数据、`oas/config/show/debug_models.py` 的 `DebugTask`、`oas/config/show/args_fixture.py` 的双产物生成和同步测试。不新增存储、不引入新依赖（`flutter_pickers`、`file_picker` 已在 `app/pubspec.yaml`）。文件/目录选择器若在实现阶段走平台通道，需按仓库规则另做 Windows/Android/Web 实机验证。
