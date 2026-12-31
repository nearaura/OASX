# Root Gate

## Purpose

让「启动后第一个界面」只有一个入口、一个位置：`/gate` 的启动壳。壳亮着的时候，存储（含两项本地事实）与文案依次就绪，判定一次并切到目标路由。

> 当前实施顺序于 2026-12-19 确定，见 design.md §3。

## ADDED Requirements

### Requirement: 单一判定入口

启动后第一个路由 MUST 由 `root-gate` 决定。`app.dart`、`app_router.dart` 与调用方 MUST NOT 自己选择入口，也 MUST NOT 保留 `switch (RootGate.resolve(...))` 这类入口分派。`app.dart` MUST 把所有冷启动入口委托给根门，保留完整 URI；应用完成初始化后收到的链接 SHALL 直接导航。

#### Scenario: 新增一处首屏判断

- **WHEN** 开发者在装配层或路由层新增「启动时该去哪个页面」的判断
- **THEN** 审查拒绝：判断必须收敛进根门

#### Scenario: 空路径启动

- **WHEN** 应用以空路径启动
- **THEN** 先进入 `/gate`，由根门决定最终落点

### Requirement: 根门是路由

根门 MUST 有独立路由 `/gate`，代码位于 `app/lib/ui/skeleton/gate/`。首帧 SHALL 是启动壳，本轮使用 `hero-shiranui-chibi.png` 与 OASX 字标，PNG 解码前显示字标；图标 SHALL 按窗口短边的 30% 缩放（120–360 逻辑像素），不写死像素尺寸。该图只用于 `/gate`，启动器 / 托盘 / 标题栏继续使用 `Icon-app.png`。后续接入 `brand-mark`，MUST NOT 是转圈、空白或业务页。壳 MUST NOT 等待存储、文案或判定输入；「最高」档位的玻璃预热是唯一例外，见下。

#### Scenario: 存储较慢

- **WHEN** 存储打开与迁移比预期慢
- **THEN** 用户看到品牌壳，停留时间随加载延长，不出现转圈或白屏

### Requirement: 存储优先

启动顺序 MUST 先等存储就绪（打开、迁移、清理、读出两项事实）。其中任一步失败时 MUST 进入 `/storage-error`，提供重试或清理入口，MUST NOT 落任何业务页（引导、登录、首页）。

#### Scenario: 数据库打不开

- **WHEN** 数据库打开、迁移或读取两项事实失败
- **THEN** 进入 `/storage-error`，可重试或清理；不进入 `/onboarding`

#### Scenario: 存储恢复后

- **WHEN** 用户在 `/storage-error` 重试成功
- **THEN** 回到 `/gate` 继续判定，不要求重启应用

### Requirement: 文案读取不阻塞

文案缓存读取 MUST 在存储就绪后执行；读取失败或缓存缺失时 MUST 降级使用内置表，MUST NOT 报错、MUST NOT 停在启动壳。

#### Scenario: 没有缓存

- **WHEN** `i18n/{locale}.json` 不存在
- **THEN** 用内置表继续判定，界面不因此停留

### Requirement: 判定输入只有两项

判定 MUST 只使用两项本地事实：

1. 引导是否完成（本地完成标记）；
2. 有没有本地凭据（`CredentialStore` 中是否有记录）。

两项 MUST 在存储就绪后读取。引导标记 MUST 等待异步恢复完成，读取失败 MUST 传播到错误页。完成标记 MUST 持久保存且不因缓存 TTL 失效，写操作 MUST 等待落盘。MUST NOT 发起网络请求，MUST NOT 校验凭据是否仍然有效，MUST NOT 等待连接结果，MUST NOT 读取实例列表（实例由 OAS 提供，归首页）。

#### Scenario: 凭据过期

- **WHEN** 本地有凭据但已失效
- **THEN** 仍按“有凭据”判定；失效由后续请求的 401 处理，不属于启动判定

#### Scenario: 离线

- **WHEN** 设备离线
- **THEN** 判定照常完成，不把「连不上」当作落点条件

### Requirement: 只判定一次

判定 SHALL 在两项事实就绪后执行一次并切换路由。MUST NOT 在每次构建或每帧重新判定。

#### Scenario: 启动后状态变化

