# 首页（Home）

## Why

OASX 没有“首页”。空路径被 `RedirectRoute` 重定向到 `instances/oas1/overview`（写死的实例），`ui/home/home_view.dart` 只是一个返回 `SizedBox.shrink()` 的占位。结果是：**应用首页和实例详情被混成一个东西**——没实例时进不去，有实例时又必须先进某个实例。

首页应当是应用自己的门面：启动判定为“已就绪”时进它，不绑定任何实例。路径沿用现有的 `/app/homeview`（一级菜单 `home` 已经指向它），不新造第二段路径。

## What Changes

- 现有占位 `HomeView` 变成真正的首页，路径保持 `/app/homeview`，仍是一级菜单 `home`（“主页”）下的唯一入口。
- 启动门（`root-gate`）判定为已就绪时，默认落点改为 `/app/homeview`；不再落实例总览。
- 首页不绑定实例：路由不带 `instanceId`，页面 MUST NOT 依赖 `context.routeData.params` 里的实例参数。
- 不引入 `/home/home` 之类的第二路径，也不保留别名：首页只有一个地址。
- 菜单条目不变（`menu_data.dart` 里已经是 `/app/homeview`）。
- 首页的内容分区不在本变更内拍板：先落骨架与空态，内容另开变更。

## Capabilities

### New Capabilities

- `home`：首页的路由、默认落点资格、与实例总览的边界。

### Modified Capabilities

- 无。启动判定归 `root-gate`；本域只保证 `/app/homeview` 这个落点存在且可用。

## Impact

- `app/lib/ui/home/home_view.dart`：从占位改为首页骨架。
- `root-gate`：`home:ready` 的落点指向 `/app/homeview`。
- `app/lib/ui/submenu/submenu_data.dart`：子菜单域的数据入口，确认保持 `/app/homeview`。
- 与 `skeleton` 的「页面段以 view 结尾」规则一致，无需登记例外。
