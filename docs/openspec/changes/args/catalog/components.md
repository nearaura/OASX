# args 域组件清单

> **唯一入口**：args 域需要哪些组件只看这份文件；实现、测试、评审都以本表的 ID 为准。不得在页面或另一个文档里另建一份组件表。
>
> **来源**：`D:\Project\solana\OnmyojiAutoScript`（solana，`372ccc3d`）的 `oas/config/models/args.py`、`base.py`、`groups.py`、`tasks.py`、`show/debug_models.py`、`show-tmp/*_schema.json`、`backend/topic/config.py` 的 `ConfigArg` 动作；旧 QML `module/gui/qml/Component/Args.qml` 只作交互参照，其类型定义见 `compatibility.md`。
>
> **范围**：当前新 schema 已确认的 18 个字段控件、页面/分组/字段容器、选择器、元数据、字段状态与写回/重置动作，以及列表、嵌套对象、动态分组、`depends`、数据接口/假数据接口和未知类型。OAS 展示夹具的 `DebugTask` 组按 11 个组件类型组织；`list[Time]`、嵌套对象、动态分组实例和 `depends` 样例在 OAS 覆盖任务中保留，不作为 UI 夹具分组。`depends` 作为字段显示条件已确认；列表/对象编辑和动态分组管理仍按扩展位维护。本变更只实现假数据接口，不实现 WS/RPC 网络。旧 OASX 数据与动作兼容只在 `compatibility.md` 定义，不进入本清单。
>
> **当前规模**：18 个字段控件，以及页面容器、选择器、字段状态、元数据与域内支撑条目。条目数见各表，不是上限；新增行按下面的规则追加。
>
> **状态**：`必需` = 新 args schema 已确认；`预留` = 扩展位，组件或交互尚未实现（夹具可能已经有生产者）；`域内支撑` = 非视觉但 args 域必须有的适配/数据/动作；`已实现` = 已落地并通过验证。`落点` 是计划文件，apply 阶段可按实现细分，但 ID 不改。
>
> **目录归类**：`ui/args/` 按 OAS 对象模型分 `components/`（字段组件、选择器/编辑弹层和分发）、`groups/`（分组/字段行 UI）、`tasks/`（任务级 UI）、`common/`（通用字段展示件）；两个夹具 mainarea 入口留在域根目录。夹具资源再按来源分 `assets/fixtures/args/solana/`（OAS 新产物）和 `assets/fixtures/args/legacy/`（本地旧 OASX 形状）。目录和依赖守卫以 `design.md` §1、§3 与 `docs/architecture.md` §2.5 为准。

## 0. 维护与扩展规则

1. **先登记再实现**：新的 schema `type` / `input`、字段元数据、选择器或字段状态出现时，先在本文件加行或补元数据表，再改 Dart 分发表与控件；没有本表条目和测试的类型不算完成。
2. **ID 稳定**：ID 形如 `args.<类>.<名字>`；新增用新 ID，替换/废弃只改状态并保留旧行，不复用 ID。
3. **未知类型不丢**：没有分发项的组合一律走 `args.unknown-field`；不得静默隐藏、渲染空白或把值当已支持字段提交。
4. **状态随实现变化**：实现后把对应行从 `预留` / `必需` 改成 `已实现`；预留项在设计阶段只占位，不建空壳页面。
5. **元数据统一处理**：`hide`、`depends`、`readOnly`、`writeOnly`、约束、i18n 的处理写在字段层和元数据表，不在每种控件里各写一套。
6. **表是盘点，不是规范**：交互行为以 `specs/args/spec.md` 和 `design.md` 为准，本表负责“有哪些、从什么触发、落在哪”。

## 1. 页面与容器

