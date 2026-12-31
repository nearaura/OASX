# App Skeleton

## MODIFIED Requirements

### Requirement: 宽屏骨架与窄屏底栏布局

宽屏 SHALL 显示左侧竖排一级菜单、二级菜单和主视区；同时 SHALL 提供顶部横排一级菜单模式。顶部横排模式下，一级菜单 SHALL 位于固定高度的 AppBar 内并使用按内容定宽、适配 AppBar 高度的液态玻璃胶囊，AppBar 左侧的展开/收起按钮和 logo SHALL 保留，`OASX · XXX` 标题文字字段 SHALL 移除；二级菜单与主视区 SHALL 位于 AppBar 下方，二级菜单 SHALL 保留 `ThemeSurface` 卡片。左侧竖排模式 SHALL 保留现有的宽屏导航、菜单展开/收起行为和 AppBar。默认模式 SHALL 为左侧竖排。窄屏 SHALL 使用液态玻璃底部胶囊，四个等宽 tab 从左到右为 `主视图`、空 tab、空 tab、`/app/menu`。

#### Scenario: 宽屏左侧竖排

- **WHEN** 宽屏处于默认模式
- **THEN** 宽屏从左到右 SHALL 显示一级菜单、二级菜单和主视区，原有菜单展开/收起入口和 AppBar SHALL 仍可用

#### Scenario: 宽屏顶部横排

- **WHEN** 用户切换到顶部横排模式
- **THEN** 一级菜单 SHALL 从左侧移到 AppBar 中 logo 右侧并显示为液态玻璃胶囊，AppBar 展开/收起按钮和 logo SHALL 保留，`OASX · XXX` 标题文字字段 SHALL 不显示，当前业务目的地 SHALL 保持不变，二级菜单卡片和主视区 SHALL 继续可用

#### Scenario: 窄屏四 tab

- **WHEN** 窗口处于窄屏比例
- **THEN** 底部导航 SHALL 为四个等宽 tab 的液态玻璃胶囊，顺序为 `主视图`、空 tab、空 tab、`/app/menu`；空 tab 不改变业务目的地

#### Scenario: 中屏不受影响

- **WHEN** 窗口处于中屏比例
- **THEN** 应用 SHALL 继续使用现有抽屉与 AppBar，不显示顶部横排或窄屏液态玻璃底栏
