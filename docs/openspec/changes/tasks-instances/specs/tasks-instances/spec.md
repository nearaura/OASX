# 任务与实例

## Purpose

区分任务模板和持久化任务实例，让显示方案只组织已有实例，并把显示方案、任务分组和实例的低频管理集中到右侧任务配置主视图。

## ADDED Requirements

### Requirement: 任务实例模型

每个 OAS 实例下的任务模板 SHALL 可以拥有多个持久化任务实例。每个任务实例 SHALL 有稳定的任务实例 ID、所属 OAS 实例、所属任务模板、实例名、启用状态、独立的 scheduler、params 和运行状态。修改或启停一个实例 SHALL NOT 隐式修改同一模板的其他实例。

任务实例标签 SHALL 使用「模板@实例名」；实例名为 `default` 时 SHALL 省略 `@default`，只显示模板名。显示名和稳定 ID SHALL 分离，选择、路由和管理操作 SHALL 使用稳定 ID。同一 OAS 实例、同一任务模板下的实例名 SHALL 唯一；跨模板或跨 OAS 实例允许出现相同实例名。

实例图标 SHALL 属于任务模板并由模板固定指定。同一模板的多个实例 SHALL 共用该图标，实例 SHALL NOT 单独修改图标；创建或复制出的实例 SHALL 继续使用模板图标。

任务实例 SHALL 属于 OAS 实例，而不属于某个显示方案。实例的 scheduler、params、启用状态和运行状态 SHALL 独立于显示方案保存。删除任务实例 SHALL 清理它在全部显示方案中的分组引用；SHALL NOT 删除其他任务实例、任务分组或显示方案。

#### Scenario: 同一模板的多个实例

- **WHEN** 一个任务模板有实例 `xx1` 和 `xx2` 两个持久化实例
- **THEN** 两条实例 SHALL 分别显示「模板@xx1」和「模板@xx2」，SHALL 使用各自的稳定 ID，并可分别启停或修改 scheduler、params，同时 SHALL 共用模板图标

#### Scenario: 默认实例的显示名

- **WHEN** 某个任务实例的实例名为 `default`
- **THEN** 该实例 SHALL 只显示任务模板名，SHALL NOT 显示 `@default`，但选择、路由和管理请求 SHALL 继续使用其稳定 ID

#### Scenario: 同模板重名被拒绝

- **WHEN** 用户在同一个 OAS 实例的同一个任务模板下创建或重命名为已存在的实例名
- **THEN** 该操作 SHALL 被拒绝并即时提示重名，已有的两个实例 SHALL NOT 被静默覆盖或合并

#### Scenario: 实例独立配置

- **WHEN** 用户调整同一模板下实例 A 的 scheduler、params 或启用状态
- **THEN** 实例 B 的 scheduler、params 和启用状态 SHALL 保持不变

#### Scenario: 删除实例清理引用

- **WHEN** 用户删除一个被多个显示方案引用的任务实例
- **THEN** 该实例 SHALL 从这些方案的任务分组中移除，其他实例、任务分组和显示方案 SHALL 保留

### Requirement: 显示方案与任务分组模型

任务组织 SHALL 使用「显示方案 → 任务分组 → 任务实例」三层语义。左侧任务定义卡片和配置页的分组树 SHALL 只展开后两层；显示方案 SHALL 在配置页顶部以紧凑方案栏表达，SHALL NOT 作为树的第三级。任务模板 SHALL NOT 作为另一层树结点。

显示方案 SHALL 按 OAS 实例保存。每个方案 SHALL 定义自己的任务分组、分组顺序和实例归属，方案类型由后端提供。每个 OAS 实例的全部任务实例 SHALL 都能在当前显示方案中出现；未加入当前方案任何分组的实例 SHALL 显示在「未分组」，SHALL NOT 因为缺少分组引用而消失。一个任务实例在同一显示方案中 SHALL 最多属于一个任务分组；同一实例 SHALL 可以出现在多套显示方案中，但这 SHALL 是同一个实例，不是副本。

