# 总览

## Purpose

为每个实例提供总览页面，并允许在设置中选择开发者提供的右侧展示预设：OASX 经典和 Solana 总览。两个预设共用同一套调度器面板：调度器卡片头沿用老版 OASX，运行中与队列/等待合并卡按 Figma；Solana 总览内提供 pic、当前任务、游戏资源、Goal、日志五个区域的显隐与排序。

## ADDED Requirements

### Requirement: 单实例总览按实例隔离

应用 SHALL 在 `/app/instances/:instanceId/overview` 展示由 `instanceId` 指定的实例总览。调度器任务 SHALL 从该实例的任务 provider 读取；任务指标、游戏资源、Goal 和设备浏览图 SHALL 从该实例的 `overviewDetailsProvider` 读取；日志和运行状态 SHALL 从该实例的总览/任务状态读取。Widget MUST NOT 内置固定演示数值、使用其他实例的 provider 状态或显示 Figma 示例截图。当前 `overviewDetailsProvider` 的初始种子沿用既有示例数据，真实后端接入后替换；MUST NOT 把种子视为真实运行状态。预设选择 MUST NOT 改变数据来源。

#### Scenario: 打开指定实例

- **WHEN** 用户打开实例 B 的总览
- **THEN** 共用调度器面板、右侧日志、当前任务、游戏资源、Goal 和设备浏览图显示实例 B 的数据，不显示实例 A 的数据

#### Scenario: 切换实例

- **WHEN** 用户从实例 B 的总览切到实例 C 的总览
- **THEN** 当前预设保持不变，页面内容变为实例 C 的数据

#### Scenario: Riverpod 更新详情

- **WHEN** 当前实例的 `overviewDetailsProvider` 通知器更新任务指标、游戏资源或 Goal
- **THEN** 对应区域立即重绘，另一实例的总览详情不受影响

### Requirement: 总览右侧预设设置

设置 → 外观 SHALL 提供「总览右侧」选项，列出 `OASX 经典` 和 `Solana 总览`。选择 SHALL 持久化并在重开应用后恢复；没有保存值或保存值无法识别时 SHALL 回退到 `OASX 经典`。该设置 SHALL 是全局外观偏好，切换后所有实例的总览右侧使用所选预设。

#### Scenario: 默认值

- **WHEN** 用户从未设置过总览右侧
- **THEN** 总览右侧使用 `OASX 经典`

#### Scenario: 选择并持久化

- **WHEN** 用户在设置中选择 `Solana 总览` 并重启应用
- **THEN** 设置仍显示 `Solana 总览`，总览右侧也使用 `Solana 总览`

#### Scenario: 影响所有实例

- **WHEN** 用户选择 `Solana 总览`，然后分别打开实例 A 和实例 B 的总览
- **THEN** 两个实例的右侧都使用 Solana 布局，但各自显示自己的数据

#### Scenario: 非法保存值

- **WHEN** 持久化设置中的总览右侧值无法识别
- **THEN** 应用回退到 `OASX 经典`，不阻止总览显示

### Requirement: 两个预设共用调度器面板

`OASX 经典` 和 `Solana 总览` SHALL 使用同一套左侧调度器面板：调度器、运行中，以及一张包含「队列中」和「等待中」两节的合并卡。调度器卡片头 SHALL 按下一节的老版 OASX 样式显示；运行中、合并卡和任务行 SHALL 按 Figma 组织。合并卡 MUST NOT 拆成两张卡片，MUST NOT 保留与 Figma 不一致的「只看等待中」筛选按钮。任务行右侧 SHALL 按 Figma 显示小字号「设置」；队列/等待行 SHALL 在其左侧再显示上下移动图标，运行中行 MUST NOT 显示上下移动图标。

「设置」SHALL 保留进入对应任务参数/配置页的现有行为。调度器启停和任务数据 SHALL 保持当前实例语义。队列/等待行的上下移动图标本轮 SHALL 只按 Figma 呈现为视觉入口；本变更 MUST NOT 新增改变任务顺序的数据契约或调度接口。