| ID | 组件 | 触发 / 职责 | 关键形态 | 计划落点 | 状态 |
|---|---|---|---|---|---|
| `args.page` | ArgsPage | 路由 `instances/:instanceId/argsview/:taskId` 的页面外壳；承接实例/任务上下文 | 使用共享的 `ArgsTaskView`；加载/空/失败态由任务主区展示 | `ui/args/tasks/args_view.dart` | 必需 |
| `args.task-mainarea` | ArgsTaskView | 生产参数页、OAS 夹具 mainarea、旧版兼容 mainarea 共用的任务主区：任务标题、右侧分组大纲、分组列表、加载/空/失败状态 | 不写字段类型分支；只装配分组/字段控件；宽屏时主区右侧显示大纲，窄屏隐藏；主区外观和交互不因夹具用途改变 | `ui/args/tasks/` | 必需 |
| `args.group-list` | ArgsGroupList | 按任务 schema 顺序列出参数分组，动态分组按实例展开 | 分组间 24 间距；页面内边距 16；组内字段间距 12；空分组显示为空态；隐藏字段不影响分组自身 | `ui/args/groups/` | 必需 |
| `args.group-card` | ArgsGroupCard | 单个参数分组卡片；默认展开，标题区与箭头可折叠 | 复用 `ExpandReveal`；分组标题区（含图标、标题与空白）及右端箭头可点击，标题使用更大字号、图标更大且与组内字段形成层级；右侧按重置、导入、导出、折叠排列，前三项有独立点击区；组内字段不套卡片，只用间距区分 | `ui/args/groups/` | 必需 |
| `args.group-nav` | ArgsGroupOutline | 屏幕很宽时任务主区右侧的分组大纲 | 只在绝对屏幕宽度 ≥ 1200 时显示；显示 schema 分组数量与标题列表；主内容滚动时按当前视口高亮当前分组，点击分组时展开折叠组并滚动到目标、同步高亮；当前项自动滚入大纲可见区；不使用 `showAppMenu`、不是右上角按钮；窄屏不显示 | `ui/args/groups/` | 必需 |
| `args.group-instance` | ArgsGroupInstance | 动态分组的一个实例，地址为 `field@index` | 显示已有实例，标题带实例序号；覆盖夹具的 `targets@0` / `targets@1` 按任务字段顺序展开 | `ui/args/groups/` | 已实现 |
| `args.group-instance.manage` | ArgsGroupInstanceManage | 动态分组实例的新增 / 删除 / 排序 | 等 OAS 提供对应动作后再启用；不得构造假按钮 | `ui/args/groups/` | 预留 |
| `args.field-list` | ArgsFieldList | 分组内字段序列；按 `hide` 和 `depends` 条件过滤 | 保持 schema 顺序；不因某字段解析失败丢弃其它字段 | `ui/args/groups/` | 必需 |
| `args.field-row` | ArgsFieldRow | 一个字段的完整行：标题/说明/图标 + 控件 + 错误 + 字段重置 | 字段行是分组卡内的内容，不再套第二层卡片、描边或独立底色；组内字段之间用间距区分；窄屏纵向、宽屏横向；宽屏控件共用一列（列上限 560），文本输入左右边界统一，标签与控件留 28 间距；文本输入使用无填充的下划线；字段重置图标由字段标签承载，不在控件行尾放置 | `ui/args/groups/` | 必需 |
| `args.field-label` | ArgsFieldLabel | 字段标题、说明、图标的统一展示，承载字段重置入口 | `title` / `description` / `icon`；字段图标弱于分组图标；字段重置图标浅色低强调、紧跟标题文字右侧；i18n 引用解析；说明紧贴标题并自然换行，超过两行可展开；图标来自可选 schema 元数据，不为缺省图标占位；说明中的原始换行字面量、键缺失回退；不显示约束、依赖表达式或只读／只写徽标 | `ui/args/common/` | 必需 |
| `args.list-field` | ArgsListField | `array` / `list[T]` 字段，例如 `list[Time]` | 增删、排序、逐项编辑；覆盖夹具已有 `list_time`，编辑组件未实现前按未知字段降级 | `ui/args/components/` | 预留 |
| `args.object-field` | ArgsObjectField | 嵌套对象 / 内嵌分组的字段预览 | 递归字段列表；覆盖夹具已有 `nested_obj`，编辑/展开组件未实现前按未知字段降级 | `ui/args/components/` | 预留 |
| `args.unknown-field` | ArgsUnknownField | 未识别 `type` / `input` 的降级字段 | 保留标题；显示原始类型和只读值；提示“当前客户端不支持”；不写回 | `ui/args/components/` | 必需 |
| `args.page.fixture-view` | ArgsFixtureView | “主页 → 组件 → 参数夹具”mainarea（路由 `argsfixtureview`）；加载 `solana/args_schema.json` 与 `solana/args_data.json` 两文件 | 使用共享 `ArgsTaskView`；组来自 `DebugTask` 的 11 个组件类型，字段按 schema 顺序；隐藏/只读/仅写按生产语义；修改和重置走共享假数据接口；外层只放数据接口切换和夹具测试控件；不冒充实时数据 | `ui/args/args_fixture_view.dart`；菜单 `ui/submenu/menu_data.dart` | 必需 |
| `args.page.legacy-fixture-view` | ArgsLegacyFixtureView | “主页 → 组件 → 旧版兼容参数夹具”mainarea（路由 `argslegacyfixtureview`）；加载 `legacy/args_legacy.json` 本地旧格式夹具 | 使用同一个 `ArgsTaskView`；经 `ui/args/args_legacy_compat.dart` 转换；旧数据没有的卡片/结构/选项元数据不补造；不请求 OAS 数据 | `ui/args/args_legacy_fixture_view.dart`；菜单 `ui/submenu/menu_data.dart` | 必需 |

