# 品牌标志（BrandMark）

## Purpose

提供 OASX 唯一的一份品牌标志几何与渲染组件，使启动等待态、应用内标识和启动器图标来自同一来源，并保证标志在首帧可画、不引入加载依赖。

## ADDED Requirements

### Requirement: 矢量绘制

标志 SHALL 由矢量路径（`Path` / `CustomPaint`）绘制；MUST NOT 在运行时解码位图作为标志主体。启动器使用的 PNG 图标 SHALL 由同一份几何离线导出，而不是另画一份。

#### Scenario: 首帧画标志

- **WHEN** 启动等待态在第一帧就画出标志
- **THEN** 不触发任何图片解码或文件读取，绘制只依赖编译期常量

#### Scenario: 新增位图标志

- **WHEN** 有人把一张 PNG 作为应用内标志塞进组件
- **THEN** 视为违反本要求；位图只允许出现在平台启动器图标目录

### Requirement: 变体

标志 SHALL 提供彩色（浅色底 / 深色底）、单色和启动器 `tile` 四种形态，几何完全一致，只有取色与底板不同。变体 SHALL 可由调用方显式指定，不强制读 `Theme`；未指定时 MAY 按 `Theme.brightness` 取默认。

#### Scenario: 等待屏不依赖主题

- **WHEN** 主题尚未加载，等待态已经要画标志
- **THEN** 调用方显式传入变体，绘制不读 `Theme.of`

#### Scenario: 深色底

- **WHEN** 深色模式下显示标志
- **THEN** 使用深色底变体，而不是把浅色底图形反相

### Requirement: 尺寸与光学居中

标志 SHALL 以高度（`size`）为唯一尺寸输入，宽度由固定 `aspect` 推导。标志 SHALL 提供 ink 质心（`visualCentre`）与 `opticalShift(size)`，使调用方能把视觉中心而不是包围盒中心对齐到目标位置。标志 MUST NOT 随文字缩放（`textScaler`）变化。

#### Scenario: 居中到容器

- **WHEN** 把标志居中放进一个方形区域
- **THEN** 使用 `opticalShift(size)` 修正，使 ink 的质心落在区域中心

#### Scenario: 大字号

- **WHEN** 系统字号调到最大
- **THEN** 标志尺寸不变，只有它旁边的文字变大

### Requirement: 使用位置登记

标志 SHALL 只出现在 proposal.md 登记的位置：启动等待态、关于/版本信息、空态。新增使用位置 SHALL 先写进 proposal.md 再进代码。

#### Scenario: 新页面想放标志

- **WHEN** 页头想加一个标志
- **THEN** 先更新 proposal.md 的登记表，再提代码

### Requirement: 与启动器图标一致

应用内标志、各平台启动器图标和 Web favicon SHALL 来自同一份几何。几何调整后，启动器图标 SHALL 一并重新导出；不允许应用内标志与图标形状不同。

#### Scenario: 改了标志曲线

- **WHEN** 调整了主体轮廓
- **THEN** 各平台图标同步重新导出，并在提交说明里列出受影响的文件

### Requirement: 无障碍

标志 SHALL 通过 `Semantics` 暴露为图片并提供固定品牌名标签；纯装饰用法 SHALL 显式排除语义，避免读屏把它读成正文。

#### Scenario: 读屏遇到标志

- **WHEN** 读屏聚焦到标志
- **THEN** 播报品牌名（`OASX`），不播报相邻装饰或状态文字

### Requirement: 等待态约束

标志的等待态用法 MUST 纯绘制：不读存储、不读主题、不发网络、不等待任何 `Future`。它出现的时长由启动门决定，组件本身 MUST NOT 定时或自动消失。

#### Scenario: 存储打不开

- **WHEN** 存储门闩报错
- **THEN** 标志照常绘制，离开与否由启动门与错误界面决定

### Requirement: 质量守卫

仓库 SHALL 用自动检查守住标志的几何与变体：`aspect`、`visualCentre`、各变体存在性、无位图解码。若采用母版生成链，生成物 SHALL 带 `--check` 模式并挂进 CI 汇总门。

#### Scenario: 改了常量但没重新生成

- **WHEN** 生成物与母版不一致
- **THEN** `--check` 失败并指出需要重新生成的文件

#### Scenario: 变体被删

- **WHEN** 某个变体从实现里消失
- **THEN** 单元测试失败，指出缺哪个变体
