# 参与贡献

欢迎提交 Issue 和 Pull Request。这个仓库接受外部 PR，但有几条必须遵守的约定。

## 提交问题

- 说明 App 版本、平台（Android / iOS / Linux / macOS / Web / Windows）和复现步骤。
- 界面问题附截图或录屏；提交前遮盖个人信息、真实对话和设备序列号。
- **不要在 Issue 或 PR 里贴 API Key、Token、证书或登录态。** 安全问题请先只描述影响范围，并请求私下沟通渠道。

## 开发环境

使用 **Flutter 3.50.1**（Dart 3.14.x，见 `app/.fvmrc`）。准备环境：

```bash
cd app
flutter pub get
```

日常按「常用检查」只跑受影响的测试；提包含 Dart 改动的 PR 前，相关测试和本地 lint 都必须通过。完整静态分析、全量测试和格式检查由 CI 执行。

桌面运行用 `flutter run -d windows`（或 `-d linux` / `-d macos`），Web 先用 `dart run tool/prepare_web_storage.dart` 准备存储资源，再运行 `flutter run -d chrome`。

## 从 fork 到 PR

1. Fork 本仓库并从 `solana` 开分支。**base 是 `solana`，不是 `master`**——`master` 半年内冻结，指向它的 PR 会被请回来重开。
2. 分支名用 `feat/…` 或 `fix/…`，例如 `fix/websocket-reconnect`。
3. 提交信息用 `type(scope): 摘要`，例如 `fix: handle websocket reconnect`。一个提交只做一件事。
4. 只暂存明确路径，不用 `git add .` / `git add -A`。
5. 在 `app/` 下跑 `dart format lib test`，再跑第 4 节的检查。
6. 按 `.github/PULL_REQUEST_TEMPLATE.md` 写 PR 正文，四段都要填，验证用表格记录实际结果。
7. 合并一律用 **Create a merge commit**，保留分支上的每一条提交与作者信息；仓库已禁用 Squash and merge 与 Rebase and merge，不要用压提交代替按第 3 条拆分提交。

## 修改范围

- **一个 PR 解决一个可以单独审阅的问题。** 不夹带无关重命名、格式化、依赖升级或其他功能改动。
- 修 bug 时说明原来的行为、触发条件和改后的行为。
- 行为改动要补测试；只改文字或布局时给出截图即可。
- 不手改生成物（`app/build/`、`app/.dart_tool/`、平台构建产物）；改输入后重新生成。
- 代码风格遵循 `app/analysis_options.yaml` 和 `flutter_lints`：两空格缩进、多行表达式保留尾逗号、类型 `PascalCase`、成员 `camelCase`、文件名 `snake_case.dart`。项目用 GetX、120 列行宽、手写模型——`.agents/rules/rule.md` 里要求 `go_router`、`json_serializable`、80 列的部分不适用于本仓库。

## 常用检查

**本仓库所有测试、lint、格式和构建命令以本表为唯一真源**；`AGENTS.md`、`docs/architecture.md`、各设计文档、review 映射和 CI 说明只引用这里，不再另写一份命令。

按改动面选最小充分集，并在 PR 里写实际执行的命令和结果。**本地只跑受影响的测试文件/目录；提包含 Dart 改动的 PR 前，相关测试与表中两项本地 lint 必须通过**。一次测试失败列出的多个错误先全部读完、一起改完再重跑，不要改一行就跑一次。全量测试和格式检查由 CI 执行。本地应用测试默认用仓库自己的 `testrun`（增量缓存 + hottest 常驻 worker，用法与写测试注意事项见 `.agents/skills/testrun/SKILL.md`）：

| 改动面 | 本地命令 |
|---|---|
| Flutter 应用代码 | `cd app && dart run testrun`（只跑改动的、缓存未绿的测试文件；`--dry-run` 可先看会跑哪些；全量用 `dart run testrun --no-cache`） |
| 改动 `ui/`/`state/` 目录或 import 规则 | 同上；需要单独确认守卫时用 `cd app && dart run testrun`（testrun 按改动文件选中守卫；它不按路径过滤） |
| 改动存储门面 | `cd app && dart run tool/check_store_boundary.dart && dart run testrun` |
| 样式插件 | `cd packages/style_lints && dart pub get && dart run ../testrun/bin/testrun.dart` |
| 静态 lint（提 Dart PR 前） | 在受影响的 Flutter 工程目录运行 `flutter analyze --no-plugins`；不使用 `dart analyze` |
| 样式守卫（自定义 lint，提 Dart PR 前） | `cd app && dart run style_lints [路径...]`（默认扫 `lib` 和 `test`；热单查约 9.5s、热全量约 24s，首次约 53s） |
| 只改文档 / 截图 | 不需要跑测试，说明即可 |
| 仓库资产提交历史 | 根目录运行 `python app/tool/check_repo_asset_history.py --base origin/solana --head HEAD`，省略 `--base` 可审计完整可达历史 |
| 应用脚本（`app/tool/`） | 改动涉及的命令直接跑一次 |
| 桌面构建 | `cd app && flutter build windows`（另 macos / linux） |
| 移动构建 | `cd app && flutter build apk --release`（iOS 需 macOS） |
| Web 构建 | `cd app && dart run tool/prepare_web_storage.dart && flutter build web --base-href="/OASX/"` |

跳过、中止、未运行都写清楚原因，不能记成“通过”。

本地运行的 `flutter analyze` 一律带 `--no-plugins`（只跑原生 lint 与类型检查）；`style_lints` 的自定义规则本地不走 analyzer 插件，统一用 `dart run style_lints` 执行。`app/analysis_options.yaml` 的 `plugins.style_lints.diagnostics` 保留为规则开关与严重度配置（CLI 会读取），不要让本地 `flutter analyze` 加载插件；CI 仍跑默认的 `flutter analyze --no-fatal-infos`（加载插件）。

## CI 说明

- PR 的 CI 只跑 `app/**`、`packages/**` 和 CI 配置改动涉及的部分；纯文档 PR 跳过 Flutter 检查，合并进 `solana` 后跑全量。
- CI 的 `analyze` job 保持默认 `flutter analyze --no-fatal-infos`（带 `style_lints` 插件）；本地加速的 `--no-plugins` + `dart run style_lints` 只用于本地。
- **首次贡献者的 CI 需要维护者批准才开始**（GitHub 对 fork 的默认行为），请耐心等待。
- `CI OK` 汇总改动范围判定、格式、结构守卫、lint、静态分析和测试；只有它成功才说明本次检查通过。

## 许可与第三方内容

- 提交即表示同意以本仓库的许可证（见 `LICENSE`）发布你的贡献。
- 移植第三方代码或素材时，说明项目、版本或提交、源文件与许可证，并保留必要的署名与修改说明。
- 新增依赖前先说明理由；能不加就不加。