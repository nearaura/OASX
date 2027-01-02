# 仓库指南

## 项目结构与模块组织

面向 Android、iOS、Linux、macOS、Web、Windows 的 Flutter 应用，工程在 `app/`；`app/lib/` 已清空重建，旧实现仅在 `app/lib-bak/` 参考。测试在 `app/test/`，资源在 `app/assets/`，Web 文件在 `app/web/`，平台运行器在 `app/` 下对应目录，本地包在 `packages/`，应用脚本在 `app/tool/`。`docs/` 是本仓库自己的文档，由 website 单向镜像。

## 构建、测试与开发命令

使用 Flutter 3.50.1（见 `app/.fvmrc`）。**测试、lint、格式和构建命令唯一真源是 [CONTRIBUTING.md「常用检查」](CONTRIBUTING.md#常用检查)**，本文不重复。

CI 会在 `v*` 标签上构建 Windows、MSIX 和 Android，并从 `master` 构建 Web；发布相关的敏感配置应保存在 GitHub Secrets 中。

## 工作流

集成分支是 `solana`。半年内不合并到 `master`，所有改动落在 `solana` 上，发布标签也从这里打。

- 一次改动一个主题，提交直接进 `solana`。需要独立审查的大改动，从 `solana` 开 `feat/…`、`fix/…` 分支，完成后合回；**一律用 Create a merge commit 合并，完整保留 PR 分支上的每一条提交**，禁用 Squash and merge 与 Rebase and merge（GitHub 仓库设置已关闭这两项）。
- 提交信息用简短前缀（`feat:`、`fix:`、`perf:` 等），一次只做一件事，通常不超过 5 个文件；超了先拆。
- 验证按改动面选最小充分集：先跑受影响文件/目录并确保通过，失败或风险扩大再扩。本地应用测试默认用 `cd app && dart run testrun`（增量缓存 + hottest；见 `.agents/skills/testrun`）；提包含 Dart 改动的 PR 前，相关测试和 [CONTRIBUTING.md「常用检查」](CONTRIBUTING.md#常用检查) 的本地 lint 必须通过；带插件的完整静态分析、全量测试、格式和架构守卫仍由 CI 执行。提交说明或 PR 正文写实际执行的命令与结果；没跑的写“未运行”及原因，允许写“交给 CI”。
- 本地运行的 `flutter analyze` 必须带 `--no-plugins`；`style_lints` 的自定义规则本地不走 analyzer 插件，改用 `cd app && dart run style_lints [路径...]` 跑（命令见 CONTRIBUTING「常用检查」）。CI 保持默认带插件的 `flutter analyze`。
- 这台开发机跑不动全量，默认不跑全量测试/编译，把重活推给 CI。
- 重构期间不动与主题无关的写死值、路径和默认文案；要改就单独开一条。
- 文档写在 `docs/`。website 只单向镜像它，**本仓库不写 `website/` 子模块**，也不提交它的指针变更。
- 不手改生成物：`app/build/`、`app/.dart_tool/`、各平台构建产物都不提交；改了输入就重新生成，别让生成结果进 diff。

## 外部 PR

- **接受外部 PR**，base 必须是 `solana`（`master` 冻结）。审查尺度与内部一致。
- 首次贡献者的 CI 需维护者批准才跑（fork 默认）；不要以放宽权限、加 secret 或 `pull_request_target` 换取运行。
- 合并前必须看过 diff 与 CI 结果；CI 绿不等于可以合。
- 不改写作者历史，不对对方分支 force push。
- 不接受含凭据、真实会话数据、设备序列号的内容；发现泄露先私密处理。

## Git 安全

- **开工前拉平基线**：`git fetch origin solana` 后同步到最新 `origin/solana`（能快进就 `git merge --ff-only`），不在落后分支上直接叠加任务。
- 拉平前先处理未提交改动：自己的改动先备份再快进；**他人的未提交改动不得丢弃、reset、stash 或覆盖**；拉不平就停下来问。
- 需要独立审查的改动，从最新 `origin/solana` 开隔离分支或 `git worktree`，在独立目录里做，不在主工作树直接改。
- 合并后清理：确认提交已合入、没有未保存或未推送的成果，再删本次创建的临时工作树与分支；不删含未合入改动的工作树，不删别人的分支。
- **只暂存明确路径**，不用 `git add .` / `git add -A`。
- **未经要求不 commit、不 push、不打 tag、不发布**。
- 不 force push `solana` 或 `master`，不重写共享历史。

## 代码风格与命名约定

遵循 `app/analysis_options.yaml` 和 `flutter_lints`。两空格缩进，多行 Dart 表达式保留尾逗号；类型 `PascalCase`、成员/变量 `camelCase`、文件 `snake_case.dart`，放在现有职责目录。格式命令见 CONTRIBUTING「常用检查」。

说明统一写在原始设计文档中。代码里确需解释时，只写单行 `// <说明> 见 docs/<原文档>.md$<编号>`；详见 `docs/architecture.md` 第 7 节。

## 测试规范

使用 `flutter_test`，Widget 测试放 `app/test/`，用清晰的描述性名称。修改行为时补充或更新测试，只跑受影响的测试文件或目录（`cd app && dart run testrun`；别的包用 `cd packages/<包> && dart run ../testrun/bin/testrun.dart`，见 CONTRIBUTING「常用检查」）。**本地禁止用 `flutter test` 逐文件跑（每次冷启动 30s）**，`flutter test` 只在 CI 用；**平时不跑静态分析，提包含 Dart 改动的 PR 时才跑本地 lint；本地不跑 `dart analyze`。****批量验证**：一次测试失败列出的多个错误，先读完根因、一起改完再跑一次，不“改一行跑一次”（互斥、需逐个确认的除外）。写测试与优化慢测试的要点见 `.agents/skills/testrun`；测试文件命名（widget 用 `_widget_test.dart`、单元用 `_test.dart`、混合要拆）由 `test_file_naming` lint 检查（见 `docs/architecture.md` §2.6）。优先覆盖用户可见流程和控制器/模型解析逻辑，项目不设覆盖率阈值。本地拦截规则统一放在 `.agents/hooks/rules.json`，由 `.agents/hooks/guard.mjs` 判断：DSH 插件（`.agents/plugins/oasx_dev`）、Codex（`.codex/hooks.json`）、Claude Code（`.claude/settings.json`）、opencode（`.opencode/plugin/oasx_guard.js`）都调用这同一份规则；`node --test .agents/hooks/guard.test.mjs` 验证规则。

## 存储门面

存储门面约束见 [docs/architecture.md §2.5](docs/architecture.md#25-依赖方向与守卫)「`store/` 门面」一节；改动 `store/` 后按 CONTRIBUTING「常用检查」的存储门面行验证。

## 平台验证

涉及平台通道、文件系统、窗口、输入法、后台行为的改动，要在对应平台实际运行；桌面跑通不等于 Android / Web 跑通。拿不到设备时按 [docs/testing/README.md](docs/testing/README.md) 记录“未运行”及原因，附当轮环境命令输出。

## 代码审查原则

以**不引入新 Bug、最小必要改动、保持代码简洁**为核心：

1. **防止回归**：查新增 Bug、竞态、泄漏、性能退化、兼容性，尤其共享层（`app/lib/service`、`app/lib/config`、`packages/`）对其他流程的影响。
2. **避免过度设计**：只重复实现、不必要的抽象/封装/防御才报；有更简单等效方案时指出，不误判必要的校验。
3. **控制范围**：不夹带无关重构、格式化、依赖升级或其他功能改动（必要的测试和文档除外）。
4. **实质价值**：无效代码、重复逻辑、无意义拆分、无有效断言的测试要报；不以行数或提交数论贡献。
5. **有据**：只报本次改动引入的实质问题，给出位置、触发条件和影响，优先给最小修复。

### 过度防御也是缺陷（写代码时就按这个判）

判断只有一条：**这个分支挡住的事情，真的会发生吗。**

- 只对能说出触发条件的失败加防御；说不出就删。
- 类型、单点入口或调用顺序能保证的，不加运行时校验、兜底重试、多层状态机。
- 错误处理只有两种出口：可恢复的给出可执行结果，不可恢复的明确失败；不静默吞、不无限重试、不为“更安全”锁死功能。
- 安全边界（权限、资源收尾、外部输入校验）该严就严，但要留恢复路径，拒绝后用户要走得回来。
- 新增的状态标记、门禁、握手要写清谁置位、谁清除、清不掉会怎样；写不清别加。

### 先做最短能跑通的

- 需求没写的防护不加：多层重试、兜底回退、冗余校验、层层判空、功能开关。
- 不为自己造流程：冻结清单、签名台账、状态快照、验收报告，除非用户要求。
- 不建 v1/v2/final 并行目录；直接改原文件，历史交给 git。
- 出问题先读真实输出定位根因，不靠加重试掩盖；批量改完明显问题再重跑（见「测试规范」），通过后多跑几次看稳定。
- 本节与硬规则冲突时以硬规则为准（Git 安全、平台验证、生成物）。

## Commit 与 Pull Request 规范

提交信息用简短前缀格式（`feat:`、`fix:`、`perf:` 等），发布/标签提交用简短说明，例如 `fix: handle websocket reconnect`。每个提交只做一件事。

PR 的 base 是 `solana`，正文按 `.github/PULL_REQUEST_TEMPLATE.md` 四段写，用表格记录实际验证。UI 截图或录屏只作为 PR 附件，不提交到仓库；注明平台和依赖变化。

## 工程文档与技能

- `CONTRIBUTING.md`：外部贡献者的入口（接受外部 PR、分支与验证要求、CI 行为）。
- `docs/architecture.md`：代码地图、约定与验证矩阵。重构期间只承诺这些；目录结构以代码为准。
- `docs/changelog.md`：版本记录，发版时取该版本正文作 Release 正文。
- `docs/testing/`：人工验证记录，一份一个平台；没验的也写。
- `.agents/skills/pr`：开 PR 的步骤与正文要求。
- `.agents/skills/review`：审查工序（先加载规则、再独立读码、最后对账）。
- `.agents/rules/rule.md`：早期 Flutter 通用规则（英文）；冲突时以本文件和 `docs/architecture.md` 为准。路由用 `auto_route`，状态管理用 Riverpod。
- **新增业务域时，设计文档单列一章「代码质量管理体系」**：只写本域关注的测试边界、集成测试、组件测试和平台人工验证，以及本域特有的守卫规则。**不写命令**（唯一真源是 CONTRIBUTING「常用检查」），不写 CI 挂载段或全量检查清单。
- `docs/openspec/`：`specs/` 是已归档的能力规范（长期真相），`changes/` 是进行中的变更（`proposal.md` / `specs/` / `design.md` / `tasks.md`）。用 `/openspec-propose`、`/openspec-apply-change`、`/openspec-archive-change`；`openspec list` 看进行中的变更。openspec 技能由 CLI 生成在 `.agents/skills/openspec-*` 与 `.codebuddy/skills/`，**不要手改**，升级后跑 `openspec update`。

## 安全与配置提示

不要提交 API 密钥、签名密码、证书或 CI Token；凭据用本地配置或 GitHub Secrets。改 `app/pubspec.yaml`、签名文件和发布脚本时仔细检查。
