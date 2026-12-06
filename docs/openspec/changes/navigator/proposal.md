# OASX 导航菜单

## Why

宽屏、中屏和窄屏共用一级菜单和二级菜单。恢复旧版的主页、实例和设置入口。用户在浏览菜单时需要保留当前业务位置，并能从窄屏菜单直接回到主视图。

## What Changes

- 将两级菜单的选择、路由和返回规则集中到 `navigator`。
- 主页包含主页、更新器和工具。每个 OAS 实例有自己的总览和任务树，先使用 fixture。设置保留在一级菜单底部，图标沿用旧版。
- 宽屏和中屏沿用骨架定义的菜单位置。窄屏使用 `/menu` 和 `/menu/<分组>`。
- 实例和任务使用带稳定 ID 的路径。AutoRoute 匹配后同步当前选择，主视图和菜单通过 Riverpod 读取选择与业务数据。

## Capabilities

### New Capabilities

- `menu-navigation`：一级菜单、二级菜单及其路由和返回行为。

### Modified Capabilities

## Impact

涉及主骨架的菜单入口、路由同步、Riverpod 缓存和底栏。二级菜单先迁入旧版使用的 `treemenu2` 源码，再接到现有菜单。宽、中、窄屏的划分、独立页和主视图命名继续由 [skeleton](../skeleton/design.md) 定义。