## 2. 字段控件（`type` / `input` 分发）

`Input`、`InputArea`、`Slider` 必须同时匹配 `type` 和 `input`；其余类型只匹配 `type`。每个已登记组合在 Dart 分发表中必须恰好有一项。控件实现落点在 `ui/args/components/`，一个 OAS 组件一个文件；分发注册表和字段行分别归 `components/`、`groups/`。

| ID | schema `type` | schema `input` | 组件 / 职责 | 关键约束与状态 | 状态 |
|---|---|---|---|---|---|
| `args.input.int` | `Input` | `int` | 单行整数输入 | `minimum` / `maximum`；只读、禁用、错误；服务端为准 | 必需 |
| `args.input.float` | `Input` | `float` | 单行浮点输入 | `minimum` / `maximum`；小数解析按字段 locale，不丢精度 | 必需 |
| `args.input.str` | `Input` | `str` | 单行字符串输入 | `minLength` / `maxLength` / `pattern`；空串与未设置区分 | 必需 |
| `args.input.secret` | `Input` | `secret_str` | 单行密钥输入 | `writeOnly`；字段初始为空，不显示数据接口当前值、不保留为已确认值、不生成占位/遮蔽符、不回写；只有用户新输入形成草稿；成功后清空保持为空；不写日志/反馈/复制 | 必需 |
| `args.input.file` | `Input` | `file` | 无下划线的文件路径文字入口 | 悬停高亮放大；点文字用 `file_picker` 选单文件；Web 等无法取得路径时使用手输模态；值仍是字符串，取消不改值 | 必需 |
| `args.input.path` | `Input` | `path` | 无下划线的目录路径文字入口 | 悬停高亮放大；点文字用 `file_picker` 选目录；Web 等无法取得路径时使用手输模态；值仍是字符串，取消不改值 | 必需 |
| `args.input-area.str` | `InputArea` | `str` | 多行字符串输入 | `minLength` / `maxLength`；自动增高有上限；只读、错误 | 必需 |
| `args.input-area.secret` | `InputArea` | `secret_str` | 多行密钥输入 | `writeOnly`；字段初始为空，不显示数据接口当前值、不保留为已确认值、不生成占位/遮蔽符、不回写；只有用户新输入形成草稿；成功后清空保持为空；日志脱敏 | 必需 |
| `args.slider.int` | `Slider` | `int` | 整数滑块 + 当前值 | `minimum` / `maximum` / `multipleOf`（来自 `step`）；键盘精确输入可选 | 必需 |
| `args.slider.float` | `Slider` | `float` | 浮点滑块 + 当前值 | `minimum` / `maximum` / `multipleOf`；按步进取值 | 必需 |
| `args.switch` | `Switch` | — | 紧凑布尔开关，无“开／关”文字 | 修改即写回；只读 | 必需 |
| `args.button` | `Button` | — | 持久的布尔按钮字段（按钮状态本身是参数） | 按钮以填充和对勾表示选中；点击切换并写回；不是开关或“一次性命令”动作；只读 | 必需 |
| `args.option` | `Option` | — | 单选字段，值在 `oneOf` 的 `const` 中 | 成员值可为 string/int/float/bool，保留原类型写回；成员 `title` / `description` / `icon` / `hide` / `readOnly` / `alias`；成员 `readOnly` 只做元数据，不禁用整个字段；隐藏成员不显示；当前值若是隐藏成员也不回显其标题，不显示“隐藏”徽标；空值/未选；当前值不在成员中时显示原值并提示，不静默改写；确认才写回 | 必需 |
| `args.options` | `Options` | — | 多选字段，成员在 `items.oneOf` 中 | 成员值与 `Option` 同规则；成员 `readOnly` 只做元数据；多选集合、顺序保留；隐藏成员不显示且不可选；已选隐藏值保留在状态中但不回显；不显示“隐藏”徽标；确认才写回 | 必需 |
| `args.time` | `Time` | — | 时间（时:分:秒）字段 | 序列化 `HH:MM:SS`（例 `19:00:00`）；选择器确认写回；不在文本中丢秒 | 必需 |
| `args.time-delta` | `TimeDelta` | — | 时间间隔字段 | 序列化 `DD HH:MM:SS`（例 `00 06:00:00`）；原样回显；超过一天和跨字段校验以服务端为准 | 必需 |
| `args.date-time` | `DateTime` | — | 日期时间字段 | 序列化 `YYYY-MM-DD HH:MM:SS`（例 `2026-10-07 09:00:00`）；秒精度；点击打开年／月／日／时／分／秒滚轮，年月变更时日列联动，确认或一键当前日期时间才写回 | 必需 |
| `args.cron` | `Cron` | — | Cron 表达式字段 | 参数行显示已确认计划摘要；保存五段式（例 `*/5 * * * *`）；非法表达式提示且不写回；无法无损映射到基础模式的值按高级模式打开 | 必需 |

