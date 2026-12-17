# Proposal

## Why

OASX 在桌面端是常驻客户端：用户开机后先看主机和任务，再回到自己的事。现在每次登录 Windows 都得自己找快捷方式；设置页的桌面分组已有托盘相关项，缺「自启」这一项，`docs/openspec/规划/功能结构树.md` 的「设置 → 桌面」已经把它列为目标。

Windows 有两条分发链路：`release-windows.yml` 产出的 zip 免安装包，和 `release-msix.yml` 提交到 Microsoft Store 的 MSIX。MSIX 应用写 `HKCU` 会被注册表虚拟化——写入在自己进程里读得到，登录时系统不会启动它。只加一个开关而不区分构建，等于给 Store 用户一个显示「已开」却不生效的假开关。

## What Changes

- 在 `packages/oas_platform` 增加通用开机自启能力：读取当前是否生效、启用、禁用。Windows 走当前用户的 `Run` 注册表项，其余端显式报告不支持。
- 设置页桌面分组增加「开机时自动启动 OASX」开关。状态每次进入设置页从系统读取，App 不另存一份偏好。
- 尊重任务管理器对启动项的停用：`StartupApproved` 里的禁用标记算作未生效；重新打开开关时清除该标记。
- 检测 MSIX 打包身份：打包构建显示不可用说明，不写注册表，避免「显示已开、实际不启动」。
- 启动项指向当前可执行文件；用户移动或换目录安装后开关显示关闭，重新打开即覆盖为当前路径。
- 开机拉起后的行为与手动启动一致：正常显示主窗口。不新增启动参数，不改 `app.dart` 装配。
- 写读失败一律显式报错并在设置页提示，不静默回退到「已启用」。

## Capabilities

### New Capabilities

- `platform-capabilities`: 开机自启契约、Windows 注册表实现、任务管理器禁用状态、打包版降级与错误语义。
- `settings`: 桌面设置页的开机自启项、状态来源与失败提示。

### Modified Capabilities

无。当前归档规范目录为空。

## Impact

实现位于 `packages/oas_platform/lib/src/autostart_client*.dart` 与 `app/lib/ui/settings/`；平台包新增 `win32`、`ffi` 依赖（`win32` 6.4.0 已由 `package_info_plus` 等现有依赖解析进 `app/pubspec.lock`）。受影响平台为 Windows；macOS、Linux、移动端与 Web 保持无入口。不涉及存储、ws 协议与发布链路。MSIX/Store 版本的真自启需要 appxmanifest 的 `startupTask` 扩展与 WinRT 调用，另开变更。
