# Spec Delta

## Purpose

在 home 下提供按分类拆分的组件展示页，逐组件陈列可用状态，并保证切换主题时展示页与其中的组件一起更新。

## ADDED Requirements

### Requirement: 分类展示页

系统 SHALL 在 `app/lib/ui/home/component_gallery/` 提供按分类拆分的六个分类页，各自经 auto_route 注册并直接作为 home 二级菜单「组件」分组的条目（不另设单页入口）；展示页 SHALL 全量覆盖 31 个迁入 `ui/common/component/` 的组件、2 个复用组件（`ui/themes/interaction/` 的 `Pressable`、`UiTrace`）与 `ui/common/` 现有唯一入口（`showFeedback`、`showAppDialog` / `showAppSheet` / `showAppMenu`）及表面（`LiquidSurface`、`ThemeSurface`），逐组件列出其主要状态（默认、选中、禁用、各语义色、进度值、展开/收起、弹层形态等）；状态 SHALL 用组件自身入参表达，不为展示另造组件或专用分支。

#### Scenario: 按分类查看组件
- **WHEN** 用户在侧边菜单的 home 二级菜单「组件」分组中选择一个分类
- **THEN** 打开对应分类页，页面中每组组件显示其可用状态，且组件实例来自 `ui/common/component/`、`ui/themes/interaction/` 或 `ui/common/` 的真实入口。

#### Scenario: 全量覆盖
- **WHEN** 对照 `design.md` §11.1 的覆盖表检查展示页
- **THEN** 每个迁入组件、复用组件与现有入口都至少出现在一个分类页；没有归属页的组件视为该变更未完成。

#### Scenario: 展示页不反向污染组件目录
- **WHEN** 展示页需要陈列某个组件
- **THEN** 展示页 import `ui/common/component/` 的组件；`ui/common/` 不 import 展示页，展示页不出现在 `catalog/common-components.md` 的落点中。

### Requirement: 主题切换联动

系统 SHALL 在展示页提供外观模式与配色的切换入口，且 SHALL 通过现有设置入口（`settingsProvider.notifier.setThemeMode`、`appearanceProvider.notifier.selectPreset`）与 `ThemeRevealHost.run` 执行变更，不在展示页构造或保存主题状态。组件的颜色、圆角、材质与动效 SHALL 从 `Theme.of(context)` 与 `ui/themes/` 的令牌读取，使设置变更后展示页与全部组件一起重绘。

#### Scenario: 切换外观模式
- **WHEN** 用户在展示页把外观从浅色切到深色
- **THEN** 经 `settingsProvider.notifier.setThemeMode` 与 `ThemeRevealHost.run` 完成变更，展示页与其中所有组件立即显示深色配色，无残留旧色。

#### Scenario: 切换配色
- **WHEN** 用户在展示页选择另一套配色
- **THEN** 经 `appearanceProvider.notifier.selectPreset` 完成变更，组件中的强调色与语义色随之更新，组件代码不持有配色副本。

#### Scenario: 展示页不自建主题状态
- **WHEN** 审查展示页实现
- **THEN** 不存在直接构造 `ThemeData`、直接改 `ColorScheme` 或绕过设置入口的自建主题状态；主题选择控件集中在共用切换条，不散落在各分类页。
