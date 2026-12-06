# OASX 导航菜单

## Why

宽屏、中屏和窄屏共用一级菜单和二级菜单。用户在浏览菜单时需要保留当前业务位置，并能从窄屏菜单直接回到主视图。

## What Changes

- 将两级菜单的选择、路由和返回规则集中到 `navigator`。
- 宽屏和中屏沿用骨架定义的菜单位置。窄屏使用 `/menu` 和 `/menu/<分组>`。
- 保留最近选中的业务目的地，区分返回一级菜单和返回主视图。

## Capabilities

### New Capabilities

- `menu-navigation`：一级菜单、二级菜单及其路由和返回行为。

### Modified Capabilities

## Impact

涉及主骨架的菜单入口、路由层和底栏。宽、中、窄屏的划分、独立页和主视图命名继续由 [skeleton](../skeleton/design.md) 定义。
