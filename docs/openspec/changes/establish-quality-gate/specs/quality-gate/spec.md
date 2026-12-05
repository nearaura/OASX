# Spec Delta

## Purpose

为 OASX 的 `solana` 分支提供可核实的合并依据。维护者和贡献者可以从同一个检查结果判断本次改动是否通过必需验证，以及哪些检查因改动范围而跳过。

## ADDED Requirements

### Requirement: 按改动范围运行检查

CI MUST 对目标为 `solana` 的 PR 判定改动范围。应用及 CI 配置改动须运行格式、静态分析和测试检查。明确排除的文档改动可跳过 Flutter 检查。`solana` 的推送和手动触发须运行完整检查。

#### Scenario: 应用改动通过

- **WHEN** 一个修改应用文件的 PR 提交到 `solana`，且所有必跑检查通过
- **THEN** CI 记录各检查结果，并报告门禁成功

#### Scenario: 纯文档改动

- **WHEN** 一个 PR 只包含明确排除的文档路径，且范围判定成功
- **THEN** CI 跳过 Flutter 检查，并报告门禁成功

#### Scenario: 集成分支推送或手动触发

- **WHEN** 有提交推送到 `solana`，或维护者手动触发 CI
- **THEN** CI 运行格式、静态分析和测试检查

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
