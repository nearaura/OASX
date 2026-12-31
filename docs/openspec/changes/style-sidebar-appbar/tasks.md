## 0. 技术前置验证

- [ ] 0.1 先用小型 spike 验证 `liquid_glass_widgets 1.31.0` 的公开 API 能否在保持 `GlassTabBar.bottom` 模板、选中态和动效的同时承载顶部横向滚动；记录可复用的实现路径与 API 缺口，不用近似自绘替代。

## 1. 宽屏布局模式

- [ ] 1.1 在 `AppSettings`/`SettingsController` 增加 `WideMenuPlacement`（建议 `left`/`top`，默认 `left`），复用现有 `ui.theme_mode` 持久化记录，不新增存储键；所有现有字段的复制构造保留新模式。
- [ ] 1.2 在“设置 → 外观”现有分组加入 `SettingsTile`/`showAppMenu` 的宽屏菜单布局切换入口，调用上述 controller；`Layout` 观察 `settingsProvider` 并只将模式传给宽屏分支。
- [ ] 1.3 切换模式时保留当前业务目的地、当前实例、二级菜单选择和未提交草稿；中屏、窄屏不受影响；宽屏模式偏好在进入中/窄屏后仍保留。
- [ ] 1.4 保留现有宽屏左侧竖排的两级菜单、展开/收起行为、AppBar 的按钮与 logo，作为默认模式回归；主页/实例标签显示在图标下方，设置固定显示在左下角最后位置。

## 2. 宽屏顶部横排胶囊

- [ ] 2.1 新增顶部横排布局（建议 `WideLayout` 的 `top` 分支 + 新 `WideTopNavigation`）：宽屏顶部横排保留 `AppTitleBar` 的展开/收起按钮和 logo，删除 `OASX · XXX` 标题文字字段，在 logo 右侧放入按内容定宽、适配 AppBar 固定高度的液态玻璃一级菜单胶囊；二级菜单和主视区位于 AppBar 下方；所有平台遵循同一规则，Windows 拖拽区和窗口控制按钮通过 `ui/common/` 共享窗口层保留，不复制私有 `_WindowControls`。其他模式继续显示可定制 AppBar。
- [ ] 2.2 宽屏顶部一级菜单按“主页、设置、实例X”排列；宽屏左侧竖排和窄屏保持设置最后/左下角语义，并共用同一菜单数据源。
- [ ] 2.3 顶部胶囊中“主页”和“设置”只显示图标、不显示文字；实例项按实例列表显示实例名，实例名位于图标右侧；左侧竖排实例名位于图标下方。顶部胶囊高度 SHALL 适配 AppBar 固定高度，宽度 SHALL 按内容取合适值，不铺满整条 AppBar，也不撑高 AppBar；该规则不限于 Windows。
- [ ] 2.4 顶部胶囊支持横向滚动：实例超出可视宽度时可在单行单胶囊内左右滑动查看；真实拖动会改变滚动偏移，选中项保持在可见区，不换行、不拆第二条胶囊。
- [ ] 2.5 顶部胶囊使用 `liquid_glass_widgets` 的同一个液态玻璃模板：玻璃、圆角、间距、图标与标签、滑动指示器、按压和切换动效与库 demo 一模一样，并与窄屏底栏共享该模板；不修改第三方依赖。
- [ ] 2.6 不修改 AppBar 高度；检查 `AppTitleBar` 的展开按钮/logo/可定制 `actions` 与调用方行为，确保顶部横排保留 AppBar、移除 `OASX · XXX` 标题字段，其他模式按传入内容显示、高度保持原值。
- [ ] 2.7 补充宽屏模式切换、顶部顺序与图标、实例名在右侧、左侧实例名在下方、左下角设置、真实拖动滚动、顶部横排保留 AppBar/展开按钮/logo 且移除标题字段、顶部胶囊按内容定宽并适配固定高度、其他模式保留可定制 AppBar、二级菜单卡片保留的 widget 与 Windows 集成测试；迁移 `test/page_skeleton_test.dart` 和 `test/ui/skeleton/language_switch_test.dart` 中依赖旧 `NavigationBar`/`NavigationDestination` 的断言。
- [ ] 2.8 在 `test/themes/appearance_state_test.dart` 补宽屏模式默认值、持久化、旧记录与未知值回落测试；在 `test/ui/common/app_title_bar_test.dart` 补可定制 title/actions 与高度不变测试。

## 3. 窄屏液态玻璃底栏

- [ ] 3.1 窄屏底栏由 `NavigationBar` 换成 `GlassTabBar.bottom`，使用与宽屏顶部胶囊相同的液态玻璃胶囊模板：视觉、玻璃、圆角、间距、指示器、按压和切换动效与库 demo 一模一样，不使用自制近似实现。
- [ ] 3.2 窄屏底栏改为四个等宽 tab，顺序固定为：主视图 → 空 tab → 空 tab → `/app/menu`；“主视图”回到原有主视图目的地，`/app/menu` 打开原一级菜单路由。
- [ ] 3.3 空 tab 可点击并显示选中态，但不改变业务路由、当前实例或任务；空 tab 不注册业务路由，不设计图标、名称和未来用途。
- [ ] 3.4 窄屏 `NarrowLayout` 增加本地视觉选中态（空 tab 选中不导航）；菜单页/二级菜单页返回按钮及 `/app/menu` 路由语义保持不变；进入菜单页时底栏视觉选中项与路由匹配；`AppTitleBar` 在窄屏保持不变（含次级菜单返回按钮）。
- [ ] 3.5 补充窄屏四 tab、空 tab 不导航、`/app/menu` 最右侧返回行为的 widget 测试。

