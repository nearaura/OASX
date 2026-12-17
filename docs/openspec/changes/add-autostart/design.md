# Design

## Context

桌面能力已有明确分层：能力实现归 `packages/oas_platform`，App 侧装配归 `app/lib/platform/`，界面在 `app/lib/ui/`，`ui/` 不得引用 `dart:io`（`app/test/arch/import_direction_test.dart`）。架构文档 §3.1 规定桌面端不写原生代码，进程、窗口和系统配置都从 Dart 走。

设置页 `app/lib/ui/settings/settings_view.dart` 已有语言、日志、通知与「桌面托盘」分组；托盘偏好经 store 门面按 `oasx.tray.settings` 持久化。仓库没有开机自启相关代码，`app/lib/ui/themes/app_icons.dart` 里仅有一个 `autostart` 字形常量。

分发有两条链路：`release-windows.yml` 产出 zip，`release-msix.yml` 把构建交给 Microsoft Store（`msstore package`）。MSIX 应用对 `HKCU` 的写入会被注册表虚拟化：自己的进程读得到，登录时系统不会执行。

CI（`.github/workflows/ci.yml`）在 `ubuntu-latest` 上跑 `flutter test`，所以平台包里的 Windows 实现必须在导入期不加载任何 DLL、在非 Windows 上不触碰 FFI。

## Goals / Non-Goals

**Goals:**

- Windows zip 版能从设置页一键开/关开机自启，开关状态与 Windows「启动应用」一致。
- 任务管理器里被停用的启动项能被本开关重新启用。
- MSIX/Store 版诚实显示不可用，不给假开关、不写注册表。
- 平台包保持通用、可单测；不写原生 C++；不为自启新增一份应用侧偏好。

**Non-Goals:**

- 不实现 MSIX/Store 的 `startupTask`（需要 appxmanifest 扩展与 WinRT 调用，另开变更）。
- 不做 macOS（LaunchAgent）与 Linux（XDG autostart）自启。
- 不做「启动后最小化到托盘」、启动参数与单实例互斥。
- 不在 Windows「启动应用」里登记启动影响评级等元数据。

## Decisions

### 1. 能力放在 `oas_platform`，用 `win32` FFI 直连注册表

新增 `packages/oas_platform/lib/src/autostart_client.dart` 定义契约，`autostart_client_io.dart` 放实现，`autostart_client_stub.dart` 给 Web 用；门面 `lib/oas_platform.dart` 只导出契约、工厂与不支持平台时的占位实现（`UnsupportedAutostartClient`），不导出 `win32` 类型。

```dart
enum AutostartSupport { supported, packaged, unsupportedPlatform }

final class AutostartStatus {
  const AutostartStatus({required this.support, required this.enabled});
  final AutostartSupport support;
  final bool enabled;
}

abstract interface class AutostartClient {
  Future<AutostartStatus> read();
  Future<AutostartStatus> setEnabled(bool enabled);
}

final class AutostartError implements Exception {
  const AutostartError(this.message);
  final String message;
}

AutostartClient createAutostartClient();
```

不使用 `launch_at_startup`：它只读写 `Run`，既不认任务管理器的停用标记，也不识别打包身份，会把 Store 版做成假开关；还要为 macOS/Linux 引入用不到的实现。不调用 `reg.exe`：输出受系统语言影响，解析脆弱，且多起一个进程。不写 C++：与 §3.1「桌面端不写原生代码」冲突，只为两个注册表调用维护三端原生代码不划算。`win32` 6.4.0 已由 `package_info_plus` 等现有依赖解析进 `app/pubspec.lock`，它同时提供 `advapi32` 注册表函数与 `GetCurrentPackageFullName`。

### 2. 注册表项与取值

路径 `HKCU\Software\Microsoft\Windows\CurrentVersion\Run`，值名固定 `OASX`（不随构建变化，重装覆盖同名值），数据为 `"<当前 exe 的绝对路径>"`，带引号以支持空格路径，不附加参数。禁用时删除该值。`HKCU\Software` 不做 WOW64 重定向，32/64 位构建落在同一处。

`Platform.resolvedExecutable` 是唯一路径来源；不猜安装目录。

### 3. 生效判定包含任务管理器的停用标记