#### Scenario: 两个预设使用同一面板

- **WHEN** 用户从 `OASX 经典` 切换到 `Solana 总览`
- **THEN** 左侧调度器、运行中、队列中与等待中合并卡的布局和内容保持同一套调度器面板，路由和实例不变

#### Scenario: 合并队列与等待

- **WHEN** 当前实例同时有队列中任务和等待中任务
- **THEN** 两类任务显示在同一张卡片内，分别以「队列中」「等待中」为小节，不显示两张独立卡片

#### Scenario: 行右侧控件

- **WHEN** 用户查看运行中、队列中或等待中任务行
- **THEN** 运行中行右侧只有小字号「设置」；队列/等待行右侧有上下移动图标和「设置」

#### Scenario: 打开任务设置

- **WHEN** 用户点击任务行右侧的「设置」
- **THEN** 打开该任务的参数/配置页，行为与现有任务设置入口一致

### Requirement: 任务行右侧控件采用低强调样式

任务行右侧的「设置」和队列/等待行的上下移动图标 SHALL 使用主题三级文字色 `OasxColors.textTertiary` 作为低强调前景色；在亮色和暗色主题下 SHALL 随主题语义色切换，MUST NOT 使用 `TextButton` 默认主色或写死浅灰。队列/等待行中上下移动图标与「设置」SHALL 紧凑相邻，视觉间距为 6dp；MUST NOT 因按钮最小宽度或额外间隔产生多余留白。

#### Scenario: 任务行控件使用低强调颜色

- **WHEN** 用户在亮色或暗色主题查看任务行
- **THEN** 运行中行的「设置」、队列/等待行的「设置」和上下移动图标使用当前主题的三级文字色，不使用主色或固定浅灰

#### Scenario: 队列行图标与设置紧凑相邻

- **WHEN** 用户查看队列中或等待中任务行
- **THEN** 上下移动图标与「设置」之间只保留 6dp 视觉间距，没有按钮最小宽度或额外间隔产生的留白

### Requirement: 调度器卡片头采用老版 OASX 样式

两个预设的左侧调度器卡片 SHALL 直接沿用老版 OASX 的原始呈现：左侧标题，右侧状态指示和电源键，保留 48 高布局和现有启停行为；MUST NOT 使用单个状态圆点，也 MUST NOT 用自绘状态图标或 `AppIcons` 状态角色替代。运行中 SHALL 使用绿色 `SpinKitChasingDots`（22）；停止 SHALL 使用灰色 `Icons.donut_large_rounded`（26）；电源键 SHALL 使用 `Icons.power_settings_new_rounded`，并以 `isSelected` 表示运行状态。状态提示 SHALL 保留实例名，电源键 SHALL 保留启动/停止提示；当前数据只有运行/停止两态，MUST NOT 伪造旧版 warning/updating 状态。

#### Scenario: 调度器状态指示

- **WHEN** 用户查看左侧调度器卡片且实例处于运行或停止状态
- **THEN** 运行中显示绿色 `SpinKitChasingDots`，停止时显示灰色环形 `Icons.donut_large_rounded`；不再使用成功色单图标或自绘状态图标

#### Scenario: 减少动画

- **WHEN** 系统要求减少动画
- **THEN** 运行中仍显示 `SpinKitChasingDots` 组件，但暂停旋转和缩放动画，不持续调度帧

#### Scenario: 调度器启停

- **WHEN** 用户点击调度器卡片右侧的电源键
- **THEN** 实例调度器按现有行为启停，电源键提示和状态指示随之更新

### Requirement: 总览使用 Flutter Material Icons