> 旧 OASX 类型只在 `compatibility.md` 的兼容层转换成这里的新 `type` / `input`，不进入本表。

## 3. 选择器与编辑弹层

| ID | 组件 | 触发 | 行为 / 关键点 | 计划落点 | 状态 |
|---|---|---|---|---|---|
| `args.picker.option-single` | 单选选择器 | `Option` 点击控件 | 列表/菜单列出 `oneOf` 成员；隐藏成员不显示；确认写回，取消/关闭不改值；支持当前值回显，当前值命中隐藏成员时不显示其标题 | `ui/args/components/` | 必需 |
| `args.picker.options-multi` | 多选选择器 | `Options` 点击控件 | 复选列表/网格；保留已选集合；隐藏成员不显示且不可选；已选隐藏值不回显；确认写回，取消不改值 | `ui/args/components/` | 必需 |
| `args.picker.file` | 文件选择器 | `Input.file` 路径文字 | 复用 `file_picker` 的单文件选择；返回文件路径字符串；取消保持原值；不读文件内容、不新增权限 | `ui/args/components/` | 必需 |
| `args.picker.directory` | 目录选择器 | `Input.path` 路径文字 | 复用 `file_picker` 的目录选择；返回路径字符串；取消保持原值；根目录/权限由平台选择器负责；平台不能返回路径时使用手输模态 | `ui/args/components/` | 必需 |
| `args.picker.date` | 日期选择器 | `DateTime` 的日期部分 | 同一居中模态内的年／月／日滚轮，日列随年月变化；与时间列一起确认写回 | `ui/args/components/` | 必需 |
| `args.picker.time` | 时间选择器 | `Time` | 文字入口悬停高亮并略放大；居中模态，时／分／秒滚轮；确认或「设为当前时间」写回，取消不改值；不输入字符串 | `ui/args/components/` | 必需 |
| `args.picker.time-delta` | 时间间隔选择器 | `TimeDelta` | 同时间入口；居中模态，正负号、天／时／分／秒滚轮；确认写回，取消不改值；不输入字符串 | `ui/args/components/` | 必需 |
| `args.picker.cron` | Cron 编辑器 | `Cron` | 居中模态正文顶部显示当前草稿摘要；每天／每周／每小时快捷按钮；基础周期另含每月、不含每年；高级编辑五段式表达式，非法输入提示，确认前不写回 | `ui/args/components/` | 必需 |
| `args.group.import` | 分组导入弹窗 | 组头导入图标 | 粘贴字段 ID 到值的 JSON，整组校验通过后单次批量写入；取消和失败均保留已确认值 | `ui/args/groups/` | 必需 |
| `args.confirm.reset` | 重置确认弹层 | — | 随任务／卡片重置移除 | — | 已移除 |

