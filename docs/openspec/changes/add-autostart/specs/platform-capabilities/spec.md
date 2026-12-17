# Spec Delta

## Purpose

为桌面端提供「登录后自动启动 OASX」的平台能力：读取当前是否生效、启用、禁用；在能力不可用的构建上明确报告原因，而不是返回成功。

## ADDED Requirements

### Requirement: 开机自启由平台包统一提供

`oas_platform` SHALL 提供开机自启能力：读取当前是否生效、启用、禁用。它 MUST NOT 向调用方导出注册表句柄或 `win32` 类型；App 与界面 MUST NOT 直接读写注册表或平台自启配置。

#### Scenario: 读取当前状态
- **WHEN** 调用方读取自启状态
- **THEN** 返回是否生效与该构建的能力状态，且不修改系统

#### Scenario: 重复启用
- **WHEN** 已经启用时再次启用
- **THEN** 结果仍为启用，不产生第二个启动项或重复的命令行

#### Scenario: 不支持的平台
- **WHEN** 在 Web、macOS、Linux、Android 或 iOS 调用该能力
- **THEN** 返回 `unsupportedPlatform`，不写入任何系统配置

### Requirement: Windows 启动项指向当前可执行文件

Windows 实现 SHALL 在当前用户的 `HKCU\Software\Microsoft\Windows\CurrentVersion\Run` 下写入名为 `OASX` 的字符串值，内容为当前可执行文件的带引号绝对路径，不附加启动参数；禁用时 SHALL 删除该值。路径含空格时 MUST 仍能由系统正确启动。

#### Scenario: 启用后核对注册表
- **WHEN** 用户在设置页打开开关
- **THEN** `Run` 下出现 `OASX`，值为带引号的当前 exe 路径

#### Scenario: 禁用
- **WHEN** 用户关闭开关
- **THEN** `OASX` 值被删除；本来就不存在时视为成功

#### Scenario: 路径已经改变
- **WHEN** `OASX` 值存在但指向另一个路径（用户移动或换目录安装）
- **THEN** 状态报告为未生效；再次启用时覆盖为当前路径

### Requirement: 任务管理器的停用状态必须被尊重

系统 MUST 把 `StartupApproved\Run` 中对 `OASX` 的禁用标记视为未生效，并在启用时清除该标记，使设置页能够重新启用被任务管理器停用的启动项。

#### Scenario: 用户在任务管理器停用
- **WHEN** 用户在任务管理器把 OASX 设为禁用，而 `Run` 值仍在
- **THEN** 设置页显示为关闭

#### Scenario: 重新启用
- **WHEN** 用户在本应用重新打开开关
- **THEN** 清除禁用标记并保留指向当前 exe 的 `Run` 值，下次登录会启动

### Requirement: 打包构建显式降级

Windows 实现 MUST 通过 `GetCurrentPackageFullName` 判断当前是否为 MSIX/Store 打包构建。打包构建 MUST NOT 写入注册表，状态 MUST 报告为打包版不支持并说明原因。

#### Scenario: Store 安装版本
- **WHEN** 用户在 MSIX 安装的 OASX 中打开设置页
- **THEN** 开关显示不可用并说明原因，注册表未被写入

#### Scenario: 无法判断打包身份
- **WHEN** 打包身份探测返回未知错误
- **THEN** 按失败报告，不退回猜测，也不静默写入

### Requirement: 读写失败显式报告

读取或写入失败 MUST 抛出带原因的异常；MUST NOT 返回「已启用 / 已禁用」，也不得吞掉错误。

#### Scenario: 写入被拒绝
- **WHEN** 注册表写入因权限或策略失败
- **THEN** 调用抛错，界面提示失败并保持系统实际状态

### Requirement: 状态以系统为唯一来源

系统 MUST NOT 为开机自启另存应用侧偏好；状态 MUST 每次从操作系统读取。

#### Scenario: 设置页重新打开
- **WHEN** 用户离开设置页后再次进入
- **THEN** 开关显示系统当前状态，而不是上次点击的值
