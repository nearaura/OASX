# Proposal

## Why

现有 CI 会运行 Flutter 测试，但 Ubuntu 测试失败时整次运行仍可显示成功。先把测试基线和合并信号接起来，后续变更才能用同一检查判断是否具备合并条件。

## What Changes

- 修复 Ubuntu 测试基线。用实际应用行为的 smoke test 替换模板计数器测试，并修复参数夹具路径及解析断言。
- 将现有分析、测试与新增 Dart 格式检查汇总为一个稳定结果。应用改动须通过相关检查，纯文档改动可跳过 Flutter 检查，路径判定失败应明确阻断。
- 将汇总结果登记为 `solana` 的 PR 必需检查。沿用现有外部贡献审批和小改动直接提交约定。
- 本次范围限于可运行的质量门禁。发布流水线、黄金图和新的分层守卫另行规划。现有分层约定继续用于审查。

## Capabilities

### New Capabilities

- `quality-gate`：定义 `solana` 的检查范围、门禁结果和合并条件。

### Modified Capabilities

## Impact

涉及 `.github/workflows/ci.yml`、`app/test/`、贡献指南和验证矩阵，以及 GitHub 的 `solana` 保护配置。