日期时间、时间和时间间隔复用同一个居中模态和滚轮交互；鼠标支持滚轮和左键拖动。

## 4. 字段元数据处理

| schema 键 | 处理 | 落点 / 说明 | 状态 |
|---|---|---|---|
| `type` / `input` | 查分发表；未知走 `args.unknown-field` | `args.schema.dispatch` | 必需 |
| `title` | 字段标题；i18n 引用解析；缺失显示原键 | `args.field-label` | 必需 |
| `description` | 字段说明；支持旧 `*_help` 键与 `$` 引用；贴近字段标题，在可用宽度内自然换行 | `args.field-label` | 必需 |
| `icon` | 字段图标使用现有命名映射；`Option` / `Options` 成员图标单独解析，支持命名映射和 Emoji Shortcode。详见[参数选项图标](icons.md) | `args.field-label` / `args.option` / `args.options` | 必需 |
| `hide` | 为真时不显示字段；`null`/缺省按不隐藏；隐藏字段不写回。隐藏的 `Option` / `Options` 成员不显示、不可选；页面不显示“隐藏”徽标；隐藏值仍保留在模型中 | `args.field-list` | 必需 |
| `depends` | 显示条件数组；缺省/`null` 无依赖，出现时非空、隐式 AND；条件为 `{field, op, value}`，使用实际值。同组裸字段名，同 Task 跨组 `组字段名.字段名`，Task 作用域 `task.group.<组字段名>.<字段名>`；不允许外部 Task 和动态组实例。第一版不包含 `any` / `not` 节点 | `args.state.depends` / `args.schema.depends` | 必需 |
| `readOnly` | 禁止编辑与写回，正常显示值 | 字段层 | 必需 |
| `writeOnly` | 密钥只写不读：字段初始为空，不显示数据接口返回的当前值，不保留为已确认值，不生成占位/遮蔽符，不进入草稿、不写日志/复制、不回写；只有用户本次输入的新值形成草稿；未编辑不写回；成功后清空草稿、字段保持为空 | 字段层 | 必需 |
| `default` | 默认值 / 是否改动比较基准；不覆盖当前值 | 字段层 | 必需 |
| `alias` | `Option` 成员已有；保留，不实现未定义别名跳转 | `args.schema.option-descriptor` | 必需 |
| `oneOf` | `Option` 的单选成员列表 | `args.option` / `args.picker.option-single` | 必需 |
| `items.oneOf` | `Options` 的多选成员列表 | `args.options` / `args.picker.options-multi` | 必需 |
| `const` | 选项实际值 | 选项描述 | 必需 |
| `minimum` / `maximum` | 数值包含上下界，客户端校验、失败不写回；服务端最终校验 | `args.schema.constraints` | 必需 |
| `exclusiveMinimum` / `exclusiveMaximum` | 数值排他上下界，客户端校验，支持 Pydantic v2 数值形式与旧布尔形式 | `args.schema.constraints` | 必需 |
| `multipleOf` | 数值步进（`Slider` 的 `step`），客户端校验；服务端最终校验 | `args.schema.constraints` | 必需 |
| `minLength` / `maxLength` | 字符串长度约束，客户端校验 | `args.schema.constraints` | 必需 |
| `pattern` | 字符串正则，客户端校验并显示错误；不吞掉输入 | `args.schema.constraints` | 必需 |
| `required` | 标记必填；最终以服务端为准 | `args.field-row` | 必需 |
| `$ref` / `$defs` | 解析任务与分组的引用，防止循环引用死循环 | `args.schema.field-descriptor` | 必需 |
| 其它未知键 | 保留原始 schema；不强行解释，不让解析失败 | 描述模型 | 域内支撑 |

## 5. 字段状态、反馈与动作