Solana 顶部工具栏的八个按钮 SHALL 使用 Flutter Material Icons，MUST NOT 显示文字标签。总览页面的调度器停止/电源、任务行上下移动、设备预览空态和经典日志操作图标 SHALL 继续使用 Flutter Material Icons 的 Rounded 变体（`Icons.*_rounded`）。不使用 Figma 图形；运行中的 `SpinKitChasingDots` 是加载动画，保持老版 OASX 原样。游戏资源素材图标继续使用现有 `assets/item_icons/`；不新增图片资源。

#### Scenario: Solana 工具栏使用 Material 图标

- **WHEN** 用户查看 Solana 顶部工具栏
- **THEN** 五个区域分别使用 Material 的屏幕、任务时钟、库存箱、靶心和方形带边框的日志文档图标；日志跟随开启时显示圆框暂停，关闭时显示圆框继续；复制和清空保留原有图标

#### Scenario: 总览其余图标使用 Rounded

- **WHEN** 用户查看调度器、任务行、日志工具栏或设备预览空态
- **THEN** 停止指示使用 `Icons.donut_large_rounded`，电源使用 `Icons.power_settings_new_rounded`，任务行上下移动使用 `Icons.swap_vert_rounded`，经典日志跟随使用 `Icons.flash_off_rounded`/`Icons.flash_on_rounded`，两个预设的复制/清空使用 `Icons.content_copy_rounded`、`Icons.delete_outline_rounded`，设备预览空态使用 `Icons.image_rounded`，窄屏无信号使用 `Icons.broken_image_rounded`

### Requirement: 工具栏布局与开关配色统一

Solana 工具栏两组按钮 SHALL 使用相同的占位、图标尺寸和组内中心距，宽度不足时两组等比例缩小。区域显隐与日志自动跟随 SHALL 共用状态配色：开启使用 `colorScheme.onSurface`，关闭使用向 `colorScheme.surface` 弱化的中性色；MUST NOT 使用 `colorScheme.primary` 表示开关状态。显隐同时通过区域内容和提示说明，日志跟随仍以不同图形表示状态。复制和清空不使用开关配色，无日志时禁用。

#### Scenario: 亮色主题下的开关

- **WHEN** 用户在亮色主题下查看区域显隐或日志自动跟随
- **THEN** 开启图标近黑，关闭图标浅灰；关闭的开关仍可操作

#### Scenario: 深色主题下的开关

- **WHEN** 用户在深色主题下查看区域显隐或日志自动跟随
- **THEN** 开启图标近白，关闭图标深灰；关闭的开关仍可操作

#### Scenario: 工具栏宽度不足

- **WHEN** 工具栏宽度不足以容纳两组默认尺寸的按钮
- **THEN** 两组图标同比缩小，组内中心距保持一致

### Requirement: 左栏固定区与合并卡内部滚动

总览调度器列（含窄屏调度器页）SHALL 固定显示调度器卡、运行中卡和可见的 pic 预览；队列中与等待中合并卡 SHALL 占满剩余高度。整列 MUST NOT 形成覆盖全部卡片的滚动容器，OASX 经典和 Solana 总览均 SHALL 只在合并卡内部提供唯一的纵向滚动区。合并卡内容较少时 SHALL 铺满剩余高度；pic 不在调度器列时合并卡 SHALL 补满。默认 Solana 布局下，pic 预览 SHALL 固定在列底部并无需滚动即可看到。

#### Scenario: 合并卡内部滚动

- **WHEN** 当前实例的队列或等待任务多到超出一屏
- **THEN** 只有队列/等待合并卡内部滚动，调度器、运行中卡和可见预览停在原位，左侧整列不滚动

#### Scenario: 预览始终可见

- **WHEN** 用户打开默认 Solana 布局的总览
- **THEN** pic 预览固定在调度器列底部，不需要滚动即可看到，且不在合并卡的滚动内容内

#### Scenario: 预览隐藏后补满

- **WHEN** 用户隐藏 pic 或把 pic 移到右栏
- **THEN** 左侧不再显示预览，合并卡补满剩余高度，底部不留一块只有背景的空档

#### Scenario: 内容较少时铺满