任务分组 SHALL 可以混合不同任务模板的实例。分组顺序 SHALL 是当前显示方案的属性。显示方案的创建、切换、复制或删除 SHALL NOT 创建、复制、删除或修改任何任务实例，也 SHALL NOT 改变实例的 scheduler、params 或启用状态。新建没有用户分组的显示方案时，该 OAS 实例的任务实例 SHALL 在方案中显示为「未分组」。

应用 SHALL 按 OAS 实例记住最近选择的显示方案；再次进入配置页或应用时，可用时 SHALL 恢复，不可用时 SHALL 回退到可用方案。当前方案无法恢复且没有可用方案时，配置页 SHALL 显示创建方案的空态。

#### Scenario: 方案与分组不是树的一层

- **WHEN** 用户打开任务配置页并切换到另一显示方案
- **THEN** 顶部 SHALL 显示当前方案栏，下方 SHALL 只显示「任务分组 → 任务实例」树；任何任务实例 SHALL NOT 因为方案或模板而出现额外层级

#### Scenario: 新方案只改变视觉组织

- **WHEN** 用户新建一个没有用户分组的显示方案
- **THEN** 该 OAS 实例的全部任务实例 SHALL 在方案中可见并显示在「未分组」，SHALL NOT 产生副本，也 SHALL NOT 改变它们的 scheduler、params 或启用状态

#### Scenario: 同一实例跨方案复用

- **WHEN** 同一个任务实例同时出现在方案 A 和方案 B 中
- **THEN** 两个方案中的该实例 SHALL 使用同一稳定 ID 和同一份实例配置；改变方案 A 中的分组归属 SHALL NOT 改变方案 B 的分组归属

#### Scenario: 分组混合模板

- **WHEN** 用户把不同任务模板的实例放入同一任务分组
- **THEN** 该分组 SHALL 能在同一层级下显示这些实例；每个实例仍 SHALL 只能在该方案中属于这一个分组

#### Scenario: 未分组不消失

- **WHEN** 某个任务实例没有加入当前显示方案的任何用户任务分组
- **THEN** 该实例 SHALL 在「未分组」下可见，SHALL NOT 从任务树或配置页消失

#### Scenario: 恢复当前方案

- **WHEN** 用户关闭配置页或应用，之后重新进入同一 OAS 实例的配置页
- **THEN** 若上次选择的显示方案仍可用，应用 SHALL 恢复该方案；若不可用，应用 SHALL 选择可用方案；若没有可用方案，页面 SHALL 显示创建方案的空态

### Requirement: 任务配置主视图

应用 SHALL 提供 `TaskConfigView`，路由 SHALL 为 `/app/instances/:instanceId/taskconfigview`，路由元数据标题 SHALL 为「任务配置」。该页面 SHALL 归 `ui/tasks/`，SHALL 是主视图而不是独立页，也 SHALL NOT 新增二级菜单叶结点。

打开任务配置页 SHALL 以页面级切换占据原调度器、运行队列和日志所在的右侧主工作区；左侧导航和任务定义卡片 SHALL 继续保留。任务配置页 SHALL NOT 用全窗口弹窗、遮罩或浮层替代。页面 SHALL 提供明确的「返回总览」；返回后 SHALL 恢复调度器、运行队列和日志内容。

配置页顶部 SHALL 使用紧凑的显示方案工具区，包含当前方案名称、短类型标签和方案操作入口；其他方案通过紧凑选择器、短列表或标签入口呈现，SHALL NOT 为每个方案创建大卡片、宽侧栏或全部展开的面板。工具区下方 SHALL 只展示当前方案的两级任务树；SHALL NOT 增加任务模板层。配置页 SHALL NOT 替代实例的 scheduler、params 设置页面。

配置页是页面级主视图，SHALL NOT 作为左侧任务树中的一个叶结点；左侧任务树的呈现、搜索和唯一入口行为归 navigator。

#### Scenario: 从任务定义卡片进入配置页