## 4. 文档、覆盖关系与验证

- [ ] 4.1 将本次已确认的要求同步到相关旧 OpenSpec 文档（`skeleton`、`navigator`、`theme`、`add-wallpaper-background`）及 `docs/architecture.md`；实现时继续核对冲突覆盖表。
- [ ] 4.2 从 `app/` 运行 `dart format --output=none --set-exit-if-changed lib test`、`flutter analyze --no-fatal-infos`、相关 widget 测试和 `flutter test`。
- [ ] 4.3 在 Windows、Android、Web 实际验证宽屏左侧/顶部切换、顶部横排 AppBar 按钮/logo、`OASX · XXX` 标题字段移除、胶囊按内容定宽且适配 AppBar 固定高度、胶囊真实拖动滚动、二级菜单卡片、窄屏四 tab 和空 tab 不导航，并对照 demo 核对顶部胶囊与窄屏底栏使用同一液态玻璃模板且效果一模一样；至少提交 Windows runner 集成测试证据，其他平台未运行须附实际命令输出。
- [ ] 4.4 实施后核对中屏抽屉的底部设置、二级菜单卡片、宽屏左侧和顶部 AppBar/logo、AppBar 高度未改变。

## 5. 布局架构重构

- [ ] 5.1 在 `state/skeleton/` 建立三组状态与组合状态：`share_state.dart`（`ShareState`，共享派生状态）、`screen/`（`screen_base_state.dart` 基类 + `wide_screen_state.dart` / `medium_screen_state.dart` / `narrow_screen_state.dart` 三个屏幕状态）、`platform/`（`platform_base_state.dart` 基类 + `windows`/`macos`/`linux`/`android`/`ios`/`web` 六个平台状态实现）、`layout_shell_state.dart`（`LayoutShellState` 组合 `ShareState` + `ScreenBaseState` + `PlatformBaseState`）；标题栏高度（50dp / `kToolbarHeight`）保留为 `AppTitleBar` 常量，不进平台状态。另提供共享导航动作入口（建议 `ShellNavigation` / `shellNavigationProvider`），承载 `open(path)`、`browse(primaryId)`、`openMenu()`、`returnToMain()` 及「一级 id → 业务路径」映射；保留 `navigationProvider` 为单一写入方。
- [x] 5.2 在 `layout/menu/`、`layout/submenu/` 落地布局侧菜单组件：`menu.dart`/`submenu.dart` 分别是唯一入口，按屏幕返回 `WideMenu`/`MediumMenu`/`NarrowMenu` 与 `WideSubmenu`/`MediumSubmenu`/`NarrowSubmenu`；组件自行读取状态与菜单数据、调用 `ShellNavigation`，不接收回调透传；两目录互不引用，守卫继续使用 `app/test/arch/menu_boundary_test.dart`、`submenu_boundary_test.dart`；`ui/common/navigator/menu_view.dart` 的 `Menu` 保留为展示组件供窄屏 `/app/menu` 路由页使用。
- [ ] 5.3 收敛 `Layout` 入参为唯一 `mainArea`，删除 `title`、`submenuTitle`、`groupId`、`narrowPage`、`menu`、`submenu`、`openMenu`、`returnToMain` 透传；`Layout` 不再读 `settingsProvider`、不再持有 `_menusVisible`。
- [ ] 5.4 改造 `WideLayout`、`MediumLayout`、`NarrowLayout`：各自构建 `AppTitleBar`、一级/二级菜单壳与窄屏底栏，只摆放 `mainArea`；`WideLayout` 自读 `wideMenuPlacement` 与选中态并持有 `_menusVisible`、`_submenuWidth`，其 `select()` 路径映射移入共享导航动作；`MediumLayout` 选完用局部 `afterSelect` 关抽屉；`NarrowLayout` 从路由派生页态并保留本地 `_emptyTab`。
- [ ] 5.5 `skeleton.dart` 只提供路由出口 `mainArea`：不再构造 `Menu`/`SubMenu`、不拼标题文案；`AppUpdateHost`、`StarPromptHost` 移到 `Layout` 外层，`menuOpen` 改为按当前路由是否属于 `/app/menu*` 派生。
- [ ] 5.6 迁移相关测试（`page_skeleton_test.dart`、`sidebar_appbar_windows_test.dart` 及菜单断言）并确认 `test/arch` 守卫通过；同步 `docs/openspec/changes/skeleton/design.md` 与 `docs/architecture.md` 的布局职责描述。
