# OASX 导航菜单

## Why

宽屏、中屏和窄屏共用一级菜单和二级菜单。用户在浏览菜单时需要保留当前业务位置，并能从窄屏菜单直接回到主视图。

## What Changes

- 将一级菜单选择、业务路由同步、窄屏菜单路由和骨架返回规则集中到 `navigator`。
- 二级菜单的树、任务定义卡片、设备状态、子菜单图标样式设置和行样式归独立的 [submenu 变更域](../submenu/proposal.md)。
- 左侧一级菜单和中屏抽屉点击分组只浏览；顶部横排直接选中并打开该组默认二级项，不替换 `/app`。
- 页面导航统一先更新全局内存状态，再由适配层用绝对路径同步路由；主视区路径统一加 `/app` 前缀，根栈只保留一页。
- 主页提供 `/app/routetreeview`，展示注册的路由和实际的根栈、子栈。
- 任务实例、显示方案和分组的持久数据及任务配置页归 [tasks-instances](../tasks-instances/design.md)。

## Capabilities

### New Capabilities

- `menu-navigation`：一级菜单、业务路由及骨架返回行为。

## Impact

涉及主骨架的菜单入口、路由同步、Riverpod 选择状态和底栏。`navigator` 只装配子菜单域提供的入口，不复制子菜单的树、任务卡片或视觉规则。
