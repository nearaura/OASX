# 应用骨架

## Purpose

统一 OASX 主界面的两级菜单、主视图与独立页的导航行为，让同一个业务目的地在不同骨架下都能进入，并能保持用户当前的选择。

## ADDED Requirements

### Requirement: 主视图路由命名

主视图业务路由的页面段 SHALL 以 `view` 结尾，直接拼接且不加连字符。业务名已以 `view` 结尾时 SHALL 沿用原名，例如 `overview`。页面段之后可有任务 ID 等路径参数。其他路由 SHALL NOT 使用该后缀。

一级菜单和二级菜单的交互规则见 [两级菜单导航](../../../navigator/specs/menu-navigation/spec.md)。

#### Scenario: 主视图使用约定的路由名称

- **WHEN** 用户从主界面选择「参数」或「总览」
- **THEN** 「参数」使用 `/instances/:instanceId/argsview/:taskId`，「总览」沿用已以 `view` 结尾的 `/instances/:instanceId/overview`

### Requirement: 独立页骨架

首次配置和启动连接失败等独立流程 SHALL 使用独立页。页面 SHALL 提供与当前流程相关的操作，左上角 SHALL NOT 显示返回按钮。

#### Scenario: 打开首次配置

- **WHEN** App 显示首次配置
- **THEN** 整页显示配置内容及其操作，主界面菜单和底栏均不显示

#### Scenario: 从主界面打开独立页并完成

- **WHEN** 用户在宽屏、中屏或窄屏的「连接」设置打开独立配置页，在独立页期间改变窗口宽高比并完成配置
- **THEN** 应用返回「连接」设置，主界面按返回时的窗口宽高比选择骨架

### Requirement: 登录独立页与主视图切换

应建立连接或登录时，应用 SHALL 显示独立的 `/login`，替代 `/disconnected`。`/onboarding` SHALL 继续用于首次配置。骨架 SHALL 通过单一路由出口显示当前主视图，主视图离开后需要恢复的状态由 Riverpod 保留。

#### Scenario: 打开登录

- **WHEN** 应用进入原断开页面所对应的连接流程
- **THEN** 应用 SHALL 打开 `/login`，显示旧版样式的居中连接表单，隐藏主菜单、底栏和左上角返回按钮