- **WHEN** 用户点击左侧任务定义卡片底部的唯一「任务配置」入口
- **THEN** 应用 SHALL 进入当前 OAS 实例的 `/app/instances/:instanceId/taskconfigview`，右侧主工作区 SHALL 显示 `TaskConfigView`，左侧任务定义卡片 SHALL 保留，SHALL NOT 出现遮罩或弹窗

#### Scenario: 直接打开配置页

- **WHEN** 用户直接打开或刷新 `/app/instances/oas1/taskconfigview`
- **THEN** 应用 SHALL 解析 `oas1` 并显示该实例的 `TaskConfigView`

#### Scenario: 从配置页返回总览

- **WHEN** 用户点击「返回总览」
- **THEN** 右侧主工作区 SHALL 恢复当前 OAS 实例的调度器、运行队列和日志，SHALL NOT 把配置页内容保留为浮层

#### Scenario: 配置页的层级

- **WHEN** 配置页显示一个包含多个分组和实例的显示方案
- **THEN** 顶部 SHALL 是方案工具区，下面 SHALL 是「任务分组 → 任务实例」两级树；方案栏 SHALL NOT 成为树的一级，任务模板 SHALL NOT 成为第三级

#### Scenario: 配置页不替代实例设置

- **WHEN** 用户需要编辑某个任务实例的 scheduler 或 params
- **THEN** 用户 SHALL 继续进入该实例现有的设置页面；配置页 SHALL NOT 重做或替代该设置页面

### Requirement: 显示方案管理

显示方案 SHALL 支持创建、复制、重命名、删除和切换，SHALL 显示后端提供的方案类型。方案类型由后端定义，前端 SHALL NOT 自行限制可存在的类型。

创建方案 SHALL 创建新的显示方案，SHALL NOT 复制或创建任务实例。复制方案 SHALL 复制源方案的分组、分组顺序和实例归属，SHALL NOT 复制任务实例；同一实例在两套方案中 SHALL 仍为同一实例。删除方案 SHALL 只移除该方案的配置及其分组引用，SHALL NOT 删除任务实例或其他方案。

删除方案前 SHALL 显示确认并展示后端响应。前端 SHALL NOT 仅因方案名为 `default`、方案类型或当前被选中而本地禁止删除；若后端拒绝，方案 SHALL 保留并显示失败原因。删除当前方案后，应用 SHALL 回退到可用方案；没有可用方案时 SHALL 显示创建方案的空态。

方案切换和方案操作 SHALL 只改变当前显示与分组配置，SHALL NOT 改变实例的 scheduler、params、启用状态或运行状态。

#### Scenario: 创建显示方案

- **WHEN** 用户在配置页新建显示方案
- **THEN** 新方案 SHALL 可被选择，初始没有用户任务分组；该 OAS 实例的任务实例 SHALL 在下方的「未分组」中出现，SHALL NOT 产生实例副本

#### Scenario: 复制显示方案

- **WHEN** 用户复制一个包含分组和归属的显示方案
- **THEN** 新方案 SHALL 包含相同的分组、分组顺序和实例归属，任务实例数量 SHALL 保持不变

#### Scenario: 重命名和切换方案

- **WHEN** 用户重命名当前方案或切换到另一方案
- **THEN** 方案栏和下方任务树 SHALL 显示新名称或新方案的结果，任务实例的 scheduler、params、启用状态和运行状态 SHALL 保持不变

#### Scenario: 后端决定能否删除

- **WHEN** 用户请求删除 `default` 或当前方案
- **THEN** 前端 SHALL 发出请求并显示后端结果；后端允许时方案 SHALL 被删除并处理当前方案回退，后端拒绝时方案和其归属 SHALL 保留并显示失败原因

#### Scenario: 显示方案类型

- **WHEN** 后端返回多个显示方案类型
- **THEN** 配置页 SHALL 呈现方案的类型标签，并允许在可用方案类型内操作，SHALL NOT 把类型硬编码成前端固定集合

#### Scenario: 没有可用方案

