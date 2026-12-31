# 状态设计

> 范围：OASX App 的 `state/`、`ui/ui_state/` 和 Widget 局部状态。

## 1. 状态放在哪

**按状态负责什么来分，不按有几个页面使用来分。**

| 状态职责 | 放置位置 | 例子 |
|---|---|---|
| 应用或业务事实，以及修改它的入口 | `state/<域>/` | 当前导航目的地、菜单放顶部还是左侧的设置。就算只有设置页能改菜单位置，它仍然是应用设置。 |
| 需要独立管理的界面状态，或从已有状态算出的展示值 | `ui/ui_state/<域>/` | AppBar 要显示的标题、子菜单哪些分支临时展开。就算宽屏和窄屏都读取同一个标题，它仍然只是展示值。 |
| 只属于 Widget 本身、随 Widget 销毁的交互状态 | 对应 Widget 内 | 单个按钮的悬停、输入框的 `FocusNode`、单个控件的动画控制器，不必专门建 Provider。 |

**`ui/ui_state/<域>/` 只放状态，不放 Widget。** 可以定义状态数据、Provider、Notifier 和派生逻辑；不得定义、构建或返回任何 Widget，包括通过 Provider 或辅助函数返回。比如这里可以定义 `AppBarState`，但把它的标题画成 `Text`、用 `Consumer` 或 `ConsumerWidget` 订阅它，都放在对应的 UI 目录。

`ui/ui_state/<域>/` 沿用 `ui/` 的模块名，例如骨架的界面状态放 `ui/ui_state/skeleton/`，按需建目录，不为每个 UI 模块预建空目录。目录归属不决定状态的生命周期，也不决定是否要持久化。路由适配器不会仅仅因为用了 Riverpod 就变成 UI 状态。

