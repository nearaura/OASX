# 根门（启动后第一个路由）

## Why

「启动后第一个界面」现在没有单一真相，而是两套互不知情的机制：

- `app/lib/ui/skeleton/root_gate.dart`（12 行）只有 `RootGate.resolve()`，输入是 `initialScreen` 参数或编译期 `--dart-define=OASX_LAYOUT_ENTRY`，**不读任何持久状态**；
- `app/lib/ui/skeleton/router/app_router.dart:77` 用 `RedirectRoute(path: '', redirectTo: 'instances/oas1/overview')` 把空路径写死到实例 `oas1`；
- `app/lib/app.dart:293-300` 的 `deepLinkBuilder` 只在 `link.path == '/'` 时改写，与上面两者都不同步。

后果：新装用户会直接落进一个不存在的实例；老用户不会回到上次的实例；深链、显式入口、持久状态三者的优先级没人定义。

## What Changes

- `root-gate` 成为启动后第一个路由的**唯一判定入口**，输入只来自本地已就绪状态（是否完成引导、是否有可用实例、是否有凭据、上次活动实例）。
- 明确优先级：深链 > 显式 `initialScreen` > 持久状态 > 安全兜底。
- 判定 MUST NOT 等网络，也 MUST NOT 阻塞首帧；存储未就绪时先渲染壳，就绪后一次跳转。
- 判定结果与原因写入启动日志，便于排查「为什么进了登录页」。
- 移除 `RedirectRoute` 里写死的实例 id。

## Capabilities

### New Capabilities

- `root-gate`：启动后第一个路由的判定输入、优先级与兜底。

### Modified Capabilities

无。

## Impact

- `app/lib/ui/skeleton/root_gate.dart` 从纯函数扩展为带输入与原因的判定；
- `app/lib/app.dart` 的 `deepLinkBuilder` 与 `app_router.dart` 的空路径重定向收敛到同一处；
- 依赖 `storageReadyProvider`（实例、引导状态）与连接状态 provider；
- 不新增依赖，不改首屏视觉。
