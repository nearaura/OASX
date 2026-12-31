# Mobile Liquid Glass Bar

## ADDED Requirements

### Requirement: 窄屏底栏使用液态玻璃胶囊

窄屏 SHALL 使用 `GlassTabBar.bottom` 作为底部导航，SHALL NOT 继续使用普通 `NavigationBar` 作为主底栏。窄屏底栏 SHALL 使用 `liquid_glass_widgets` 示例库的底部胶囊模板，并与宽屏顶部横排胶囊共享同一个模板；除位置、tab 数量和内容外，玻璃、圆角、间距、图标与标签、滑动指示器、按压与切换动效 SHALL 与库 demo 一模一样，SHALL NOT 使用自制近似实现或自行更换默认参数。

#### Scenario: 窄屏渲染底栏

- **WHEN** 窗口处于窄屏比例
- **THEN** 主界面 SHALL 在底部显示与 `GlassTabBar.bottom` 示例模板一致的液态玻璃胶囊，而不是普通 Material `NavigationBar`

#### Scenario: 与宽屏顶部胶囊使用同一模板

- **WHEN** 用户分别查看宽屏顶部横排导航和窄屏液态玻璃底栏
- **THEN** 两处 SHALL 呈现同一套液态玻璃胶囊的视觉与交互反馈，包括指示器、按压和切换动效，不得出现两种近似样式

#### Scenario: 选中 tab

- **WHEN** 用户点击底栏中的 `主视图` 或 `/app/menu`
- **THEN** 底栏选中态 SHALL 与液态玻璃 demo 一致，且导航结果与原有窄屏行为一致

### Requirement: 窄屏四个 tab 顺序

窄屏底栏 SHALL 包含四个等宽 tab，从左到右固定为：`主视图` → 空 tab → 空 tab → `/app/menu`。`主视图` SHALL 位于最左，`/app/menu` SHALL 位于最右，两个空 tab SHALL 位于中间。四个 tab 的总数与顺序 SHALL 在窄屏中稳定显示。

#### Scenario: tab 排列

- **WHEN** 窄屏底栏显示
- **THEN** 底栏 SHALL 从左到右依次显示 `主视图`、空 tab、空 tab、`/app/menu` 入口

#### Scenario: 原有目的地行为

- **WHEN** 用户点击 `主视图`
- **THEN** 应用 SHALL 回到最近选中的主视图业务目的地

#### Scenario: 菜单入口行为

- **WHEN** 用户点击最右侧的 `/app/menu` 入口
- **THEN** 应用 SHALL 打开窄屏一级菜单路由，沿用现有的返回与二级菜单选择行为

### Requirement: 空 tab 不导航

两个空 tab SHALL 可被点击并显示选中态，但 SHALL NOT 跳转到其他页面或改变当前业务目的地。空 tab SHALL NOT 注册业务路由，也 SHALL NOT 触发实例、任务或设置的导航。空 tab 的图标、标签与未来用途不在本变更范围内。

#### Scenario: 点击空 tab

- **WHEN** 用户在窄屏底栏点击任一空 tab
- **THEN** 底栏 SHALL 显示该 tab 的选中态，当前业务页面和路由 SHALL 保持不变

#### Scenario: 空 tab 不产生业务导航

- **WHEN** 空 tab 被选中
- **THEN** 应用 SHALL NOT 进入新的业务路由，也 SHALL NOT 修改当前实例或任务选择

### Requirement: 窄屏菜单路由保持不变

窄屏菜单页与二级菜单页 SHALL 保持现有路由、返回按钮和返回目标。底栏换成液态玻璃胶囊 SHALL NOT 改变 `/app/menu`、`/app/menu/<分组>` 的跳转语义，只是把 `/app/menu` 入口从原来的第二个位置移到最右侧第四个位置。

#### Scenario: 从菜单返回

- **WHEN** 用户在窄屏二级菜单页选择返回
- **THEN** 应用 SHALL 回到窄屏一级菜单页；窄屏底栏 SHALL 仍能通过 `主视图` 回到最近选中的业务目的地
