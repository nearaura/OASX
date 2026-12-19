# Performance Measurement

## Purpose

定义 OASX 的性能测试域：覆盖速度、帧率、内存、CPU 四项；面向 Android、iOS、Linux、macOS、Web、Windows 六个平台（鸿蒙按同一口径后续纳入），每项给出采集工具、产物格式与判读口径，并规定哪些数字可以进基线、哪些只能用于定位。

## ADDED Requirements

### Requirement: 范围开放，工具不封死

本域 SHALL 以「速度、帧率、内存、CPU」四类问题为起点，但 SHALL NOT 把工具清单固定成封闭集合。新增工具或新增类别，只要满足产物格式与测试要求即可纳入。

#### Scenario: 新增一个工具
- **WHEN** 需要测一个新指标（例如首屏可交互耗时）
- **THEN** 归入现有类别或新增类别，补工具、产物字段与测试；不要求先改既有清单

#### Scenario: 当前只做了启动
- **WHEN** 当前只有启动测量
- **THEN** 文档标注其余类别「尚无工具」，而不是宣称「本域只测启动」

### Requirement: 每个工具必须写明不该用的场景

文档中每个工具 SHALL 列出它的不适用场景；只写「能做什么」而没有「什么时候别用」的条目，视为说明未完成。

#### Scenario: 新增工具说明
- **WHEN** 给某个工具补文档
- **THEN** 同时写清误用后果与正确替代，缺一不可

### Requirement: 工具、脚本、测试三件套

每项 SHALL 同时具备：可被单元测试的工具（纯函数优先）、把工具串起来的脚本、覆盖边界条件的测试。只有脚本没有测试的，视为未完成。

#### Scenario: 提交一项测量工具
- **WHEN** 新增帧率统计工具
- **THEN** 同时提供 `lib/dev/` 下的实现与 `test/dev/` 下的用例，覆盖空输入、单样本、分位与阈值边界

### Requirement: 产物格式固定

每次采集 SHALL 输出机器可读 JSON，落在 `build/performance/`，字段名与单位固定；生成物不提交。

#### Scenario: 解析旧产物
- **WHEN** 三个月后回看一次采集
- **THEN** 用当前工具即可解析，字段含义不依赖当时的口头约定

### Requirement: 统计口径统一

汇总 SHALL 输出样本数、median、p95、min、max；样本少于 5 时 SHALL 标注「仅供参考」，不输出分位数结论。

#### Scenario: 样本不足
- **WHEN** 只有 3 个样本
- **THEN** 输出原始值与中位数，标注不足，不据此判定回归

### Requirement: 帧率判据明确

帧率 SHALL 以「单帧 `build + raster` 超过刷新预算」判定卡顿；预算 SHALL 可配置，默认 60 Hz 的 16.7 ms。报告 SHALL 给出卡顿帧数、卡顿比例、p95 与最差帧。

#### Scenario: 60 Hz 设备
- **WHEN** 一帧构建 12 ms、光栅化 6 ms
- **THEN** 计入卡顿（18 ms > 16.7 ms），并计入最差帧

#### Scenario: 144 Hz 设备
- **WHEN** 同一帧在 144 Hz 设备上
- **THEN** 使用 6.9 ms 预算重新判定，卡顿比例更高

### Requirement: 内存看趋势

内存 SHALL 以字节为单位记录堆、外部内存与进程常驻内存；单次快照 SHALL NOT 被解释为泄漏，判断必须基于多次采样的趋势。

#### Scenario: 单次高水位
- **WHEN** 某次采样堆内存偏高
- **THEN** 只记录，不下「内存泄漏」结论；需要重复采样与操作序列

### Requirement: 模式限制

速度、帧率、CPU 的数字 SHALL 来自 `--profile` 构建；release 只允许记录外部可得的进程级指标（RSS、体积），且 SHALL 与 profile 数字分表。

#### Scenario: release 上量帧率
- **WHEN** 要求在 release 上量帧率
- **THEN** 说明没有 VM service，只能通过系统级工具记录，且不与 profile 结果比较

### Requirement: 不把噪声接进门禁

CI SHALL 只运行工具与测试的纯函数校验，SHALL NOT 以时间、帧率、内存数值作为通过条件；阈值门需要独立提案，且必须先在多台机器上稳定。

#### Scenario: 想加「启动超过 700 ms 就失败」
- **WHEN** 有人提出把启动耗时设为 CI 门槛
- **THEN** 先提供跨机器稳定性证据；在拿到之前只登记、不阻断

### Requirement: 边界必须写明

文档 SHALL 按项列出测不到的内容，至少包含：进程创建精度、首帧后的细粒度、release 内部状态、集成测试不能代表真实启动、桌面与 Web 没有 systrace 等价物、Web 没有 VM service、平台之间数字不可直接互比。

#### Scenario: 引用数字
- **WHEN** 在文档或 PR 中引用性能数字
- **THEN** 同时说明项目、构建模式与采样条件
