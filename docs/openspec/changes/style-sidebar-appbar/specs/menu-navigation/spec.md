# Menu Navigation

## MODIFIED Requirements

### Requirement: 一级菜单顺序、图标与宽屏横排导航

一级菜单 SHALL 在宽屏顶部横排按“主页”“设置”“实例X”的顺序显示，其中实例项 SHALL 按实例列表展开，实例名 SHALL 位于对应图标右侧。宽屏顶部横排模式 SHALL 用液态玻璃胶囊展示这套一级菜单，并允许胶囊内横向滚动查看被遮住的实例；`主页` 与 `设置` 在宽屏顶部胶囊中 SHALL 只显示图标、不显示文字。宽屏左侧竖排模式 SHALL 保留原有菜单结构及顶部菜单展开/收起按钮和 logo，主页与实例标签 SHALL 显示在图标下方，设置 SHALL 固定显示在左下角最后位置；中屏抽屉 SHALL 将设置固定在抽屉底部并保留二级菜单卡片；窄屏的一级菜单、二级菜单和路由语义 SHALL 保持原设计。窄屏底栏中的空 tab SHALL 不参与业务导航，`/app/menu` 入口 SHALL 位于最右侧。

#### Scenario: 顶部横排一级顺序

- **WHEN** 宽屏处于顶部横排模式
- **THEN** 一级导航从左到右 SHALL 显示“主页”“设置”和各实例，默认选中项 SHALL 与当前业务目的地对应；“主页”和“设置” SHALL 只显示图标不显示文字，实例名 SHALL 位于对应图标右侧

#### Scenario: 左侧竖排标签和设置位置

- **WHEN** 宽屏处于左侧竖排模式
- **THEN** AppBar SHALL 保留展开/收起菜单按钮和 logo；主页与实例标签 SHALL 显示在图标下方；设置 SHALL 固定显示在左下角最后位置

#### Scenario: 中屏抽屉设置和二级菜单卡片

- **WHEN** 窗口处于中屏并打开菜单抽屉
- **THEN** 设置 SHALL 固定在抽屉底部，二级菜单 SHALL 仍以 `ThemeSurface` 卡片呈现并可点击

#### Scenario: 宽屏胶囊滚动查看实例

- **WHEN** 实例数量超出宽屏胶囊可视宽度
- **THEN** 用户 SHALL 能在胶囊内左右滑动查看全部实例，选择实例后 SHALL 沿用原有实例总览和任务树导航

#### Scenario: 窄屏底栏位置

- **WHEN** 窄屏底栏显示
- **THEN** 四个等宽 tab SHALL 从左到右为 `主视图`、空 tab、空 tab、`/app/menu`；点击空 tab SHALL 不跳转业务路由、不修改当前实例或任务，点击 `/app/menu` 入口 SHALL 打开窄屏一级菜单