- **WHEN** 队列和等待任务都很少
- **THEN** 合并卡仍占满调度器列剩余高度并铺到底部，而不是只按内容高度收缩

### Requirement: 预设切换保持共享调度器、路由和实例数据

切换预设 SHALL 只改变右侧展示和 Solana 的区域编排器（包括 Solana 编排器允许出现在调度器列底部的 pic），MUST NOT 重置共用调度器面板、运行状态、任务数据、路由或日志的自动滚动、复制、清空行为。所有展示总览的窗口布局 SHALL 使用所选预设。

#### Scenario: 切换预设时共用面板不变

- **WHEN** 用户从 `OASX 经典` 切换到 `Solana 总览`
- **THEN** 左侧调度器、运行中、队列/等待合并卡仍显示同一实例的数据，路由仍指向该实例

#### Scenario: 窗口尺寸变化

- **WHEN** 用户选中 `Solana 总览` 并把窗口调整到宽屏或窄屏
- **THEN** 右侧仍使用 Solana 布局，按可用宽度换行且不出现横向滚动，预设和编排状态保持

### Requirement: OASX 经典预设

`OASX 经典` 的右侧 SHALL 展示现有 OASX 日志面板，并保留跟随、复制、清空和自动滚动行为。该预设 MUST NOT 显示 Solana 的当前任务指标、游戏资源、Goal、顶部五区域图标或 pic。

#### Scenario: 选择 OASX 经典

- **WHEN** 用户选择 `OASX 经典`
- **THEN** 右侧只有现有日志视图，不出现指标、资源、Goal 卡片，也不出现 Solana 编排器

#### Scenario: 经典日志操作

- **WHEN** 用户在 `OASX 经典` 右侧执行跟随、复制或清空
- **THEN** 操作作用于当前实例的日志，行为与现有日志面板一致

### Requirement: Solana 五区域编排器

`Solana 总览` 顶部 SHALL 显示五个区域图标：`pic`（设备浏览图）、`current_task`（当前任务）、`game_resources`（游戏资源）、`goals`（Goal）、`logs`（日志）。五个图标 SHALL 使用 Flutter Material Icons，不新增图片资源。默认顺序 SHALL 为 `pic → current_task → game_resources → goals → logs`，默认五项全部可见。

右侧内容 SHALL 按图标顺序显示可见区域；默认 pic 在第一位并固定在调度器列底部，右侧显示当前任务、游戏资源、Goal、日志四张卡片。日志 MUST NOT 固定在最底部，SHALL 随排序移动。顶部工具栏 SHALL 固定，右侧内容区整体滚动；日志保留自身滚动。工具栏右侧的日志跟随、复制、清空入口 SHALL 继续存在。

#### Scenario: 默认五区域

- **WHEN** 用户第一次打开 `Solana 总览`
- **THEN** 顶部从左到右显示 pic、当前任务、游戏资源、Goal、日志五个图标，五项全部为显示状态；pic 固定在调度器列底部，右侧依次显示当前任务、游戏资源、Goal、日志

#### Scenario: 右侧默认卡片

- **WHEN** 用户查看默认 Solana 布局
- **THEN** 右侧显示当前任务、游戏资源、Goal、日志四张卡片，不把 pic 重复放在右侧

#### Scenario: 图标语义

- **WHEN** 用户查看 Solana 顶部图标
- **THEN** 五个图标分别是屏幕、任务时钟、库存箱、靶心和方形日志文档；按原图形提供拖拽反馈，不新增图片资源

#### Scenario: 日志随排序移动

- **WHEN** 用户把日志图标拖到当前任务之前
- **THEN** 日志区域立即移动到右栏内容顶部，工具栏仍固定在顶部，日志操作仍作用于当前实例日志

### Requirement: Solana 右栏日志高度

