# Windows · 开机自启

- Date: 2026-12-17
- Device and environment: Windows 11 26H2（10.0.26300），Flutter 3.50.1 stable，Windows 桌面会话；`flutter build windows` 用本机 Visual Studio Build Tools
- 相关变更：`docs/openspec/changes/add-autostart/`

## What ran

自启状态完全以注册表为准，Windows 实现没有可注入的假宿主，所以用一个一次性测试（跑完即删、不提交）直接调用真实的 `createAutostartClient()`，每一步用 `reg query` 对账：

1. `read()`：`support = supported`，`enabled = false`；`HKCU\Software\Microsoft\Windows\CurrentVersion\Run` 下没有 `OASX`。
2. `setEnabled(true)`：回读 `enabled = true`；`reg query ...\Run /v OASX` 退出码 0，值为 `REG_SZ "C:\Users\...\flutter_tester.exe"`——带引号的绝对路径，测试进程的可执行文件。
3. 按任务管理器的写入格式手动写 `HKCU\...\Explorer\StartupApproved\Run\OASX = 03 00 00 00 ...`（`REG_BINARY`）后 `read()`：`enabled = false`。首字节 `0x03` 在这台机器上确实表示「已停用」。
4. `setEnabled(true)`：回读 `enabled = true`，且 `StartupApproved\Run\OASX` 已被删除（`reg query` 退出码 1）。重新启用会清掉任务管理器的停用标记。
5. `setEnabled(false)`：回读 `enabled = false`，`Run\OASX` 已删除（退出码 1）。
6. 脚本结束后复查两个键，均无 `OASX`，没有留下启动项。

平台包纯逻辑另有单测：值格式、带引号路径解析、大小写与 `/`↔`\` 等价比较、approval 首字节判定、`GetCurrentPackageFullName` 返回值映射、UTF-16LE 解码。

## Result

注册表读、写、删、回读与任务管理器停用标记的处理全部通过实机验证，验证后系统状态已复原。`flutter build windows` 通过（Release）。

## Not covered

- **注销/重启后的实际登录启动**：需要中断当前桌面会话，本次未做；「写入的值能被 Windows 登录流程执行」只验到注册表层面，没有实跑一次登录。
- **任务管理器「启动应用」列表**：没有打开图形界面确认条目名称与状态，只按同样的注册表格式模拟了停用标记。
- **MSIX/Store 打包版**：本机没有包身份，`packaged` 分支只有映射函数单测，没有真实包运行；注册表虚拟化下的行为未验证。
- **设置页开关的鼠标点击**：本次直接驱动平台客户端，没有在窗口里点开关；UI 的分支与提示由 `app/test/ui/settings/autostart_settings_test.dart` 覆盖。
- **构建目录改名后开关显示关闭**：由纯函数单测覆盖（注册值路径与当前 exe 不一致即视为关闭），没有实际改名跑一次。
- macOS / Linux / 移动端 / Web：该能力只在 Windows 实现，其余返回 `unsupportedPlatform`（设置页不渲染）。
