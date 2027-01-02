# Tasks

## 1. 本变更的规划产物

- [x] 1.1 调研 OAS solana 的 args 系统（`oas/config/models/args.py`、`base.py`、`show/debug_models.py`、`module/config/` 与 `ConfigArg` 动作），整理全部字段类型、元数据、选择器、状态和动作
- [x] 1.2 建立 `args` 变更并写入 `proposal.md`、`design.md`、`specs/args/spec.md`、本文件
- [x] 1.3 建立组件清单 `catalog/components.md`：页面容器、18 个字段控件、选择器、状态/反馈/动作、域内支撑、元数据表、分发表和扩展步骤
- [x] 1.4 用 OpenSpec CLI 校验变更结构；本机未安装 CLI，已按仓库现有变更手工核对结构，最终说明记录未校验
- [x] 1.5 核对夹具来源和 OAS 数据契约：`show-tmp` 被忽略且 task 快照已过期；后续数据契约是 schema 与 data 同包、每次返回数据时一起返回、设置返回操作结果。本变更只做输出假数据的假数据接口，不做 WS/RPC 网络，真实网络接入后续单独处理。结论写入 `design.md` §2.1、§5.1 与 §9

## 2. args 域骨架与现有页面迁移

- [x] 2.1 新建 `app/lib/ui/args/` 与 `app/lib/state/args/`（跨页状态需要时再建）；按 OAS 对象拆出 `ui/args/{components,groups,tasks,common}/`，把现有字段控件、分发注册表、分组/字段行、通用字段展示件分别迁入；把 `app/lib/ui/config/args_view.dart` 迁为 `app/lib/ui/args/tasks/args_view.dart`，保留 `ArgsView` 路由类、`instances/:instanceId/argsview/:taskId` 路径和菜单入口；两个夹具 mainarea 入口留在域根目录，旧版兼容适配文件放在域根；`ui/config/` 无其它文件时删除
- [x] 2.2 从 `app/lib/ui/skeleton/router/app_router.dart` 更新参数页 import；跑 `build_runner` 必要时重新生成 `app_router.gr.dart`（本机 analyzer/build_runner 版本不兼容，路由 import 与 args 路由类已手工同步，待环境修复后重新生成核对）
- [x] 2.3 建 Dart 侧 schema 描述：字段 `type`/`input`、选项 `oneOf`、`default`/当前值、元数据、约束（含 `exclusiveMinimum`/`exclusiveMaximum`）、`$ref`/`$defs`；字段解析和选项解析放可单测的纯 Dart 文件
- [x] 2.4 按 `catalog/components.md` 建 `(type, input)` 分发表和 `args.unknown-field` 降级；旧 OASX 类型不进入核心分发
- [x] 2.5 更新 `docs/architecture.md` §2.2 的界面目录：新增 `args/` 及 `components/`、`groups/`、`tasks/`、`common/` 的职责说明，把参数从 `config/` 说明中移出；如 `config/` 仍有计划/预设用途，在表中写明，不保留空域；§2.5 登记 args 域内依赖守卫
- [x] 2.6 初版“参数夹具”页面、路由、菜单和 l10n 已建；其独立展示主区、合并夹具加载和隐藏字段展示是过渡实现，由 2.7 改造，2.9 另加旧版兼容页面。
- [x] 2.7 把“参数夹具”页改成 OAS 夹具 mainarea：加载 `solana/args_schema.json` / `solana/args_data.json`，主区使用生产 `ArgsTaskView`，组来自修改后 `DebugTask` 的 11 个组件类型；删除原先的“参数组件”11 张卡方案、展示专用隐藏字段语义和合并夹具加载；保留路由/菜单/l10n，夹具修改/重置改走共享假数据接口，主区外只保留数据接口切换和夹具测试控件
- [x] 2.8 增加 `ui/args/` 域内目录守卫：`test/arch/args_boundary_test.dart` 检查根页面可引四个子目录、`tasks → groups → components → common` 只向下引用、同层可互引、禁止反向边、子目录引用根页面，以及子目录不引用根上的旧版兼容文件；正反例覆盖，纳入 `test/arch` 运行
- [x] 2.9 增加旧版兼容 mainarea：新建路由 `argslegacyfixtureview`、页面 `ui/args/args_legacy_fixture_view.dart`、菜单和 l10n；加载本地 `legacy/args_legacy.json`，经 `ui/args/args_legacy_compat.dart` 转换后使用同一个 `ArgsTaskView`；不读取 OAS 数据，不补造旧夹具没有的内容