当 Solana 右栏的日志是最后一个可见区域时，日志面板 SHALL 撑满工具栏以下的剩余高度；日志 SHALL 保留 260 的最小高度，内容超出可用高度时由右侧内容区整体滚动。日志不在最后一个时 SHALL 保持 260 高度，MUST NOT 挤压后续区域。日志内部滚动 MUST NOT 被外层滚动取代，工具栏右侧的日志操作 SHALL 保持可用。

#### Scenario: 日志撑满剩余高度

- **WHEN** Solana 右栏的日志是最后一个可见区域且上方内容未占满可用高度
- **THEN** 日志面板底边与右栏内容区底边对齐，底部不再留下空白

#### Scenario: 日志不在最后

- **WHEN** 用户把日志图标移到其他可见区域之前
- **THEN** 日志保持 260 高度，后续区域仍按编排顺序显示并可滚动

#### Scenario: 内容超出高度

- **WHEN** 右侧内容总高度超过可用高度
- **THEN** 日志至少保留 260 高度，右侧内容区整体滚动，日志列表仍可独立滚动

### Requirement: 区域显示状态与拖动排序

点击 Solana 顶部图标 SHALL 切换对应区域显示状态；隐藏区域 SHALL 从内容和布局中移除，其他可见区域按顺序补位。再次点击 SHALL 恢复显示，并回到其排序位置。隐藏区域 MUST NOT 丢失排序位置，拖动排序 SHALL 同时作用于隐藏和显示的区域。

拖动图标 SHALL 改变五区域的顺序，右侧内容或 pic 的位置 SHALL 按新顺序立即重排。排序除拖动外 SHALL 提供键盘或辅助操作可用的等价上移/下移入口，并与拖动使用同一排序语义。五项全部隐藏时 SHALL 保留顶部图标行并显示轻量空态；MUST NOT 显示成加载失败。

#### Scenario: 点击隐藏

- **WHEN** 用户点击当前任务图标
- **THEN** 图标变浅，当前任务卡片从右侧内容移除，其他可见区域向上补位

#### Scenario: 再次点击恢复

- **WHEN** 当前任务被隐藏后，用户再次点击关闭态的当前任务图标
- **THEN** 图标恢复正常中性色，当前任务卡片回到原来的排序位置

#### Scenario: 拖动排序

- **WHEN** 用户将 Goal 图标拖到游戏资源图标之前
- **THEN** 右侧内容立即按新顺序显示，Goal 卡片位于游戏资源之前

#### Scenario: 隐藏项保留位置

- **WHEN** 用户隐藏某个区域、拖动其它图标后，再重新显示被隐藏的区域
- **THEN** 该区域回到它保留的排序位置，不被自动追加到末尾

#### Scenario: 全部隐藏

- **WHEN** 用户把五个区域全部隐藏
- **THEN** 顶部五个图标仍显示为关闭态，内容区显示空态，不显示加载失败

#### Scenario: 非拖动排序入口

- **WHEN** 用户不能使用拖动，只能使用键盘或辅助操作
- **THEN** 仍能通过等价的上移/下移操作调整区域顺序，结果与拖动一致

### Requirement: 编排状态持久化

Solana 五区域的顺序和显隐 SHALL 作为 UI 偏好持久化，重开应用或重新进入总览后恢复。存储缺失、缺项、重复或包含未知区域时 SHALL 归一化后继续显示，不得让总览无法加载。预设、顺序和显隐 SHALL 不改变任务配置、执行状态或调度顺序。

#### Scenario: 重开应用恢复

- **WHEN** 用户隐藏游戏资源并把日志拖到最前，然后重启应用并打开 Solana 总览
- **THEN** 游戏资源仍为隐藏状态，日志仍在最前

#### Scenario: 非法编排状态

- **WHEN** 持久化的五区域顺序包含未知区域或重复区域
- **THEN** 应用丢弃非法项并补齐缺失项，按合法顺序显示，不阻止总览打开

### Requirement: pic 的位置与预览比例