| ID | 类别 | 触发 | 行为 / 关键点 | 状态 |
|---|---|---|---|---|
| `args.state.hidden` | 状态 | `hide: true` | 字段不渲染、不提交；仍保留在模型中 | 必需 |
| `args.state.depends` | 状态 | `depends` 条件满足/不满足 | 按当前值计算字段显示；不级联、不持久化 active 状态；隐藏不改值；未知操作符保守显示；内层列表隐式 AND | 必需 |
| `args.state.read-only` | 状态 | `readOnly: true` | 无编辑入口、无写回；值仍可选可观 | 必需 |
| `args.state.write-only` | 状态 | `writeOnly: true` | 字段初始为空；数据接口当前值不进入草稿、不保留为已确认值、不显示、不回写；只有用户新输入形成草稿；成功后清空保持为空；不进入日志/反馈 | 必需 |
| `args.state.disabled` | 状态 | 无权限或不可用 | 控件不可操作；不当成校验错误 | 必需 |
| `args.state.pending` | 状态 | 一次真正发出的 `set` 在途 | 仅用于内部字段级版本合并与并发控制；字段行不显示旋转进度指示器或“保存中”文案；本地编辑/校验失败不置 pending | 必需 |
| `args.state.write-echo` | 状态 | 数据接口返回最新数据/`post_edit` 后 | 普通字段保留 `confirmed` 与 `draft`，`writeOnly` 只保留草稿；较新版本的回显更新控件显示值，旧版本迟到回显不得覆盖更新草稿；失败保留草稿并清除对应版本 pending | 必需 |
| `args.state.error` | 状态 | 客户端或服务端校验失败 | 字段行内显示，保留输入，不清空；本地校验失败不置 pending | 必需 |
| `args.state.loading` | 页面状态 | 参数/任务 schema 读取中 | 页面骨架或加载指示；不把空数据当空字段 | 必需 |
| `args.state.empty` | 页面状态 | 没有分组或字段 | 显示空态，不显示假字段 | 必需 |
| `args.state.load-error` | 页面状态 | 读取参数失败 | 显示失败原因与重试入口，重试可恢复 | 必需 |
| `args.feedback.save` | 反馈 | 写回操作结果 | 复用 `showFeedback`；反馈数据接口返回的成功/失败；不在控件里另起提示 | 必需 |
| `args.feedback.reset` | 反馈 | 单字段/分组重置结果 | 复用 `showFeedback`；成功后按最新数据刷新；失败不提供快照、不修改当前值，仅提示 | 必需 |
| `args.feedback.validate` | 反馈 | 本地约束不通过或服务端校验失败 | 字段行内展示；失败字段可继续编辑 | 必需 |
| `args.action.set-field` | 动作 | 字段值改变、客户端校验通过 | 编辑只更新草稿；校验通过并真正发出请求时才记录版本与 pending 并调 `set`（当前由假数据接口承接）；成功后用返回的最新数据刷新并合并附加事件，保留更新的草稿；失败不应用快照、保留输入并显示结果；本地校验失败不发请求 | 必需 |
| `args.action.reset-field` | 动作 | 字段行的单字段重置 | 调 `reset`（当前由假数据接口承接）；成功后只应用返回的最新数据，不在前端按 default 算重置结果，失败保留当前值且不应用快照 | 必需 |
| `args.action.reset-group` | 动作 | 分组卡上的重置 | 先确认，再调 `group_reset`；成功后应用返回数据，失败保留当前值且不应用快照 | 必需 |
| `args.action.reset-card` | 动作 | — | OASX 不支持任务／卡片级重置 | 已移除 |
| `args.action.refresh` | 动作 | 页面失败重试或重新获取数据 | 从数据接口重新获取参数/schema，不丢未提交编辑的行为在实现时定 | 必需 |

## 6. 域内支撑

