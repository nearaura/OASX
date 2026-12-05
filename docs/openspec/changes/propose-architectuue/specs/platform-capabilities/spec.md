# OASX 平台能力

## Purpose

为 OASX 页面和本机运行时提供统一的平台能力入口。各操作系统的适配集中维护，调用方能查询当前构建支持的能力，并区分能力缺失与单次调用的结果。

## ADDED Requirements

### Requirement: 统一平台入口

`oas_platform` SHALL 集中提供 Windows、macOS、Linux、Android、iOS、鸿蒙和 Web 的适配入口及对应的原生桥接。App SHALL 按当前系统装配平台对象，通过统一能力表查询当前系统和构建实际支持的能力。

#### Scenario: 同一功能运行在不同系统

- **WHEN** 两个平台构建提供不同的系统能力
- **THEN** App 从各自的平台适配得到能力表，并据此选择可用入口

### Requirement: 能力缺失和调用结果

调用缺失的能力时，`oas_platform` SHALL 抛出带能力标识的 `CapabilityMissing`。平台调用 SHALL 通过统一错误语义表达权限状态相关错误、用户取消和操作失败。

#### Scenario: 平台缺少托盘能力

- **WHEN** 调用方请求当前构建未提供的托盘操作
- **THEN** 调用抛出标明托盘能力的 `CapabilityMissing`

#### Scenario: 系统支持通知但尚未授权

- **WHEN** 当前构建支持通知，用户尚未授予通知权限
- **THEN** 能力表报告支持通知，通知接口报告实际的授权状态
