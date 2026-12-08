# Proposal

## Why

现有 CI 会运行 Flutter 测试，但 Ubuntu 测试失败时整次运行仍可显示成功。测试基线已在主题迁移时清零，但依赖方向和 export 约束只写在文档里、没有测试守卫，CI 也还没把汇总结果接成必需检查。把这三块一起接上，后续变更才能用同一检查判断是否具备合并条件。

## What Changes

- 修复 Ubuntu 测试基线。用实际应用行为的 smoke test 替换模板计数器测试，并修复参数夹具路径及解析断言。
- 将现有分析、测试与新增 Dart 格式检查汇总为一个稳定结果。应用改动须通过相关检查，纯文档改动可跳过 Flutter 检查，路径判定失败应明确阻断。
- 补齐代码结构测试：在 `test/arch/import_direction_test.dart` 加入 ui 内部分层、`ui/` 禁 `dart:io`、state 域间不互引，并加一条禁止纯 `export` 转发文件的检查。
- 将纠偏落成 lint 规则：在 `app/analysis_options.yaml` 启用带明确修复指引的 lint，让易误用的写法在编辑期就被拦下。
- 将结构测试与格式、分析、测试一起纳入 `CI OK` 汇总，缺少任一检查时汇总失败。
- 将汇总结果登记为 `solana` 的 PR 必需检查。沿用现有外部贡献审批和小改动直接提交约定。
- 本次范围限于可运行的质量门禁。发布流水线、黄金图、跨端 fixture 和平台构建另行规划。

## Capabilities

### New Capabilities

- `quality-gate`：定义 `solana` 的检查范围、门禁结果和合并条件。

### Modified Capabilities

## Impact

涉及 `.github/workflows/ci.yml`、`app/analysis_options.yaml`、`app/test/arch/`、`app/test/`、贡献指南和验证矩阵、`docs/architecture.md` 的依赖方向章节，以及 GitHub 的 `solana` 保护配置。