只看 `Run` 值会漏掉一种常见操作：用户在任务管理器把 OASX 设为「禁用」，Windows 不会删除 `Run` 值，而是在 `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run` 下写一个 REG_BINARY 标记。忽略它就有两个后果：开关显示已开但实际不启动；用户在本应用重新打开开关也救不回来。

因此 `read()` 的生效条件为三条同时成立：

1. `Run\OASX` 存在；
2. 其值去掉引号后与 `Platform.resolvedExecutable` 相等（不区分大小写，统一分隔符）；
3. `StartupApproved\Run\OASX` 不存在，或首字节不是 `0x03`。

`setEnabled(true)` 写 `Run` 值后删除 `StartupApproved\Run\OASX`，让被停用的项恢复。`setEnabled(false)` 只删 `Run` 值。`StartupApproved` 是未公开格式，`0x03` 表示禁用（`0x02` 表示启用）；实现按首字节判断，其余值与缺失一律按启用处理，实测口径记录在 `docs/testing/windows-autostart.md`。

### 4. 打包身份用 `GetCurrentPackageFullName` 判定

传空缓冲区调用：返回 `ERROR_INSUFFICIENT_BUFFER`（122）说明有包身份，返回 `APPMODEL_ERROR_NO_PACKAGE`（15700）说明是普通 exe；其他返回值按失败抛错，不退回「按路径猜」。MSIX 安装后 exe 位于 `C:\Program Files\WindowsApps\...`，但路径判断会被解压到相似目录的 zip 用户误伤，不能当依据。

`packaged` 状态下 `read()` 返回 `AutostartStatus(support: packaged, enabled: false)`，`setEnabled` 直接抛错，不写注册表。

### 5. 不持久化偏好，系统是唯一真相

托盘偏好存 store 是因为窗口关闭行为只由应用自己解释；开机自启的真相在操作系统里，用户可以在任务管理器、系统设置或第三方工具里改。另存一份 `enabled` 必然漂移，还要处理「谁覆盖谁」的冲突。因此：

- `read()` 每次直接查注册表，`AutostartController` 不缓存跨页结果；
- 设置页每次进入重新读取（provider 不保活到离开之后）；
- 写入后立即回读一次并以回读结果更新界面，避免写入被安全软件拦下却显示成功。

不需要 store 键、迁移或 `store/` 门面改动。

### 6. 界面：桌面分组内一个开关

`settings_view.dart` 的桌面分组标题由「桌面托盘」改为「桌面」，先放开机自启，再放托盘项（`功能结构树` 的「设置 → 桌面」同时含托盘与自启）。开关文案「开机时自动启动 OASX」，副标题说明「登录 Windows 后自动打开 OASX。」。

三种渲染：

- `supported`：正常开关，`onChanged` 写入；
- `packaged`：`SwitchListTile` 禁用，副标题改为「Microsoft Store 安装版本暂不支持在应用内设置开机启动。」；
- `unsupportedPlatform`：不渲染该项（macOS/Linux/移动端/Web 的桌面分组本来也只有一个托盘项）。

状态与控制器放在 `app/lib/ui/settings/autostart_state.dart`：只有设置页消费，按架构 §2.3「只有一个页面用的状态留在对应 ui 目录」。其中 `autostartClientProvider` 默认 `createAutostartClient()`，测试用 `overrideWithValue` 注入假客户端；`autostartProvider` 用 `AsyncNotifierProvider(AutostartController.new, isAutoDispose: true)`，离开设置页即丢弃状态，下次进入重新读系统；`setEnabled` 失败时保留旧状态并重抛，页面弹 `设置开机启动失败，请重试`。不自动重试、不静默吞错。

### 7. 启动行为不变

开机拉起与双击启动走同一条路径，显示主窗口。不新增 `--autostart` 参数，也不在 `app.dart` 拦截窗口显示；`desktop_shell` 与启动链路零改动。

### 8. 测试策略

注册表与包身份是系统调用，单元测试不碰真实系统：