- **WHEN** 当前 OAS 实例没有任何可用显示方案
- **THEN** 配置页 SHALL 显示创建方案的空态，SHALL NOT 把空树伪装成已有方案

### Requirement: 任务分组管理

任务分组管理 SHALL 作用于当前显示方案。分组 SHALL 支持创建、复制、重命名和删除；这些操作 SHALL NOT 创建任务实例。分组 SHALL 可以包含不同任务模板的实例。

任务分组的显示顺序 SHALL 属于当前显示方案。桌面端 SHALL 提供分组标题旁的专用拖拽把手，并显示插入位置和目标反馈；同时 SHALL 始终提供「上移」和「下移」入口，拖拽与上下移动 SHALL 调用同一种排序语义。

删除非空任务分组时，SHALL NOT 静默丢失实例。默认处理 SHALL 是把该分组中的实例转入当前方案的「未分组」，并在删除前显示确认；若后端采用其他处理，以前端展示的后端响应为准。

「未分组」SHALL 是系统保底节点，SHALL NOT 作为普通用户分组参与创建、复制、重命名或删除。配置页 SHALL 提供「未分组」作为实例的可见落点和移动目标，即使它当前为空，也必须能接收移出分组的实例。复制任务分组 SHALL 在同一方案内创建新分组且不复制实例归属，源分组和实例 SHALL 保持不变。

#### Scenario: 创建、重命名和删除分组

- **WHEN** 用户在当前显示方案创建、重命名或删除一个任务分组
- **THEN** 变化 SHALL 只作用于当前方案的分组配置，SHALL NOT 创建或删除任务实例

#### Scenario: 复制任务分组

- **WHEN** 用户复制一个包含若干实例的任务分组
- **THEN** 新分组 SHALL 在同一方案内创建，实例 SHALL 仍只属于源分组，SHALL NOT 同时出现在两个分组中

#### Scenario: 两种排序入口

- **WHEN** 用户拖动分组标题旁的拖拽把手，或点击该分组的「上移」/「下移」入口
- **THEN** 两种入口 SHALL 更新同一分组顺序，并 SHALL 在插入位置和目标处给出清晰反馈

#### Scenario: 删除非空分组

- **WHEN** 用户删除一个包含实例的任务分组并确认
- **THEN** 该分组中的实例 SHALL 转入当前方案的「未分组」（或按后端响应处理），SHALL NOT 静默消失；用户 SHALL 在删除前看到确认

#### Scenario: 未分组作为移动目标

- **WHEN** 当前方案没有未分组实例，用户仍需要把某个实例移出分组
- **THEN** 配置页 SHALL 提供可用的「未分组」目标，使实例可以移入并在该节点下显示

### Requirement: 任务实例管理

任务实例 SHALL 支持创建、重命名、复制、删除、启用、停用和移动归组。创建实例时 SHALL 能选择现有任务模板并填写实例名；实例名 SHALL 在同一 OAS 实例、同一模板下唯一，并在输入时即时校验。

复制实例 SHALL 创建同一任务模板下的新实例，使用新的稳定 ID；复制出的实例 SHALL 默认停用，并 SHALL 继续使用模板固定图标。重命名 SHALL 使用行内编辑并立即校验重名；冲突时 SHALL NOT 覆盖或合并已有实例。

删除实例前 SHALL 显示确认，并提示实例是否正在运行、正在排队或被 Goal 引用等风险。`default` 实例是否允许删除 SHALL 由后端决定；前端 SHALL 发出请求并展示结果，SHALL NOT 因为本地推断而隐藏实例或预设禁止规则。删除失败时，实例和它在各方案中的分组引用 SHALL 保留，并 SHALL 显示可理解的失败原因。

启用和停用 SHALL 是实例级操作，可以在任务配置页执行；左侧任务定义卡片只显示状态，不提供直接启停入口。任务实例的 scheduler、params、启用状态和运行状态 SHALL 不受显示方案切换或分组变更影响。实例的 scheduler / params 编辑继续使用现有实例设置页，配置页不重做该编辑页面。

#### Scenario: 创建任务实例