| ID | 组件 / 模块 | 职责 | 计划落点 | 状态 |
|---|---|---|---|---|
| `args.schema.field-descriptor` | 字段描述 | 解析 `type`/`input`/元数据/约束/默认值/`$ref`/`$defs`；不可变 Dart 模型；保留未知键 | `state/args/args/` | 域内支撑 |
| `args.schema.option-descriptor` | 选项描述 | 解析 `oneOf` / `items.oneOf` 的 `const`/`title`/`description`/`icon`/`hide`/`readOnly`/`alias` | `state/args/args/` | 域内支撑 |
| `args.schema.constraints` | 约束校验 | 解析并执行 schema 的数值、字符串、必填和类型约束；返回字段错误，不通过不写回；不复制业务规则，服务端最终校验 | `state/args/args/` | 域内支撑 |
| `args.schema.depends` | 依赖条件 | 解析并校验 `{field, op, value}` 条件、任务内路径和操作符；提供给字段列表按当前值求值 | `state/args/args/` | 域内支撑 |
| `args.state.sync` | 写回同步状态 | `ArgsTaskController`（`NotifierProvider.family`）按 task 维护当前 schema/data、`confirmed`（`writeOnly` 不保留）/`draft`、逐字段草稿版本/请求版本/pending、错误和数据接口回显合并；编辑保留非法草稿，只有已发请求才 pending；供字段控件和夹具页共用 | `state/args/tasks/` | 域内支撑 |
| `args.schema.i18n` | 翻译解析 | 处理普通键、`*_help`、`$priority.medium.description` 样式的引用；缺键显示原键 | `state/args/args/` | 域内支撑 |
| `args.schema.dispatch` | 分发注册表 | `(type, input)` → 组件 ID；与清单同步；未知走降级 | `ui/args/components/` | 域内支撑 |
| `args.data.fixture-documents` | 夹具加载 | 分别读取 `solana/args_schema.json` 与 `solana/args_data.json`，构造内存 `ArgsFixture`，区分 schema/data 解析失败；旧数据从 `legacy/args_legacy.json` 经兼容层进入；不把 `default` 当当前值 | `state/args/args/` | 域内支撑 |
| `args.data.source` | 数据接口边界 | 接收 schema+data 同包数据、提交动作、接收操作结果和状态更新；页面和控制器不直接依赖具体数据接口实现 | `state/args/args/` | 域内支撑 |
| `args.data.config-arg` | 数据适配（后续） | 后续接真实 WS/RPC 和 `ConfigArg`；本变更不实现 | `state/args/args/` | 域内支撑 |
| `args.data.fake` | 假数据接口 | 开发、夹具和测试用；只输出假 schema/data 和假操作结果，可在内存更新假值；成功返回更新后的假数据，失败不返回快照；不连接 WS/RPC | `state/args/args/` | 域内支撑 |
| `args.data.actions` | 动作适配 | 封装 `set` / `reset` / `group_reset` 的操作结果和校验失败；失败不应用新快照；当前由假数据接口承接，真实 `ConfigArg` 后续接入 | `state/args/args/` | 域内支撑 |
| `args.data.task-groups` | 分组数据 | 任务分组地址（静态字段、`field@index`）、分组顺序、动态实例集合 | `state/args/groups/` | 域内支撑 |

## 7. 新增组件/类型的固定流程

1. **补清单**：在第 2 节加 `type`/`input` 行，或在第 3–6 节加选择器/状态/支撑行；填 ID、职责、落点和状态。元数据键补第 4 节。旧 OASX 类型不补本表，只在 `compatibility.md` 转换。
2. **补分发**：在 Dart 注册表加同一 `(type, input)` 的条目；分发表和清单 ID 一一对应。组件未实现时先标 `预留`，不建空壳。
3. **补控件**：实现组件与选择器；至少覆盖默认、修改、只读/禁用、错误、隐藏、窄/宽屏；写回在途不渲染旋转进度指示器。`writeOnly` 字段另做空字段显示、不保留已确认值和日志脱敏。
4. **补样例与测试**：从 OAS 侧提交的 `solana/args_schema.json` / `solana/args_data.json` 两个产物复制夹具（不手写、不复制 `show-tmp`）；旧 OASX 样例只放 `legacy/`，经兼容层转换；加分发断言、渲染/交互测试；未知组合必须仍落到 `args.unknown-field`。
5. **更新规格**：如果改变可见行为，同步 `specs/args/spec.md` 与 `design.md`；如果新增通用能力，另立变更，不直接上提到 `ui/common/`。
6. **移动测试与实现一起**：`app/test/ui/args/` 的测试随实现提交；不手改生成的 `.gr.dart`。

### 不允许的空壳

- 夹具已覆盖但组件未实现的 `array`、嵌套对象和动态分组管理可以登记和预留；已有夹具数据用于展示和降级验证，页面上不构造假按钮或假操作。`depends` 已确认，按条件显示实现，不再登记为预留。
- 新类型没有实现时只能走 `args.unknown-field`；不得因为“先占位”把它显示成可编辑控件并写回原值。
- 列表类暂不实现时，其内部元素类型仍按未知/基本字段规则显示，不静默丢字段。
