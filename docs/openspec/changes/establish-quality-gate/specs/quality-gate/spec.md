# Spec Delta

## Purpose

为 OASX 的 `solana` 分支提供可核实的合并依据。维护者和贡献者可以从同一个检查结果判断本次改动是否通过必需验证，以及哪些检查因改动范围而跳过。

## ADDED Requirements

### Requirement: 按改动范围运行检查

CI MUST 对目标为 `solana` 的 PR 判定改动范围。应用及 CI 配置改动须运行格式、lint、静态分析、结构测试和 Flutter 测试检查。明确排除的文档改动可跳过 Flutter 检查。`solana` 的推送和手动触发须运行完整检查。

#### Scenario: 应用改动通过

- **WHEN** 一个修改应用文件的 PR 提交到 `solana`，且所有必跑检查通过
- **THEN** CI 记录各检查结果，并报告门禁成功

#### Scenario: 纯文档改动

- **WHEN** 一个 PR 只包含明确排除的文档路径，且范围判定成功
- **THEN** CI 跳过 Flutter 检查，并报告门禁成功

#### Scenario: 集成分支推送或手动触发

- **WHEN** 有提交推送到 `solana`，或维护者手动触发 CI
- **THEN** CI 运行格式、静态分析和测试检查

### Requirement: 架构约束由结构测试守住

CI MUST 运行 `app/test/arch/import_direction_test.dart`，覆盖 `ui/` 外不引 `ui/`、`ui/` 内 skeleton → 业务域 → common/themes 单向引用、`ui/` 不引用 `dart:io`、`state/` 子目录之间不互引，以及禁止只有 `export` 语句的转发文件。统一出口文件 MUST 显式登记为白名单。

#### Scenario: 底层反向引用业务域

- **WHEN** `ui/themes/` 或 `ui/common/` 引用了业务域文件
- **THEN** 结构测试失败，汇总检查失败

#### Scenario: 纯转发文件

- **WHEN** 新增 Dart 文件除 `export` 外没有任何声明，且不在白名单中
- **THEN** 结构测试失败，并提示把实现放到最终目录

### Requirement: 纠偏优先固化为 lint

CI MUST 运行 `app/analysis_options.yaml` 中启用的 lint 规则，且 error 与 warning MUST 阻断检查。新增 lint MUST 对应一个已发生过的错误写法；无法用 lint 表达的约束才允许写入结构测试或 prose 文档。

#### Scenario: 已有 lint 覆盖的错误写法

- **WHEN** 代码触发已启用的 lint 规则
- **THEN** `flutter analyze` 失败，汇总检查失败，报错包含修复方向

### Requirement: 必跑检查结果决定合并门禁

CI MUST 为目标为 `solana` 的 PR 提供同名的汇总检查。GitHub MUST 将该结果设为 PR 必需检查。范围判定失败，或任一必跑检查失败、取消、未完成时，当前提交须无法凭门禁结果合并。

#### Scenario: Flutter 测试失败

- **WHEN** PR 的 Flutter 测试失败
- **THEN** 汇总检查失败，GitHub 阻止该 PR 合并

#### Scenario: 检查范围无法确定

- **WHEN** CI 无法完成改动范围判定
- **THEN** 汇总检查失败，并保留可供查看的失败结果

#### Scenario: 必跑检查未完成

- **WHEN** 适用当前 PR 的必跑检查被跳过、取消或仍在等待
- **THEN** 当前提交没有成功的门禁结果，GitHub 阻止该 PR 合并