`pic` 是 Solana 五个可编排区域之一。pic 在图标顺序第一位且可见时，SHALL 固定在调度器列最底部的合并卡下方，不需要滚动即可看到，MUST NOT 在右栏重复显示；pic 在第一位但隐藏时 MUST NOT 显示左侧预览。pic 不在第一位且可见时 MUST NOT 显示左侧预览，SHALL 按图标顺序在右栏内容中占据对应位置；pic 不在第一位但隐藏时不显示任何 pic 内容。

设备浏览图 SHALL 保持 1280×720（16:9）画幅。实际显示宽度 SHALL 取所在区域可用宽度（调度器列或右栏内容宽度，由窗口布局决定），高度 SHALL 按 16:9 计算，并随窗口尺寸缩放；MUST NOT 固定为 1280×720 逻辑像素，MUST NOT 拉伸或裁切。预览数据缺失时 SHALL 使用明确的空态并保持同一画幅，不显示 Figma 示例截图。

#### Scenario: 默认 pic 在左栏底部

- **WHEN** Solana 使用默认顺序且 pic 可见
- **THEN** pic 固定在调度器列最底部，不需要滚动即可看到，右侧内容只显示其它四张卡片

#### Scenario: pic 移到右栏

- **WHEN** 用户把 pic 拖到第二位且 pic 可见
- **THEN** 调度器列不再显示预览，pic 按排序位置作为右栏区域显示

#### Scenario: pic 隐藏

- **WHEN** 用户点击 pic 图标使其隐藏
- **THEN** 调度器列和右栏都不显示设备浏览图，pic 图标显示为关闭态并保留排序位置

#### Scenario: pic 在第一位但隐藏

- **WHEN** pic 是第一位且被隐藏，其他区域可见
- **THEN** 调度器列底部没有预览，右栏按其余区域顺序正常显示

#### Scenario: 窗口缩放

- **WHEN** 用户改变窗口宽度
- **THEN** pic 保持 16:9，显示尺寸随所在区域的可用宽度变化，不固定为 1280×720 像素，也不拉伸或裁切

### Requirement: Solana 数据来自实例且缺失时显示空态

Solana 的任务指标、游戏资源、Goal、日志和设备浏览图 SHALL 使用当前实例的数据。当前任务指标、游戏资源、Goal 和预览 SHALL 来自该实例的 `overviewDetailsProvider`，调度器任务来自任务 provider。当前详情 provider 的初始种子沿用既有示例数据，真实后端接入后替换；Widget MUST NOT 内置固定演示数值、伪造截图或零值来冒充数据。当前实例没有提供某项数据（列表为空或预览为空）时，对应可见区域 SHALL 显示明确的空态，保留区域身份；Goal 数量 SHALL 由 provider 的 Goal 列表决定，MUST NOT 固定为样例的 6 个。

#### Scenario: 资源或 Goal 缺失

- **WHEN** 当前实例没有资源或 Goal 数据
- **THEN** 对应区域显示不可用或空态，不显示示例数量

#### Scenario: Goal 数量变化

- **WHEN** 实例 A 有 2 个 Goal，实例 B 有 4 个 Goal
- **THEN** 两个实例分别显示 2 个和 4 个 Goal 卡片，不固定显示 6 个

#### Scenario: 切换实例更新数据

- **WHEN** 用户从实例 A 切到实例 B，且两者资源数值不同
- **THEN** 同一 Solana 布局下显示实例 B 的资源数值，不残留实例 A 的数值

#### Scenario: 预览缺失

- **WHEN** 当前实例没有设备浏览图
- **THEN** pic 显示明确的空态并保持 16:9，不显示其它实例或 Figma 示例截图

### Requirement: 新增界面文案本地化

设置项名称、预设名称、区域标题、资源名、状态、空态和工具提示 SHALL 使用现有本地化机制提供中英文文案。切换应用语言后，这些文案 SHALL 更新。

#### Scenario: 切换语言

- **WHEN** 用户在中文和英文之间切换设置语言
- **THEN** 总览右侧设置、两个预设、Solana 区域标题、图标提示和空态文案随之切换
