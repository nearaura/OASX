# 设计：首页

## 1. 现状

| 位置 | 现在 | 问题 |
|---|---|---|
| `app/lib/ui/home/home_view.dart` | 占位：`path = 'homeview'`，`build` 返回 `SizedBox.shrink()` | 有路由、无页面 |
| `menu_data.dart` 二级菜单 `home` | `(id: 'home', label: '主页', path: '/homeview')` | 指向占位，路径本身是对的 |
| `app_router.dart:77` | `RedirectRoute(path: '', redirectTo: 'instances/oas1/overview')` | 空路径绕过首页，落到写死的实例 |

首页实际上是“实例总览”的别名，而实例总览又需要 `instanceId`。

## 2. 为什么沿用 `/homeview`

- **路径已经存在**：占位 `HomeView.path` 就是 `homeview`，菜单也指向 `/homeview`；不存在“改名”的必要。
- **一段就是一段**：首页是一个一级目的地，不承载参数，也不带子页。`/instances/:instanceId/overview` 的第二段承载 `instanceId`；首页没有参数，第二段只能是复读。
- **和同级一致**：`/settingsview`、`/updaterview`、`/toolview`、`/notificationsview` 都是平铺的一段，首页没有理由特殊。
- **符合既有命名规则**：`skeleton` 要求主视图页面段以 `view` 结尾，`/homeview` 天然满足，不需要登记例外。
- **不靠路径切菜单**：`syncNavigation()` 从 `match.meta[MainDestination]` 取 `primaryMenuId`，不从路径切段。所以多造一段不会带来任何机制，只会让深链变长、让人以为 `home` 下面还有东西。

被放弃的两个方案：`/home/home`（无参数、无分组，第二段冗余）；`/home`（更短，但要给“页面段以 view 结尾”登记例外，且和同级路径不一致）。

## 3. 与 root-gate 的关系

- `root-gate` 判定“已就绪”时落 `/homeview`，reason 记 `home:ready`。
- 首页不决定“能不能进”：无实例 → gate 去 `/onboarding`；无凭据 → gate 去 `/login`。首页只负责“进来之后长什么样”。
- 上次实例不再作为启动落点，它变成首页内部的数据（如果要展示“继续上次的实例”，是首页的一个区块，不是路由决策）。

## 4. 命名规则

`skeleton` 域规定主视图业务路由的页面段以 `view` 结尾。`/homeview` 满足，不需要例外，也不需要改该域的规范。

## 5. 内容（开放）

首页放什么还没定。候选：当前实例状态卡、快捷入口（启动/停止）、最近的运行、连接状态条。这些都依赖实例与连接域，不在本变更内做。

本变更只交付：可渲染的占位内容（现在是一行“首页”文字，后续再填区块）、不依赖实例、可测的“不空白”。

## 6. 代码质量管理体系

- **格式与静态检查**：`cd app && dart format --output=none --set-exit-if-changed lib/ui/home`；`flutter analyze`。
- **路由测试**（`app/test/ui/home/`）：`/homeview` 解析到 `HomeRoute`；`/home/home` 不命中；`/instances/x/overview` 仍解析到 `OverviewRoute`。
- **widget 测试**：首页在无实例状态下可渲染、不抛异常、不是空白。
- **架构守卫**：路由表里 `home` 只能有一个路径；出现第二个首页路径即失败。首页不得直接 import `instance_state`（实例数据由区块自取，页面不依赖）。
- **CI 挂载**：现有 `flutter analyze` + `flutter test`，不新增 job。
- **验证矩阵**：桌面与 Web 各走一次「菜单进首页」「深链 `/homeview`」「返回栈」；移动端另测返回。

## 7. 风险

| 风险 | 处理 |
|---|---|
| 又造一个首页路径，两套入口 | 只保留 `/homeview`，不设别名；路由守卫测试断言 `/home/home` 不命中 |
| 首页依赖实例数据，回到“没有实例进不去” | 页面不读 `instanceId`；实例信息作为可选区块，缺失时显示空态 |
| 深链 `/homeview` 与菜单状态不同步 | 复用 `syncNavigation()` 的 `MainDestination` 解析，不新开分支 |
