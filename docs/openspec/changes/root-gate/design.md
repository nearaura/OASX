# 设计：根门

## 1. 现状与行为矩阵

代码只有三处相关，且互不同步：

| 位置 | 现在做什么 |
|---|---|
| `app/lib/ui/skeleton/root_gate.dart` | `resolve(initialScreen)`：参数优先，否则读编译期 `OASX_LAYOUT_ENTRY`，默认 `main` |
| `app/lib/app.dart:293-300` | `deepLinkBuilder`：仅当 `link.path == '/'` 时用根门结果改写；`main` 时原样返回 |
| `app/lib/ui/skeleton/router/app_router.dart:77` | `RedirectRoute(path: '', redirectTo: 'instances/oas1/overview')` |

| 场景 | 现在的实际行为 | 期望 |
|---|---|---|
| 全新安装、无实例 | 落到 `instances/oas1/overview`，实例不存在 | 落到引导 |
| 老用户、上次在实例 B | 落到 `oas1`，不是 B | 回到 B |
| 深链 `/instances/X/...` | 正常进入 X | 同 |
| 深链 `/` | 按根门结果改写 | 同 |
| 显式 `initialScreen`（测试） | 生效 | 同 |

## 2. 输入与来源

| 输入 | 来源 | 何时可用 | 备注 |
|---|---|---|---|
| 深链目标 | `AutoRouter` 启动 URI | 启动即得 | 优先级最高 |
| 显式入口 | `OasxApp.initialScreen` | 启动即得 | 测试与布局预览用 |
| 实例列表 | 实例相关 provider（`app/lib/state/instance_state.dart`） | 存储就绪后 | 需确认是否缓存 |
| 引导是否完成 | 待确认 | 存储就绪后 | 现有引导完成标记的位置需在实现时确认 |
| 凭据/连接 | 连接相关 provider | 存储就绪后 | 「有凭据但离线」不应判为未登录 |
| 上次活动实例 | 待确认（可能持久化在 KV） | 存储就绪后 | 若无持久化，需新增 |

两张「待确认」必须在实现前查清，避免又造一个只看内存的判定。

## 3. 判定顺序

```
if (深链且不是 '/') → 深链目标
if (显式 initialScreen != null) → 对应入口
实例列表为空 → setup:no-instances
引导未完成 → setup:onboarding-incomplete
无可用凭据 → login:no-credentials
上次实例存在 → main:last-instance
否则 → main:first-instance
异常 → setup:error（并记录原因）
```

`main` 需要一个具体落点：有上次实例就用它，否则用实例列表第一个，再否则 `main:first-instance` 落到实例列表页。

## 4. 时序：判定发生在存储就绪之后

根门的输入全在存储里，而存储就绪本身要时间（见 `app-start` 域：约 575 ms）。两条硬约束：

1. 判定不能阻塞首帧 → 首帧先渲染外壳（`StorageGate` 的加载态）；
2. 判定只能执行一次 → 用「已判定」标记，避免存储状态变化导致反复跳转。

实现位置建议放在 `Skeleton` 的 `initState` + 监听 `storageReadyProvider`，就绪后调用一次 `router.replaceAll([目标路由])`。

**不要**把判定塞进 `deepLinkBuilder`：它是同步的，而输入是异步的。现有 `deepLinkBuilder` 保留处理显式 `/` 的改写即可，异步部分全部交给 `replaceAll`。

## 5. 移除写死的实例

`RedirectRoute(path: '', redirectTo: 'instances/oas1/overview')` 改为一个**不依赖实例 id** 的占位（例如指向 `Skeleton` 的根子路由），由第 4 步的 `replaceAll` 决定最终落点。这样空路径不再隐含任何实例。

## 6. 代码质量管理体系

- **格式与静态检查**：`cd app && dart format --output=none --set-exit-if-changed lib/ui/skeleton/root_gate.dart`；`cd app && flutter analyze`。
- **单测守卫**：`root-gate` 判定写成纯函数 + 表驱动测试，覆盖第 3 节每一行与每个异常分支；换一个输入必须能看到对应的 `reason`。
- **行为测试**：`testWidgets` 覆盖「全新安装 → 引导」「上次实例被删 → 列表页」「深链优先于上次实例」三条。
- **架构守卫**：`app/test/arch` 增加规则：`app_router.dart` 中不得出现 `redirectTo: 'instances/` 这类写死实例的字符串。
- **CI 挂载**：现有 `flutter analyze` + `flutter test`；不新增 job。
- **验证矩阵**：六个平台各至少一次——桌面（全新安装/老用户/深链）、移动端（返回栈）、Web（`#/` 路由）；鸿蒙同流程后续补。

## 7. 风险

| 风险 | 处理 |
|---|---|
| 首帧后跳转造成可见闪烁 | 首帧只渲染与目标一致的骨架；跳转用 `replaceAll` 而非 push |
| 判定与深链互相覆盖 | 深链进入时打「已判定」标记，根门不再执行 |
| 每次存储变化都重新判定 | 判定只执行一次，后续变化只更新「上次活动实例」 |
| 抛错导致空路由 | 所有异常落到 setup，并在日志记录原因 |