- **WHEN** 用户在当前 OAS 实例选择任务模板并输入唯一实例名创建任务实例
- **THEN** 应用 SHALL 创建拥有新稳定 ID 的持久化任务实例；该实例 SHALL 在当前及所有可用显示方案中可见，并按分组或「未分组」显示

#### Scenario: 重命名实例实时校验

- **WHEN** 用户把实例重命名为同模板下已存在的实例名
- **THEN** 输入过程 SHALL 立即提示重名，SHALL NOT 提交冲突名称或覆盖既有实例

#### Scenario: 复制实例默认停用

- **WHEN** 用户复制一个正在使用的任务实例
- **THEN** 新实例 SHALL 拥有新稳定 ID、同一模板和模板图标，SHALL 默认停用；源实例的启用状态和配置 SHALL 保持不变

#### Scenario: 删除实例的风险确认

- **WHEN** 用户删除一个运行中、排队中或被 Goal 引用的实例
- **THEN** 应用 SHALL 在确认中提示对应风险，并在用户确认后发送删除请求

#### Scenario: 默认实例由后端决定

- **WHEN** 用户请求删除 `default` 实例且后端拒绝
- **THEN** 实例 SHALL 保留在当前树和所有引用它的方案中，界面 SHALL 显示后端返回的失败原因

#### Scenario: 配置页启停

- **WHEN** 用户在任务配置页启用或停用一个任务实例
- **THEN** 该实例的启用状态 SHALL 更新，左侧任务定义卡片 SHALL 按同一状态显示，实例的 scheduler、params 和其他实例 SHALL 不变

#### Scenario: 移动归组

- **WHEN** 用户把一个实例从当前分组移动到另一个分组或「未分组」
- **THEN** 只 SHALL 改变该实例在当前显示方案中的归属，SHALL NOT 复制实例或修改其 scheduler、params、启用状态

### Requirement: 跨平台与边界

删除、创建、重命名、复制、启用 / 停用和分组管理 SHALL 通过明确的点击或触摸入口完成；右键 SHALL NOT 是必要入口，悬停或隐藏手势 SHALL NOT 是唯一入口。分组排序和实例归组 SHALL 提供拖拽以外的上移 / 下移或「移动到…」替代入口，替代入口与拖拽 SHALL 使用同一语义。

手机端 SHALL 与桌面端保持相同的信息语义和操作名称；使用单列布局，配置页在下方或全宽区域展开，不依赖横向滚动，不减少配置和操作能力。允许使用删除确认弹窗或确认状态，但配置页本身 SHALL NOT 变成全窗口弹窗或遮罩。

本变更 SHALL 不实现左侧任务定义卡片的呈现、搜索和唯一入口（归 navigator），SHALL NOT 实现右侧总览的展示编排栏，SHALL NOT 把任务实例维度加入总览主视图或设置页，也 SHALL NOT 重做实例的 scheduler / params 设置页。

#### Scenario: 移动端单列

- **WHEN** 用户在手机尺寸打开任务配置页
- **THEN** 显示方案工具区、任务分组树、实例操作和确认 SHALL 以单列呈现，SHALL NOT 依赖横向滚动，核心操作 SHALL 与桌面端相同

#### Scenario: 不依赖右键或拖拽

- **WHEN** 用户使用触摸或键盘需要排序分组或移动实例
- **THEN** 用户 SHALL 能通过「上移」/「下移」和「移动到…」完成同样目的，SHALL NOT 必须使用右键或拖拽

#### Scenario: 不重做实例设置页

- **WHEN** 用户需要修改任务实例的 scheduler 或 params
- **THEN** 应用 SHALL 继续使用现有实例设置页，配置页 SHALL NOT 提供替代的 scheduler / params 编辑器

#### Scenario: 不修改总览和设置

- **WHEN** 用户查看当前 OAS 实例的总览主视图或设置页
- **THEN** 本变更 SHALL NOT 增加任务实例入口、筛选、列表或重复项，也 SHALL NOT 并入右侧总览的展示编排栏
