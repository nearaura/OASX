# Tasks

## 1. 平台能力（`packages/oas_platform`）

- [x] 1.1 定义契约：`autostart_client.dart` 放 `AutostartSupport`、`AutostartStatus`、`AutostartClient`、`AutostartError` 与 `createAutostartClient()`，按 `dart.library.io` 条件导入 `autostart_client_io.dart` / `autostart_client_stub.dart`；`lib/oas_platform.dart` 只导出契约与工厂，不导出 `win32` 类型。
- [x] 1.2 实现 Windows 注册表读写：`Run\OASX` 的写入 / 删除 / 查询，值格式为带引号的 `Platform.resolvedExecutable`；`StartupApproved\Run\OASX` 的读取（首字节 `0x03` 判禁用）与启用时删除；非 Windows 返回 `unsupportedPlatform`。入口先判 `Platform.isWindows`，不在导入期加载 DLL。
- [x] 1.3 实现打包身份探测：`GetCurrentPackageFullName` 空缓冲调用，122 → `packaged`，15700 → 普通 exe，其他 → 抛 `AutostartError`。
- [x] 1.4 把可测逻辑抽成纯函数（值序列化与解析、路径比较、approval 字节判定、探测返回值映射），放 `packages/oas_platform/test/autostart_client_test.dart`；测试不写真实注册表。
- [x] 1.5 `packages/oas_platform/pubspec.yaml` 增加 `win32: ^6.4.0`、`ffi: ^2.2.0`（与 `app/pubspec.lock` 现有解析一致）；`flutter pub get` 后确认 `app/pubspec.lock` 只在需要处变化。

## 2. 设置页（`app/lib/ui/settings/`）

- [x] 2.1 新增 `autostart_state.dart`：`autostartClientProvider`（默认 `createAutostartClient()`，可覆盖）与 `AutostartController extends AsyncNotifier<AutostartStatus>`，provider 用 `isAutoDispose: true`；`setEnabled` 写入后回读，失败保留旧状态并重抛。
- [x] 2.2 `settings_view.dart` 桌面分组标题改「桌面」，加入「开机时自动启动 OASX」：`supported` 显示开关，`packaged` 显示禁用行与说明，`unsupportedPlatform` 不渲染；失败弹 `设置开机启动失败，请重试`。
- [x] 2.3 新增 `app/test/ui/settings/autostart_settings_test.dart`：假客户端覆盖默认关闭、打开写入、关闭删除、写失败回滚并提示、`packaged` 不可点；沿用 `settings_export_test.dart` 的 `ProviderScope` 覆盖写法。

## 3. 文档与 CI

- [x] 3.1 新建 `docs/testing/windows-autostart.md`：环境、执行的命令、注册表核对、任务管理器状态、重启结果，未运行的项写原因。
- [x] 3.2 更新 `docs/architecture.md`：§3.2 能力表加「开机自启」行（Dart 位置、桌面实现、不支持平台），§8 任务导航加一行，§10 验证矩阵加平台包测试命令。
- [x] 3.3 `.github/workflows/ci.yml` 的 test job 增加 `working-directory: packages/oas_platform` 的 `flutter pub get && flutter test`，让平台包测试进入 `ci-ok` 汇总。

## 4. 验证

- [x] 4.1 `cd app && dart format --output=none --set-exit-if-changed lib test && flutter test test/arch && flutter analyze --no-fatal-infos && flutter test`。
- [x] 4.2 `cd packages/oas_platform && flutter pub get && flutter test`。
- [x] 4.3 `cd app && flutter build windows`。
- [x] 4.4 Windows 实机注册表往返（真实客户端 + `reg query`）：打开开关 → 值为带引号的当前 exe；按任务管理器格式写停用标记 → 回读为关闭；重开 → 标记被删除；关闭 → 值消失。
- [ ] 4.5 注销或重启一次确认自动启动、任务管理器「启动应用」图形界面核对——未运行：需要中断当前桌面会话并人工点选。
- [x] 4.6 记录未覆盖项（macOS/Linux/移动端/Web；MSIX 构建不可得，写未运行）与实际退出码。

## Workflow follow-up

- 提交按「平台能力 → 设置页 → 文档与 CI」拆三段，每段一个提交、控制在 5 个文件以内。
- MSIX/Store 的 `startupTask` 支持另开变更，不复用本变更的开关（打包版的可操作路径与清单扩展都不同）。
- 完成后归档本变更，把 `platform-capabilities` 与 `settings` 的差异合并进 `docs/openspec/specs/`。

## Verification record

2026-12-17，Windows 11 26H2（10.0.26300），Flutter 3.50.1 stable。

| 命令 | 结果 |
|---|---|
| `cd app && dart format --output=none --set-exit-if-changed lib test` | 通过，0 changed，退出码 0 |
| `cd app && flutter test test/arch` | 通过，21 个用例，退出码 0 |
| `cd app && flutter analyze --no-fatal-infos` | 退出码 0；只剩 9 条既有 info，与本变更无关 |
| `cd app && flutter test` | 通过，354 个用例，退出码 0 |
| `cd packages/oas_platform && flutter pub get && flutter test` | 通过，9 个用例，退出码 0 |
| `cd app && flutter build windows` | 通过（Release） |
| Windows 实机注册表往返 | 通过，明细见 `docs/testing/windows-autostart.md` |

- 未运行：注销/重启后的真实登录启动、任务管理器图形界面核对、MSIX 打包版与注册表虚拟化。原因见验证记录的「Not covered」。
- `app/pubspec.lock` 无变化：`win32 6.4.0`、`ffi 2.2.0` 已在锁定版本内，`flutter pub get` 只改动了各平台生成的插件注册文件（内容无差异，已还原）。
- OpenSpec CLI 未安装（`npx openspec` 无可用可执行文件），`openspec validate` 未运行；本目录文件按仓库现有变更格式手写。
