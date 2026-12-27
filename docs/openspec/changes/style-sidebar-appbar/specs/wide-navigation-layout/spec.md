# Wide Navigation Layout

## ADDED Requirements

### Requirement: 宽屏一级导航提供两种布局模式

宽屏 SHALL 支持两种一级导航布局模式：左侧竖排模式与顶部横排模式。应用 SHALL 默认使用左侧竖排模式。两种模式 SHALL 保持同一套一级菜单项、当前选中项和业务导航行为；切换模式 SHALL 保留当前业务目的地、已选实例与未提交草稿。中屏和窄屏 SHALL NOT 应用宽屏顶部横排布局。

#### Scenario: 默认模式

- **WHEN** 用户首次打开宽屏窗口
- **THEN** 应用 SHALL 使用左侧竖排模式显示一级菜单、二级菜单和主视区

#### Scenario: 切换布局模式

- **WHEN** 用户在宽屏窗口内从左侧竖排模式切换到顶部横排模式
- **THEN** 应用 SHALL 保留当前业务目的地，只改变一级菜单的容纳位置；当前选中一级菜单 SHALL 在两种模式中保持一致

#### Scenario: 中屏与窄屏不受影响

- **WHEN** 窗口处于中屏或窄屏比例
- **THEN** 应用 SHALL NOT 提供或应用顶部横排宽屏布局，中屏 SHALL 保持抽屉式两级菜单与 AppBar

### Requirement: 顶部横排导航使用液态玻璃胶囊

顶部横排模式 SHALL 使用 `liquid_glass_widgets` 的液态玻璃胶囊模板作为一级导航容器，并与窄屏液态玻璃底栏引用同一个模板。玻璃、圆角、间距、图标与标签、滑动指示器、按压和切换动效 SHALL 与 `GlassTabBar.bottom` 示例库的底部胶囊 demo 一模一样，SHALL NOT 使用自制近似材质或自行更换默认参数。顶部横排胶囊 SHALL 放在固定高度的 AppBar 内，采用适合该高度的较小胶囊高度，不能沿用超出 AppBar 的 102dp 高度；胶囊宽度 SHALL 按一级菜单内容取合适值，SHALL NOT 占满整条横向空间。一级菜单 SHALL 从左到右显示为“主页”“设置”“实例X”，其中“主页”和“设置” SHALL 只显示图标、不显示文字标签；`实例X` 按当前实例列表展开并将实例名显示在图标右侧。

#### Scenario: 一级菜单顺序和图标

- **WHEN** 顶部横排模式渲染一级导航
- **THEN** 首个 tab SHALL 为“主页”且只显示图标，第二个 SHALL 为“设置”且只显示图标，其余 SHALL 为各实例，实例名 SHALL 显示在对应图标右侧；“主页”和“设置”下方或旁边 SHALL NOT 显示文字；胶囊 SHALL NOT 占满整条 AppBar

#### Scenario: 选中态跟随导航

- **WHEN** 用户选择另一个一级菜单项
- **THEN** 胶囊内的滑动指示器 SHALL 移动到所选 tab，所选 tab SHALL 显示与库模板一致的液态玻璃选中态

#### Scenario: 与窄屏底栏模板一致

- **WHEN** 比较宽屏顶部胶囊与窄屏液态玻璃底栏的模板
- **THEN** 两处胶囊 SHALL 使用同一个库模板和同一组默认参数，除位置、尺寸适配、tab 数量和内容外，玻璃、圆角、间距、指示器、按压与切换动效 SHALL 一模一样

### Requirement: 顶部横排胶囊可横向滚动

顶部横排一级菜单超出胶囊可视宽度时，胶囊 SHALL 在胶囊内部横向滚动，SHALL NOT 把实例拆成第二行或第二条胶囊。用户 SHALL 能通过向左或向右滑动胶囊露出前面或后面的实例；滚动 SHALL NOT 改变胶囊模板的视觉和交互反馈。

#### Scenario: 实例很多