`state/` 按业务域组织，`state/<域>/` 放状态类及 Provider，文件按 `<职责>_state.dart` 命名。各域不直接相互引用；跨域共用的状态、Provider 和类型放 `state/common/`。当前文件位置可查 [架构与代码地图](../architecture.md#22-界面目录)。

## 2. Riverpod 怎么写

### 2.1 同一份状态只有一个写入方

`State` 表达现在是什么；`Controller` 表达可以做什么，对应 Riverpod 的 `Notifier`。UI 用 `watch(provider)` 订阅读取，用 `read(provider.notifier)` 调用公开动作，不为区分读写再包一层 Controller。已有数据直接读；由它算得的值用只读派生 Provider，不再存一份可写副本。例如顶部菜单的选中项从导航状态派生，不在顶部菜单里另存一个选中 ID 等路由回写。

- `no_provider_state_mirror` 检查 `app/lib/state/`：禁止在 `ref.listen` 的内联回调中，将收到的新值或其属性直接赋给自身 `state`，或通过构造对象、`state.copyWith` 原样写入。只把监听值当作触发条件（例如断开连接后清理选中项）不报错；跨函数或间接复制由代码审查把关。

### 2.2 细粒度 Provider + 小组件局部订阅

**一个组件只订阅自己渲染需要的数据，不要为了用一个字段就 `watch` 整份状态。** 源状态可以保持完整；细化的是给 UI 的读取接口和接收通知的组件，不是把同一份状态拆成多个写入方。

1. **在 Provider 层挑出需要的值。** 用只读派生 Provider，在里面用 `select` 订阅源状态的相关字段。UI 直接 `watch` 标题、选中项 ID 或是否展开，不接收整份导航或布局状态再取字段。同一个组件确实要一起使用几个字段时，可以返回一个小的不可变值，不强求一个字段一个 Provider。
2. **在真正使用该值的地方 `watch`。** 把标题、菜单选中标记等拆到独立的 `Consumer` 或 `ConsumerWidget` 中，外层 AppBar 和 `Scaffold` 只负责摆放它们。即使只监听一个字段，`watch` 写在外层，收到通知的仍是外层；只抽一个 `buildTitle()` 方法也不能缩小订阅范围。

以 AppBar 为例：

```text
不这样：AppBar watch 整份导航状态 → 标题变了，整个 AppBar 收到重建通知

这样做：导航状态 → AppBarState 的标题部分 → 标题 Consumer
                 → 菜单选中 ID Provider   → 菜单选中标记 Consumer
```

标题变、选中 ID 没变：这次状态通知只让标题组件重建，菜单选中标记、窗口按钮和外层 `Scaffold` 不跟着重建。父组件或路由主动重建是另一条链路，单独验证。

### 2.3 状态设计要避免的问题

| 避免 | 怎么判断 | 应该怎么做 |
|---|---|---|
| 循环依赖和相互回写 | 两个 Provider 互相 `watch`；或者 A 改 B 后，B 的监听又回头写 A，导致同一次操作来回传播。 | 让数据从源状态单向流到派生值和 UI。用户动作调用状态所有者的公开方法；适配器可以执行副作用，但不要把执行结果当成第二个来源回写同一份状态。单向通知导致重建本身不算循环。 |
| 反向依赖 | `state/` 为了算状态去引用 UI，或 `ui_state/` 引用页面、Widget 等其他 UI 文件。即使没有形成环，也违反分层。 | UI 依赖状态，状态不依赖 UI 实现。双方都需要的数据或契约放到双方都能依赖的位置。 |
| 订阅过宽 | 侧栏只用宽度，却订阅整份 `LayoutShellState`；或在外层 `Scaffold` 监听只有标题组件用的字段。 | Provider 给出需要的值，实际使用它的小组件自己 `watch`。不要把互不相关的状态打成一个包，让组件一起订阅。 |
| 同一事实有多个来源 | 导航状态已有当前选中项，菜单又保存一份可写的选中 ID，靠 `ref.listen` 保持同步。 | 保留单一事实来源：一个状态所有者、一处写入，其他地方直接订阅或只读派生。 |
| 职责不明 | `app.dart` 一边装配界面，一边管托盘启动结果、闪烁和退出；或者布局断点的判断和菜单交互状态混在一起。 | 明确谁拥有状态、谁能改、谁只读。布局负责选择和摆放组件；`State` 表达当前结果，`Controller` / `Notifier` 处理动作，Widget 只订阅并发出用户动作。 |

## 3. 依赖方向

```text
ui/<域>/     → ui/ui_state/<域>/ → state/ 等 UI 以外允许依赖的目录
ui/ui_state/ ✗ ui/ 下除 ui_state/ 之外的任何文件
state/       ✗ ui/（包括 ui_state/）
```

箭头表示“可以依赖”，仍须符合 [UI 域分层](../architecture.md#25-依赖方向与守卫)。`ui/ui_state/<域>/` 按 `<域>` 参与分层，不是跨域共享层。禁用反向依赖的规则适用于 `ui_state/` 下所有文件：即使是本域 Widget、`ui/common/`、骨架或 `ui/` 根目录文件，也不能依赖。迁移时如果遇到这种引用，应把状态需要的数据或契约放到双方都能依赖的位置，而不是加白名单。

## 4. 代码质量管理体系

- **架构守卫**：`app/test/arch/import_direction_test.dart` 按解析后的目标路径检查相对 URI、`package:oasx/`、`import`、`export`、`part` 和条件分支。禁止 `ui_state/` 反向引用 UI 的判断先于同域和骨架放行。正反例至少覆盖：同域 UI 可引用其界面状态；`ui_state/` 引本域 Widget 或 `ui/common/` 失败；其他 UI 域不能借 `ui_state/` 绕过现有分层。
- **Widget 边界守卫**：`app/test/arch/ui_state_widget_boundary_test.dart` 检查解析后的 Dart 类型，不允许 `ui_state/` 定义、构建或返回 Widget。守卫的样例覆盖直接返回 Flutter 内置 `Text`（即使 Provider 省略了泛型也会报错）和返回标题字符串（通过）。
- **Provider 测试**：验证源状态改了无关字段时，细粒度派生值不发出更新；相关字段改变时，订阅者拿到新值。不另存一份可写副本用于测试。
- **组件测试**：需要验证局部重建时，在同一次挂载中改变标题 Provider 依赖的状态，确认标题更新，而未订阅该值的外层和兄弟组件不因此重建。把父级重建、路由换页另作场景，不用一条断言混查两类原因。

## 5. 现有骨架状态位置

- `state/skeleton/` 保留 `share_state.dart` 的共享派生状态，以及 `platform/` 下的六端状态类和平台判定入口 `platform_state_resolver.dart`。
- `ui/ui_state/skeleton/` 放 `AppBarState`、宽/窄布局各自的交互状态与只读派生值；中屏无独立状态，不建空 Provider。窗口只负责选择布局，不用 Provider 回写布局类型，也不把各部分打包。标题栏高度（50dp / `kToolbarHeight`）留在组件内。
- `ui/ui_state/submenu/submenu_state.dart` 管理分支展开；选中的菜单仍从 `state/navigation_state.dart` 派生，不复制导航数据。

## 6. 骨架状态与导航目标

### 平台：每端保留自己的状态类

Windows、macOS、Linux、Android、iOS、Web 各有自己的平台状态类。`PlatformBaseState` 只声明实际共用的能力，例如是否自绘标题栏；某端的专属字段和动作留在该端，不塞进基类。由 `resolvePlatformState()` 判定当前端；需要响应变化时，该端组件只订阅本端 Provider 中用到的字段，共用组件只读当前端提供的共用能力。不要求其他端跟着实现不适用的字段，也不为暂时固定的值预建可写状态。

宽、中、窄是窗口布局，不是平台类型；窗口变化只选布局，不切平台状态。平台、布局与导航不重新打成一份可订阅的 `LayoutShellState`。

### AppBar：订阅自己的状态，按显示区域拆订阅

保留可扩展、只读的 `AppBarState` 作为 AppBar 展示数据的入口。标题 `String` 只是其中一个字段，不是把整个状态缩成一个字符串。返回按钮的可见性、菜单开关提示或以后新增的数据，可以按 AppBar 的实际需要加到对应部分。`AppBarState` 从导航、布局或平台的相关字段派生，不复制一份可写状态，也不存 Widget。

AppBar 的展示组件只读 `AppBarState` 的对应部分：标题组件订阅标题，返回按钮订阅是否显示，菜单按钮订阅自身需要的状态。外层不 `watch` 整个 `AppBarState` 再把字段分下去；这样增加一个字段不会把无关区域纳入订阅。点击动作调用各负责方的 `Controller` / `Notifier`，不通过修改展示状态间接切页。

### 宽屏菜单：位置不同，切页规则相同

- **点一级菜单**：无论顶部横排还是左侧竖排，都调用同一个默认导航动作，选中该组及其预先指定的默认二级项，并一次切换 `MainArea`。主页进 `/app/homeview`，设置进 `/app/settings/generalview`，实例进 `/app/instances/:instanceId/overview`。默认项是明确的配置，不随菜单排序或上次访问变化。
- **点二级菜单**：叶项直接切到它自己的页面；没有页面的树分支只展开/收起。两种布局都由同一份导航状态驱动。子路由出口放进 `MainArea`，不在路由出口的 `builder` 里造 `Scaffold`；切页只更新主区和订阅相关展示值的组件，不替换 `/app`。
- 中屏保持抽屉流程，窄屏保持 `/app/menu` → `/app/menu/:section` 的两步流程。交互契约见[菜单导航规范](../openspec/changes/navigator/specs/menu-navigation/spec.md)。