## 3. 页面、分组与字段骨架

- [x] 3.1 建参数页外壳（落 `ui/args/tasks/`）：纵向滚动、采用当前设置页间距（页面内边距 16），任务标题、加载/空/加载失败可重试；任务或实例不存在时沿用既有提示
- [x] 3.2 建分组列表与分组卡（落 `ui/args/groups/`）：组默认展开，分组头的标题区与箭头可点击并用 `ExpandReveal` 切换折叠；分组标题字号、图标和箭头明显大于组内字段，分组头与内容有可见分隔；组头操作按重置、导入、导出、折叠排列，前三项与折叠点击区分离；沿用旧 OASX `ExpansionTileGroup` 的默认展开语义但不引入旧库；字段顺序按 schema，字段隐藏走元数据
- [x] 3.3 建字段行和字段标签（字段行落 `ui/args/groups/`，标签/说明落 `ui/args/common/`）：标题、说明、图标、错误、只读/禁用状态；字段行不渲染保存中进度指示器；字段行不套第二层卡片、描边或独立底色，组内字段只用间距区分、不画分隔线；字段恢复默认箭头小尺寸、低强调、紧跟标题；说明紧贴标题并自然换行；窄屏与宽屏排布，不把控件移出可见区域
- [x] 3.4 字段行复用 `ui/common/` 的现有组件和 `ui/themes/` 令牌；不复制 `ExpandReveal`、弹层、反馈或主题
- [x] 3.5 建宽屏右侧分组大纲（落 `ui/args/groups/`）：使用 `MediaQuery.sizeOf(context).width >= 1200` 的绝对宽度判断（非宽高比、非 `WindowLayout`）；任务主区右侧常驻大纲显示 schema 分组数量和标题列表，点击时展开折叠组并滚动到目标；不使用 `showAppMenu`、不是右上角按钮；窄屏隐藏

## 4. 字段控件

字段控件与选择器实现落 `ui/args/components/`；按 OAS 组件分文件。

- [x] 4.1 `Input`：int、float、str、secret_str、file、path；覆盖默认值、`minLength`/`maxLength`/`pattern`、`minimum`/`maximum`、只读、错误（文件/路径当前走文本输入，平台选择器见 5.4）
- [x] 4.2 `InputArea`：str、secret_str 多行输入；`Slider`：int、float，显示当前值并按 `multipleOf` 限制步进
- [x] 4.3 `Switch` 与 `Button`：写回布尔状态；`Button` 是持久的 boolean 字段，不是一次性命令按钮
- [x] 4.4 `Option` 单选、`Options` 多选：按 `oneOf` / `items.oneOf` 取成员，保留成员标题/说明/图标/隐藏/只读/别名；成员 `readOnly` 不作为字段禁用条件；隐藏成员不显示且不可选，当前值命中隐藏成员时不回显标题；页面不显示“隐藏”徽标；隐藏值仍保留在状态中
- [x] 4.5 `Time`、`TimeDelta`、`DateTime`、`Cron`：显示格式与 OAS 序列化一致；Cron 做表达式校验并展示解析失败（选择器见 5.2、5.3、5.6）
- [x] 4.6 旧 OASX 类型只由独立兼容层转换，见 `compatibility.md`；组件清单和 core 不新增旧类型映射

## 5. 选择器与编辑弹层

