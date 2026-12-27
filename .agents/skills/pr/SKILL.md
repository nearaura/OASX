---
name: pr
description: Open or update an internal pull request in nearaura/OASX, including writing or rewriting its description. Use for every PR the maintainer creates or edits here, and for /pr. The integration branch is solana; master is frozen.
---

Ship the current change as a pull request a reviewer can understand from the description alone: why it exists, the shape of the implementation, and what was actually verified. base 永远是 `solana`，不是 `master`。

1. 一个 PR 一个主题。确认改动有明确目标；不要因为某个 issue 存在就自动把实现包装成 PR。关联 issue（如有）。重构期间不夹带无关的写死值、路径和默认文案改动。
2. 从最新 `solana` 开分支，分支 upstream 是它自己，绝不直接推 `solana`。提交信息用 `type(scope): summary`；只暂存明确路径，不用 `git add .`。
3. 读完整 diff 与相关代码，确认能解释所有权与行为；提 PR 前只要相关的测试（聚焦受影响的测试文件/目录，本地用 `cd app && dart run testrun`，见 `.agents/skills/testrun`；命令真源见 CONTRIBUTING「常用检查」）通过即可，`flutter analyze`、全量 `flutter test` 和格式检查由 CI 执行，不需要本地重复跑；收集实际跑过的验证。
4. 用仓库内的 [PR 模板](../../../.github/PULL_REQUEST_TEMPLATE.md) 写正文：
   - **Why the change**：一句话。
   - **Special things to note**：1–3 条 reviewer 提醒；未运行的检查也写这里。
   - **Change outline**：最少的图（文件树/调用链/关键形状），每图一句说明，不写逐文件流水账。
   - **Verification**：实际执行的命令与结果，用表格；平台分开写。
   正文用中文，一个人对另一个人说话。
5. 用 `gh pr create --base solana --body-file <文件>` / `gh pr edit --body-file <文件>` 发布，再 `gh pr view` 确认渲染结果；报告 PR URL、关联 issue 和 CI 状态。

不要主动创建 PR，除非用户在当次对话里明确要求。