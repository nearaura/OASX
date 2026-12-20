# 任务：首页

> 前置：`root-gate` 的判定表还是临时的（见其 design.md §3），首页只保证“落点存在”，不阻塞判定的定稿。

## 1. 页面

- [x] 1.1 首页显示可见占位（当前是一行“首页”文字），不再是 `SizedBox.shrink()`。
- [ ] 1.2 路径保持 `homeview`，不新增第二路径，也不保留别名。
- [ ] 1.3 页面不读 `instanceId`；实例相关区块缺失时显示空态。
- [ ] 1.4 窄屏/宽屏下骨架不溢出（复用现有 `Layout` 与 `NarrowPage` 行为）。

## 2. 与判定对齐

- [ ] 2.1 `root-gate` 的 `home:ready` 落点指向 `/homeview`（跨域，和 root-gate 任务一起验收）。
- [ ] 2.2 确认无实例、无凭据时 gate 不会进首页（用测试锁定，不靠约定）。

## 3. 测试与验收

- [ ] 3.1 路由测试：`/homeview` → `HomeRoute`；`/home/home` → 不命中；`/instances/x/overview` → `OverviewRoute`。
- [ ] 3.2 widget 测试：无实例时首页可渲染、不空白。
- [ ] 3.3 `cd app && dart format lib/ui/home test/ui/home && flutter analyze && flutter test`。
- [ ] 3.4 桌面与 Web 各走一遍：菜单进首页、深链 `/homeview`、返回栈；移动端另测返回。未运行的平台写「未运行」并附 `flutter devices` 输出。

## 4. 文档与菜单

- [ ] 4.1 确认 `menu_data.dart` 的 `home` 项保持 `/homeview`，不被改成 `/home/home`。
- [ ] 4.2 `root-gate` 与 `architecture.md` 的落点已同步为 `/homeview`。