- [ ] 5.1 单选与多选选择器：通过 `showAppSheet` / `SheetTitleBar` 进入，隐藏成员不显示，确认写回、取消不改值
- [x] 5.2 `DateTime` 使用同款滚轮，支持年月日联动及一键当前日期时间；补三种选择器的鼠标左键拖动和滚轮验证。
- [x] 5.3 Cron 运行计划模态：正文顶部实时语义摘要；每天／每周／每小时快捷按钮；基础重复方式为每小时／每天／每周／每月；高级模式保存五段式表达式，不能无损映射的已有规则按高级打开；非法输入不写回，确认才提交，取消不改值
- [x] 5.4 文件与目录选择器：使用日期样式的无下划线路径文字入口，悬停高亮放大；点文字打开 `file_picker` 选单文件或目录，确认立即提交，取消不改值；Web 或平台无法获取路径时用手输模态；不读内容、不拼绝对路径、不新增权限
- [x] 5.5 移除任务／卡片级重置与确认弹层，保留字段及分组重置。
- [x] 5.6 `Time` 和 `TimeDelta` 使用旧版文字悬停交互与滚轮，改用居中模态；`Time` 支持直接设为当前时间。

## 6. 写回、重置与状态

- [x] 6.1 实现 args 动作接口（当前由假数据接口承接）：`set`、`reset`、`group_reset`；处理设置操作结果，成功才使用新的 schema/data，失败不更新数据；区分成功、校验错误、操作失败和取消，不让控件直接操作数据接口；不实现真实 WS/RPC/`ConfigArg` 连接，真实网络接入后续单独处理
- [x] 6.2 按旧参数页语义确定写回时机：选择类即时，文本/数字失焦立即提交或 1000ms 防抖（沿用旧 OASX `Timer`，集中常量）；建立按 task 的 `ArgsTaskController`（`NotifierProvider.family`），持有当前 schema/data、`confirmed`/`draft`、逐字段草稿版本、请求版本、`pending` 和错误；每次编辑先更新草稿和错误（非法输入也保留），本地校验失败不置 `pending`、不发 `set`，只有真正发出请求才置 `pending`；成功按版本合并返回数据，保留更新草稿，`writeOnly` 不保留返回值，失败保留输入并显示错误
- [x] 6.3 `hide`、结构化 `depends`、`readOnly`、`writeOnly`、必填和约束提示统一在字段层处理；`depends` 按 design §4.1 解析同组/跨组/Task 作用域路径并计算显示，不把求值逻辑散到控件
- [x] 6.4 `writeOnly` / `secret_str`：字段初始为空，不显示数据接口返回的任何值，也不生成占位符或遮蔽符；数据接口的当前值不进入草稿、不保留为已确认值，也不写日志/复制/反馈/调试输出；只有用户本次输入的新值形成草稿；未编辑不写回；成功后清空草稿并保持为空，失败保留输入
- [x] 6.5 反馈与错误：保存/重置的操作结果走 `showFeedback` 轻提示；失败时不应用新快照，字段错误留在字段行，页面错误可重试；不新增第二个 snackbar 入口
- [x] 6.6 页面加载、空分组、加载失败状态；写回在途的 `pending` 只由已发请求驱动，输入/本地校验阶段不置 `pending`，字段行不渲染保存中进度指示器；加载中不把空值写成默认值
- [x] 6.7 补字段行重置 UI 与 `ArgsTaskController` 的字段重置流程：成功时只应用数据接口返回的 schema/data，不在前端用 `default` 自行算重置结果，失败时保留当前值且不应用快照；状态按 task 维护；两种结果都用 `showFeedback`；补重置测试
- [x] 6.8 实现假数据接口：页面和控制器不直接依赖假数据接口的具体实现；假接口输出同包的假 schema/data，维护内存值，接收 `set` / `reset` / `group_reset`，返回操作结果，成功时返回更新后的假 schema/data、失败时不返回快照；本接口不建立 WS/RPC 连接；夹具页和测试复用，补成功刷新、失败无快照不更新和迟到回显测试

## 7. 测试、守卫与文档

