# OASX 验证映射
先读当前 [CONTRIBUTING.md](../../../../CONTRIBUTING.md) 的「常用检查」（**测试/lint/格式/构建命令的唯一真源**）、[docs/architecture.md](../../../../docs/architecture.md) 的验证说明、[AGENTS.md](../../../../AGENTS.md) 与 `.github/workflows/`；本表仅选择方法，漂移依仓库真源并记报告。

## 禁止虚构
只记实跑命令、退出码、SHA 与关键输出；不将应通过写成已通过。缺设备/依赖/平台时写「未运行」及原因。

## 改动面 → 验证类别
本地只跑最小充分集，命令按 CONTRIBUTING「常用检查」选；本地应用测试默认用 `cd app && dart run testrun`（见 `.agents/skills/testrun`）。全量 `flutter test`、`flutter analyze --no-fatal-infos --no-plugins`、`dart run style_lints` 与全量格式检查由 CI 执行（`.github/workflows/ci.yml` 的 `analyze` / `test` job，`ci-ok` 汇总）。审查时核对当前 head 的 CI 结果，不把 CI 已跑的检查在本地重跑一遍。

| 改动面 | 至少核对 |
|---|---|
| `app/lib` 页面/状态/服务 | 聚焦受影响测试；`flutter analyze` 交给 CI |
| `app/lib/state` 持久化/解析与 fixture | 聚焦测试 + 手算一组输入/输出对照 fixture 字段 |
| 路由/Skeleton 装配（`ui/skeleton/router/`、`app.dart`） | 聚焦 `test/page_skeleton*_widget_test.dart` 与 `test/arch`；路由装配无单测时至少手工启动一次 |
| `app/lib/themes/`、`ui/themes/`、`l10n/`、`platform/` | 聚焦测试 + 对应平台运行一次 |
| `app/pubspec.yaml`、`packages/` | 依赖解析 + 至少一个平台构建（analyze 交给 CI） |
| 平台目录 `app/android`/`ios`/`windows`/`web` | 对应平台构建；真机结论不能由桌面替代 |
| `.github/workflows/` | 静态复核：触发分支、路径过滤、权限、动作版本、fail-open |
| `.agents/skills/` | frontmatter 可加载、相对引用存在、无写死的过期路径 |
| 纯 Markdown / 本技能 | 检查链接与命令是否仍存在，不跑 Flutter |

## 选择算法
依次：diff 列行为/所有权/公共契约/用户可见面 → 各找最近已有回归 → 核 CI 是否真的调用它 → 先最小聚焦，再依失败/风险扩大 → 平台敏感补真实运行（桌面绿不足）→ 报告分静态证明/自动回归/人工演练/未执行。

## 不可信来源执行门
外部 patch 或 fork 的 head 可能执行改过的脚本与构建配置。默认静态；须用户明确许可后才运行，且隔离工作树、不带凭据。

## 反假绿检查
### 坏基线
回归须在未修实现上失败；优先隔离树反向 patch、最小故障注入。不改坏共享树、不破坏性回滚。

### 独立 oracle
oracle 不以实现同 helper 算期望值、不复制实现或同源自比；不恒真、不只验字符串存在；字段白名单直比真实响应。

### 真实路径
按设计 import 真实源码或干净构建产物，走真实注册/调用/销毁路径；mock 仅替不可控外部边界；读写隔离临时目录、恢复环境。

### CI 挂载
脚本存在不证明被保护：须 workflow 实际引用、路径过滤不误跳、上游失败时 fail-closed、最新 head 的检查非空且对应当前 SHA。

## 报告记录模板
| 命令/核验 | 类型 | SHA | 结果 | 说明 |
|---|---|---|---|---|
| `...` | static / regression / manual | `...` | exit / pass / fail / blocked | 失败归因、环境、覆盖的不变量 |

静态确定的阻断机制直接报告，不藏成「建议补跑测试」；测试用来证明影响与修复。