- **WHEN** 宽屏窗口内实例数量使全部一级菜单超出胶囊可视宽度
- **THEN** 用户 SHALL 可以水平滑动胶囊来查看被遮住的前方或后方实例，胶囊 SHALL 保持单行

#### Scenario: 胶囊滚动后选择实例

- **WHEN** 用户滑动胶囊使某个实例可见并选择它
- **THEN** 应用 SHALL 将该实例设为当前一级菜单，并沿用现有实例总览和任务树的导航行为

### Requirement: 宽屏两种模式都保留 AppBar

宽屏**左侧竖排**与**顶部横排**、中屏、窄屏和独立页 SHALL 显示 AppBar。顶部横排 SHALL 保留 AppBar 左侧的展开/收起菜单按钮和 logo，SHALL 删除 AppBar 中间的 `OASX · 首页`、`OASX · 外观` 等 `OASX · XXX` 原标题文字字段，并在 logo 右侧显示液态玻璃一级导航胶囊。AppBar 的返回、工具和动作 SHALL 仍由可定制组件按调用方输入提供；布局 SHALL NOT 写死 `OASX / OAS1 / 总览` 或某一组固定图标。Windows 与其他平台的窗口层 SHALL 保留拖拽区域及平台窗口控制按钮。

#### Scenario: 顶部横排保留 AppBar 并替换标题区

- **WHEN** 用户处于宽屏顶部横排模式
- **THEN** AppBar SHALL 显示展开/收起按钮与 logo；`OASX · XXX` 标题文字字段 SHALL 不显示且不保留占位；一级菜单胶囊 SHALL 在 logo 右侧，剩余空间留给空白、拖拽区和窗口控制

#### Scenario: 左侧竖排保留 AppBar 标题

- **WHEN** 用户处于宽屏左侧竖排模式
- **THEN** AppBar SHALL 保持展开/收起按钮、logo 和原有标题行为

#### Scenario: AppBar 其他内容可定制

- **WHEN** AppBar 组件接收不同的返回、工具或动作配置
- **THEN** 对应模式 SHALL 显示传入的内容与操作，布局 SHALL NOT 强制显示某一组固定图标

#### Scenario: 非 Windows 平台

- **WHEN** 应用在非 Windows 平台运行宽屏顶部横排
- **THEN** AppBar 中的展开/收起按钮、logo、标题字段移除和按内容定宽的胶囊规则 SHALL 保持一致

### Requirement: AppBar 高度与老 OASX 一致

本次变更 SHALL NOT 修改 AppBar 的高度，也不 SHALL 让宽屏模式切换改变 AppBar 高度。AppBar 高度 SHALL 继续保持老 OASX 的既有值；顶部横排胶囊 SHALL 适配该固定高度，不能通过放大胶囊或外层容器改变 AppBar 高度。

#### Scenario: 宽屏顶部横排

- **WHEN** 用户从左侧竖排切换到顶部横排
- **THEN** AppBar SHALL 继续显示且高度保持原有值；顶部胶囊 SHALL 位于 AppBar 内，不把 AppBar 撑高

#### Scenario: 其他模式

- **WHEN** 宽屏左侧竖排、中屏、窄屏或独立页显示 AppBar
- **THEN** AppBar 高度 SHALL 与变更前一致

### Requirement: 顶部横排的二级菜单保持独立

顶部横排 SHALL 只改变一级菜单的位置。当前一级菜单的二级菜单 SHALL 继续按现有分组树显示，SHALL 保留 `ThemeSurface` 卡片表面，且 SHALL NOT 被合并进一级胶囊；二级菜单仍应能区分当前实例的总览和任务树。

#### Scenario: 显示二级菜单卡片

- **WHEN** 用户处于宽屏顶部横排模式并选中某个一级菜单
- **THEN** 该一级菜单对应的二级菜单 SHALL 仍以 `ThemeSurface` 卡片显示，选择二级项 SHALL 沿用现有业务目的地导航