- [ ] 7.1 新建 `app/test/ui/args/`：每个清单字段组合的渲染/取值/修改/只读/禁用/错误状态 Widget 测试；`writeOnly` 字段初始为空、不显示数据接口当前值、不成为已确认值、未编辑不写回、成功后清空；长说明自然换行、两行摘要可展开；`array`/嵌套对象未知降级；选项成员元数据；OAS 夹具 mainarea 读取两个文件并使用共享 `ArgsTaskView`，组来自 `DebugTask` 的 11 个组件类型，隐藏字段和隐藏选项成员按生产语义不显示且无“隐藏”徽标；旧版兼容 mainarea 读取本地夹具；覆盖夹具验证 `list[Time]`、嵌套对象、动态分组地址和 `depends` 条件显示；旧类型转换测试归 `args_legacy_compat_test.dart`
- [ ] 7.2 写回、重置、操作结果轻提示、假数据接口设置、选择器确认/取消、数据回显刷新控件、迟到回显不覆盖新草稿、`post_edit` 合并、失败无快照且不修改数据、失败保留输入、本地校验失败保留草稿且不置 `pending` 的测试；补字段行重置 UI/流程测试；文件/目录选择器用假平台或可替换客户端，不在单测弹真实系统框（写回/重置/回显/失败测试已完成，选择器相关测试随 5.x）
- [x] 7.3 分发守卫：清单中 18 个字段控件的 `type`/`input` 组合各有注册项；覆盖夹具中的 `array`/`object` 预留结构字段和其它未注册组合落到 `args.unknown-field`；新增元数据键必须在字段层有测试
- [ ] 7.4 主题与布局测试：浅/深色切换、窄/宽宽度、字段行和分组卡不丢内容；字段行不套第二层卡片；分组头整行点击区、标题/图标层级、重置图标浅色且不误触折叠；分组折叠状态保持
- [x] 7.5 按 `design.md` §8 和 `CONTRIBUTING.md` 运行受影响的最小充分验证；全量测试/编译交给 CI；涉及文件/目录选择器时记录实际平台命令与结果，未跑写明原因（已跑 args 目录、args_boundary 和组件菜单测试；全量交给 CI）
- [ ] 7.6 更新 `docs/openspec/规划/目标目录结构.md`、`capability-清单.md` 和 `docs/architecture.md` 中的域/能力索引；处理空壳 `args-view` 占位（由本变更取代，归档时一并清理）
- [x] 7.7 共享主区与右侧分组大纲测试：生产、OAS 夹具、旧版兼容入口使用同一个 `ArgsTaskView`；不存在 `argscomponentsview` 和 11 张固定卡；右侧大纲仅在宽度 >= 1200 时出现，1199 不出现，显示分组数量和标题列表，选择折叠组会先展开并滚到目标；大纲列表来自 schema
- [x] 7.8 宽度与比例回归测试：屏幕宽度低于阈值但宽高比很大的窗口不显示右侧分组大纲；窗口放大/缩小后大纲随绝对宽度出现/消失
- [x] 7.9 右侧大纲标准行为：主内容滚动时选择随当前视口同步变化并高亮，当前项自动滚入大纲可见区；点击已展开/折叠分组均滚动到目标并同步高亮；补充对应 Widget 测试
- [x] 7.10 视觉整理与字段重置位置：页面/分组/字段标题层级；字段图标弱化；字段恢复默认箭头紧跟标题；宽屏控件统一起点并按类型定宽、小开关及无分隔线的字段间距；本地夹具覆盖图标有无混排，更新字段行布局测试
- [x] 7.11 按 `design.md` §6.1 将说明展开入口移到第二行末尾、加大说明与控件间距；卡片在主内容列居中并限宽 `800`，窄窗口按可用宽度缩窄；展示页完整呈现九行文本，不改大纲或同步夹具。
- [x] 7.12 按 `design.md` §6.2 收紧参数按钮可见高度，统一单选下拉箭头、弹层与选项高亮的圆角风格；对照夹具检查启用、选中、禁用及弹层焦点状态，不改交互、大纲或全局主题。
- [x] 7.13 按 [参数选项图标](catalog/icons.md) 渲染 `Option` / `Options` 的成员图标，补 OAS 命名图标 `fire` 与首批 Emoji Shortcode；用合成 schema 测试有图标、无图标、未知图标、隐藏项与选中标记共存，不手改已同步的 OAS 夹具。