- **WHEN** 用户进入应用后新增实例或登录成功
- **THEN** 路由不再被根门改写，由页面自己的导航处理

### Requirement: 判定顺序

判定 SHALL 按下列顺序执行，命中即返回：

1. 所有冷启动先进入 `/gate`，保存完整目标 URI 与显式入口。
2. 存储或事实恢复失败 → `/storage-error`，保留目标供重试。
3. 等待本地文案初始化，失败使用内置表继续；网络同步不等待。
4. 有可解析的业务深链 → 原目标，保留查询参数和 fragment。
5. 显式入口或编译期入口 → 指定页。
6. 引导未完成 → `/onboarding`。
7. 没有本地凭据 → `/login`。
8. 其余 → `/app/homeview`。

#### Scenario: 冷启动深链

- **WHEN** 冷启动链接指向 `/app/instances/X/overview?tab=log`
- **THEN** 先显示启动壳并完成本地初始化，再进入原目标并保留查询参数

#### Scenario: 深链初始化失败后重试

- **WHEN** 冷启动深链因存储失败进入错误页，用户重试成功
- **THEN** 完成本地初始化并进入原目标，保留参数

#### Scenario: 热启动链接

- **WHEN** 应用已完成初始化后收到新链接
- **THEN** 直接进入目标，初始化不重复执行

#### Scenario: 引导标记恢复较慢

- **WHEN** 磁盘标记为已完成，但异步恢复尚未结束
- **THEN** 留在启动壳，恢复后按真实标记判定，不因默认 false 进入引导

#### Scenario: 实例从 OAS 获取

- **WHEN** 本地有凭据，但实例缓存为空
- **THEN** 仍进首页；首页向 OAS 同步实例，缓存空时显示空态

### Requirement: 最高档位预热

在 Windows / Linux、持久化档位为「最高」且 shader filter 可用时，根门 SHALL 在判定完成后、导航前渲染右下角提示卡，并等待其首次光栅化完成。提示卡 MUST 使用真实液态玻璃（`LiquidSurface`，强制 premium 档），文字 MUST 说明正在编译；挂载 MUST 发生在启动壳首帧之后，MUST NOT 推迟窗口出现。等待 SHALL 有 90 秒超时；超时或渲染失败 MUST 记录日志并继续导航，MUST NOT 把用户锁在 `/gate`。其他平台、`standard` 档位或未知档位 MUST NOT 等待。

#### Scenario: Windows 最高档位冷启动

- **WHEN** 用户在 Windows 选择「最高」并冷启动
- **THEN** 窗口立即出现启动壳；判定后右下角显示「正在编译液态玻璃…」，编译完成后进入目标页

#### Scenario: 编译超时

- **WHEN** 首次光栅化超过 90 秒仍未完成
- **THEN** 记录 `glassWarmUpFinished | reason=timeout`，继续导航，不永久停在启动壳

### Requirement: 首页落点

判定为“有凭据”时，落点 SHALL 是 `/app/homeview`。MUST NOT 落 `/app/instances/<id>/overview`，也 MUST NOT 读取“上次实例”来决定首屏。

#### Scenario: 上次实例

- **WHEN** 本地记录着上次使用过的实例
- **THEN** 首屏仍是首页；上次实例由首页自己取用，不参与启动判定

### Requirement: 不参与首屏判定的状态

升级可用、依赖缺失、离线/连接失败 MUST NOT 参与首屏判定。它们 SHALL 在首帧之后由页面或全局提示表达。

#### Scenario: OAS 依赖缺失

- **WHEN** 已配置实例但本机 OAS 依赖不全
- **THEN** 首屏仍按两项事实判定，缺失状态在首页或安装页表达

### Requirement: 安全兜底

启动链路出现未预期错误时 MUST 落到 `/storage-error` 并记录，MUST NOT 白屏、退出或停在空路由。

#### Scenario: 判定抛错

- **WHEN** 判定函数内部抛错
- **THEN** 按存储失败处理，记录错误，用户可重试

### Requirement: 判定可观测

每次判定 SHALL 记录结果与 reason（例如 `onboarding:first-run`、`login:no-credentials`、`home:ready`、`storage:failed`），格式由测试锁定。

#### Scenario: 排查落点

- **WHEN** 用户报告“打开就在登录页”
- **THEN** 启动日志里能看到该次判定的结果与 reason