- 平台包单测覆盖纯逻辑：值序列化（引号、空格路径）、值解析与路径比较（大小写、`/` 与 `\`）、`StartupApproved` 首字节判定、打包探测返回值到 `AutostartSupport`／抛错的映射。实现里把这些抽成纯函数（`@visibleForTesting`），客户端只做 I/O 编排。
- 设置页 widget 测试用假 `AutostartClient` 覆盖：默认关闭、打开写入、关闭删除、写失败弹提示且开关回原状、`packaged` 时不可操作。
- 真实注册表读写只在 Windows 实机验证，CI（ubuntu）不跑。

## Risks / Trade-offs

- [StartupApproved 是未公开格式] → 只按首字节 `0x03` 判定禁用；实测若与 Windows 11 行为不符，退回「只看 `Run` 值」并把限制写进 `docs/testing/windows-autostart.md` 与 spec 的后续变更。
- [用户移动安装目录] → `Run` 值指向旧路径，`read()` 判为未生效；重新打开覆盖为当前路径。旧值不残留（同名值）。
- [开机启动的工作目录不是安装目录] → `Run` 启动的进程继承 shell 的当前目录。应用资源按 exe 路径解析，验收时专门确认主窗口、日志与 OAS 路径不受影响；若受影响，改为写启动目录快捷方式，另开变更。
- [CI 在 Linux 上编译 Windows 实现] → `win32` 是纯 Dart，DLL 在首次调用时才打开；实现入口先判 `Platform.isWindows`，Linux 上直接返回 `unsupportedPlatform`。
- [多实例] → 应用没有单实例互斥，登录时若已有实例会再起一个。现有行为同样如此，本变更不引入也不修复。

## Migration Plan

无数据迁移，不读写 store。上线后开关默认关闭，只有用户主动打开才写注册表。回退时删除开关与平台客户端，已写入的 `Run\OASX` 需要用户手动删除或在任务管理器禁用，回退说明里要写明这一点。

## Open Questions

- Store 版是否需要跟进 `startupTask`（appxmanifest 扩展 + WinRT `StartupTask.RequestEnableAsync`），取决于 Store 用户占比。
- macOS（LaunchAgent）与 Linux（XDG autostart）是否作为同一能力的后续平台实现。
- 是否要「启动时最小化到托盘」，涉及启动参数与托盘可用性回退，单独评估。

## 代码质量管理体系

**检查命令（提交前从 `app/` 与 `packages/oas_platform/` 分别跑）**

| 面 | 命令 |
| --- | --- |
| 格式 | `cd app && dart format --output=none --set-exit-if-changed lib test` |
| 结构守卫 | `cd app && flutter test test/arch` |
| 静态分析 | `cd app && flutter analyze --no-fatal-infos` |
| 应用测试 | `cd app && flutter test` |
| 平台包测试 | `cd packages/oas_platform && flutter pub get && flutter test` |
| 桌面构建 | `cd app && flutter build windows` |

**守卫规则**

- `app/test/arch/platform_dependency_test.dart`：`oas_platform` 不得引用 App 包或 App 文件；新增的 `win32`、`ffi` 依赖属于 SDK/第三方，允许，但实现里不得出现 `package:oasx/`。
- `app/test/arch/import_direction_test.dart`：`ui/` 不得引 `dart:io`；`window_manager`、`tray_manager`、`flutter_local_notifications` 仍只在 `platform/` 下引用。`oas_platform` 的契约不导出 `win32` 类型，界面只接触 `AutostartStatus`。
- 平台包单测与真实注册表隔离：测试只跑纯函数与假客户端，测试里不出现 `HKCU` 写入。

**CI 挂载**

平台包测试目前不在 CI 里（`ci.yml` 的 test job 只在 `app/` 跑）。本变更在 test job 增加 `working-directory: packages/oas_platform` 的 `flutter pub get && flutter test`，并沿用现有 `ci-ok` 汇总门，不新增必需检查名。范围判定已覆盖 `packages/**`。

**验证矩阵**

| 改动面 | 需要的证据 |
| --- | --- |
| 平台能力 | 平台包单测通过；Windows 实机核对注册表值与任务管理器状态 |
| 设置页 | widget 测试覆盖四种状态；Windows 实机走一遍开/关 |
| 开机行为 | 注销或重启一次，确认自动启动且主窗口正常 |
| 未覆盖 | macOS/Linux/移动端/Web 不提供入口；MSIX 由 spec 的降级场景覆盖，若拿不到 Store 构建要写「未运行」 |