- [x] 7.14 按设计 §6.2、§6.4 统一文本输入浅色下划线，保持按钮全宽并再压低可见高度，多选移除附加对勾并加选中底色过渡。
- [x] 7.15 按设计 §6.5 试用库内液态玻璃滑块，验证全宽对齐、实时读数、端点、步进、提交和禁用状态。

- [x] 7.16 按设计 §6.5 调整滑块读数：当前值常驻右侧并按变化方向滚动；拖动才在轨道上方浮现上下限气泡，验证不改变行高、步进和写回。
- [x] 7.17 按设计 §6.5 将范围提示拆成轨道两端各自带尾巴的聊天式气泡，验证两者随拖动同时升起和消失，不改变布局或写回。

## 8. 夹具与契约验证

> 8.1–8.4、8.7 完成的是旧的合并夹具版本；当前目标已改为 schema/data 两个文件、`solana/` 与 `legacy/` 分目录和 `DebugTask` 组件分组，8.8 已完成组件类型拆分。

- [x] 8.1 在 OAS 侧按 `oas/deploy/settings/schema` 的先例提交 args 展示夹具产物：新增 `oas/config/show/args_fixture.py`、提交 `oas/config/show/args_fixture.json`，用 `tests/oas/config/show/test_args_fixture.py` 证明与 `DebugTask` 模型同步；扩展 `DebugTask` 覆盖全部 18 类字段、约束边界/开区间/步进、Option/Options 的 string/int/float/bool 值、时间边界、隐藏/只读、长说明及 `$ref`/`$defs`，并生成 `cards` 供展示。OASX 只消费该产物，不得用 `show-tmp` 代替。
- [x] 8.2（拆分前历史）入仓合并夹具：用复制工具从 OAS 提交产物生成 `app/assets/fixtures/args/args_fixture.json` 和 `args_fixture.manifest.json`（OAS commit、产物路径、sha256），并在 `pubspec.yaml` 注册；覆盖上述全部字段、范围和卡片数据。
- [x] 8.3 实现 `app/tool/sync_args_fixture.py --oas-root <path>` 和 `--check`：复制/校验 OAS checkout 的提交产物、来源清单和内容哈希；手改、schema/值失配必须失败。新 `type` / `input` 由组件清单与分发测试拦截，已登记为预留的 `array` / 嵌套对象按未知控件降级。OAS 模型与产物的同步由 OAS 侧测试负责。
- [x] 8.4 在 `test/ui/args` 中补夹具解析/分发测试：用 OAS 产物夹具和合成 schema 覆盖清单全部字段组合、全部约束键、关键元数据、长说明、`cards`、`array`/嵌套对象降级、动态分组地址和未知组合；夹具哈希校验进入测试。
- [ ] 8.5 CI 挂载：离线夹具测试随现有 `flutter test`；跨仓漂移检查放独立定时/手动 job，需要 OAS checkout，不需要 OAS 的 Python 环境；未接入前在验证记录写“未接入”。
- [x] 8.6 确认 OAS 数据契约：schema 与 data 同包，每次返回数据时一起返回，设置操作返回操作结果；本变更只实现输出假数据的假数据接口，不做 WS/RPC，真实网络接入后续沿用该数据契约。夹具页走 6.8 的假接口，不把夹具当实时数据。
- [x] 8.7 扩展夹具覆盖 `array`（`list[Time]`）、嵌套对象、动态分组实例和 `depends` 字符串样例；OAS 夹具值使用 `targets@0` / `targets@1` 地址，OASX 解析、夹具 mainarea 和分发/同步测试验证这些形状。列表/对象编辑和动态分组管理仍按预留扩展位处理；`depends` 改为结构化条件，见 8.11。
- [x] 8.8 修改 OAS 展示夹具的 `DebugTask`：把 group 按 11 个组件类型拆开，`Input` / `InputArea` / `Slider` 保留全部 `input` 变体；把 `list[Time]`、嵌套对象、动态分组和 `depends` 条件样例移到既有的 `DebugSecondTask` 或独立覆盖任务，更新 OAS 模型/同步测试；不新增 UI 任务夹具
- [x] 8.9 拆分 OAS 夹具产物：`oas/config/show/args_fixture.py` 生成 `args_schema.json` 与 `args_data.json`，更新 OAS 同步测试并删除合并的 `args_fixture.json`；OASX 的 `sync_args_fixture.py`、manifest、资源注册和加载器改为读取两个文件并校验各自哈希，OAS 新产物入 `app/assets/fixtures/args/solana/`（含 manifest），旧数据入 `app/assets/fixtures/args/legacy/`
- [x] 8.10 更新 OASX 夹具契约测试：分别解析 schema/data，校验任务/值/卡片、11 个组件类型组、`Input` 等变体和来源漂移；结构覆盖由 OAS 的 `DebugSecondTask` 测试验证，OASX 结构解析用合成 fixture 验证；删除旧的合并夹具测试，不再把夹具当实时 schema
- [x] 8.11 OAS 侧把 `depends` 从字符串元数据改为 `Depends` 链式构造器生成的条件数组：字段路径按订阅字符串原样输出，同组裸字段名、同 Task 跨组 `组字段名.字段名`、Task 作用域 `task.group.<组字段名>.<字段名>`；删除字段对象 token 反查和 OAS 侧字段/类型校验；不支持外部 Task 和动态组实例；覆盖同组、跨组、Task 作用域和链式多条件，并同步 OAS 夹具/测试

## 9. 旧 OASX 兼容层

- [x] 9.1 新建 `compatibility.md`，集中记录旧 schema/值到新 schema/data、旧动作到新动作 JSON 的映射；现有规划文档和组件清单只链接，不重复
- [x] 9.2 实现 `args_legacy_compat.dart`：旧 `getScriptTask` 返回转新 schema/values，旧 `putScriptArg` 和旧触发/执行动作转 `set` / `reset` / `group_reset` 新动作
- [x] 9.3 旧类型名称只保留在兼容层和兼容测试；`args_schema.dart` 不再做旧类型映射，直接交给核心时落到 `args.unknown-field`
- [x] 9.4 兼容测试覆盖旧类型全表、旧值归一、旧约束/枚举/默认值和全部动作；删除核心旧类型测试，改为兼容测试
- [x] 9.5 OAS `cards` 入仓用于展示，控制器支持分组重置回显。
- [x] 9.6 将兼容层从 `state/args` 移到 `ui/args/args_legacy_compat.dart`，同步移动兼容测试，补本地 `legacy/args_legacy.json` 和旧版 mainarea 读取路径；核心四个子目录不得 import 兼容层

## Workflow follow-up

- 本轮进入 apply：OAS 侧实现 `depends` 结构化条件、修改展示夹具 `DebugTask` 的分组、生成/提交 schema/data 两个产物并补同步测试；数据契约是 schema/data 同包和设置操作结果，本次不做 WS/RPC 网络，真实接入后续单独处理。OASX 侧按本节任务实现域骨架、契约、校验、假数据接口、回显状态、字段控件、两个共享主区的夹具页面和测试，不再只停留在规划。
- 实现按「域骨架与迁移 → schema 适配/分发 → 容器与字段 → 选择器 → 写回与状态 → 夹具与契约 → 测试与文档」拆提交，单个提交控制在 5 个文件以内。
- 组件清单是唯一盘点入口；实现任何新字段前先改清单，后续新增类型不得直接塞进页面。
- 完成并通过验证后归档本变更，将 `args` capability 合并进 `docs/openspec/specs/`。
