# OASX 架构与代码地图

> 给要改这个仓库的人（或 AI）：§0 看全局，§1 找目录，§2 看分层，§4 按「要改什么」找入口，§5 查文档。
> **代码是事实来源**；本文与源码冲突时以源码为准，发现过时请直接改这里。
> 重构进行中（2026-11 起）：分层与目录都可能调整，动结构时先改本文对应一节，再改代码。
> **2026-12-05**：`app/lib` 已清空重建，旧实现移入 `app/lib-bak/`（随仓库同步，仅作参考）；`app/third_party/code_editor` 迁到仓库根 `packages/code_editor`。下文 §0–§4 描述的是**旧实现**，新实现落地后逐节替换。

## 0. 一页全貌

```text
┌──────────────────── Flutter 应用（Android / iOS / Windows / Linux / macOS / Web）────────────────────┐
│                                                                                                   │
│  views/（GetPage）──GetX──▶ controller/ ──▶ service/ ──▶ api/（Dio + 缓存拦截）                  │
│        │                        │                 │                                               │
│        │                        │                 └─ websocket_service（日志/事件推送）           │
│        └─ component/ 复用 UI    └─ model/ 数据模型 + GetStorage 持久化                            │
│                                                                                                   │
└──────────────────────────────────────────┬────────────────────────────────────────────────────────┘
                                           │ HTTP / WebSocket
                              OAS 服务端（本机进程、远程地址或 SSH）
```

技术栈：

| 层 | 选型 | 说明 |
|---|---|---|
| UI | Flutter 3.50.1（Dart 3.14）+ GetX 4 | 响应式布局用 `responsive_builder`，未用 codegen |
| 状态 | GetX Controller + Binding | 依赖注入与生命周期由 `Get.put` / `Get.find` 管 |
| 持久化 | `GetStorage` | key 集中在 `model/const/storage_key.dart` |
| 网络 | Dio + 自带 `dio_http_cache` | 缓存实现是 vendored 的 `component/dio_http_cache` |
| 实时 | `web_socket_channel` | 日志与运行状态推送 |
| 桌面 | `window_manager` | 仅桌面平台初始化 |
| 本地库 | `sqflite` + `path_provider` | 移动/桌面差异需显式判断 |

四条主线：

| 主线 | 一句话 | 入口 |
|---|---|---|
| 登录 | 填地址与凭据 → 校验收不到服务就退回去 | `controller/login/login_controller.dart` |
| 服务器 | 管理服务端连接；Windows 上还可托管 OAS 进程 | `controller/server/server_controller.dart`、`server_runtime.dart` |
| 参数 | 读取/编辑运行参数，fixture 在 `controller/args/*.json` | `controller/args/args_controller.dart` |
| 日志与设置 | WS 推送日志；主题、语言、窗口状态持久化 | `service/websocket_service.dart`、`service/theme_service.dart` |

## 1. 仓库地图

| 路径 | 是什么 | 关键入口 | 备注 |
|---|---|---|---|
| `app/` | Flutter 工程 | `lib/main.dart` | 本仓库主体 |
| `app/lib/` | 新实现，当前只有空的 `main.dart` | `main.dart` | 2026-12-05 起清空重建 |
| `app/lib-bak/` | 旧实现备份：`views/` `controller/` `service/` `api/` `model/` `config/` `component/` `utils/` | 旧 `main.dart` | 随仓库同步；不参与分析；迁移完成后删除 |
| `packages/code_editor/` | vendored 编辑器（原 `app/third_party/`） | — | 路径依赖 `../packages/code_editor` |
| `app/test/` | Widget 与单元测试 | `server_controller_test.dart` 等 | 5 个文件；仍 import 旧路径，待随新实现重建 |
| `app/tool/` | 构建/发布脚本 | `release_windows.py` | |
| `script/` | 发布说明提取 | `extract_changelog.py` | 读 `docs/changelog.md` |
| `docs/` | 文档本体 | `architecture.md`、`changelog.md`、`release.md`、`roadmap.md`、`testing/`、`research/`、`openspec/` | 归属见 §5，全部随仓库入库 |
| `.agents/skills/` | 流程技能 | `pr`、`review`、`audit`、`bug`、`vuln-check`；`openspec-*` 由 CLI 生成 | openspec 生成的技能不要手改，升级后跑 `openspec update` |
| `openspec` | OpenSpec CLI 入口 | 相对软链接，指向 `docs/openspec/` | 在仓库根运行 `openspec list` 查看进行中的变更 |
| `.agents/rules/` | 早期引入的 Flutter 通用规则 | `rule.md` | 英文通用建议，与 `AGENTS.md` 冲突时以 `AGENTS.md` 为准 |
| `.github/workflows/` | CI 与发布 | `ci.yml`、`release-*.yml` | 发布按 `v*` 标签触发 |

## 2. 分层与依赖方向

依赖只能单向：

```
views/  →  controller/  →  service/ | api/  →  model/
   └──▶ component/（只依赖 Flutter 与 get）        └──▶ utils/（不依赖业务）
```

- 路由唯一真源是 `views/routes.dart`：`/login`（initial）、`/main`、`/settings`、`/server`。新增页面必须同时加路由与 Binding。
- 依赖注入写在 `GetPage.binding` 里；页面内不要再 `Get.put` 同一类型，否则出现两个实例。
- `views/server/server_view.dart` 用 `library server;` + `part` 引入它的控制器；`part` 文件不能被单独 import。

## 3. 状态与持久化

- 控制器生命周期由 GetX 管理，`onInit` / `onClose` 要成对释放流与监听。
- 异步回调不得复活已销毁的控制器（切服务器、退出登录时尤其明显）。
- 持久化只走 `GetStorage`，key 统一在 `storage_key.dart`；不要在业务代码里散写字符串 key。

## 4. 改哪儿：任务导航

| 要改什么 | 先读 | 主要文件 | 检查 |
|---|---|---|---|
| 新增页面 | §2 | `views/routes.dart`、对应 `views/<x>/` | `flutter analyze --no-fatal-infos`，手工启动到该页 |
| 登录与凭据 | `controller/login/` | `login_controller.dart`、`api_client.dart`、`storage_key.dart` | 聚焦 `flutter test test/login*`（无则人工） |
| 服务器进程 | `controller/server/` | `server_controller.dart`、`server_runtime.dart` | Windows 上实跑；其他平台确认不受影响 |
| 参数配置 | `controller/args/` | `args_controller.dart`、`controller/args/*.json` | 改 fixture 后跑对应测试，验字段解析 |
| 日志与 WS | `service/websocket_service.dart` | `component/log/` | 连上服务看推送与重连 |
| 主题/语言 | `config/translation/` | `theme_service.dart`、`locale_service.dart`、`i18n*.dart` | 两套语言各切一次；文案改动手工对照 |
| 窗口行为 | `service/window_service.dart` | `model/window_state.dart` | 桌面实跑，Web/移动端不可受影响 |
| 版本检查/更新 | `utils/check_version.dart` | `api/update_info_model.dart` | 构造一次假响应走通分支 |
| CI | `.github/workflows/ci.yml` | 触发分支 `solana` | 本地无法完整验证，写「交给 CI」 |
| 发布 | `.github/workflows/release-*.yml` | 标签 `v*` | 本地无法完整验证，写「未运行」 |

## 5. 文档目录与归属

```text
docs/
├─ architecture.md              当前代码地图、文档索引和验证命令
├─ changelog.md                  按版本记录改动，发版时取对应版本正文
├─ testing/                     人工平台验证记录，写法见该目录的 README.md
├─ research/                    调研与复盘，随仓库入库
└─ openspec/                    OpenSpec 文件本体，随仓库入库
   ├─ config.yaml               OpenSpec 项目配置
   ├─ 规划/
   │  ├─ 开发方式.md             从准备、提案到实施、验证、归档的流程
   │  ├─ 功能结构树.md           界面功能目标
   │  ├─ 基建结构树.md           工程建设目标
   │  ├─ capability-清单.md     能力拆分和技术方案优先项
   │  └─ 目标目录结构.md         代码目录的目标形态
   ├─ specs/                    当前生效的能力要求与验收场景
   └─ changes/
      ├─ <change-id>/           单次变更的理由、规范差异、设计、任务
      └─ archive/               已完成变更的历史
```

| 位置 | 什么时候读 |
|---|---|
| `docs/testing/` | 查哪个提交在哪个设备或平台验过、做了什么、哪些没验和原因 |
| `docs/research/` | 查临时调研，例如 dsh-Go 的 Logo 做法和 OAS Android 架构；正式结论按内容归入本文或相应规范 |
| `docs/openspec/规划/` | 从《开发方式》了解一项改动怎么走，从能力清单和目标目录查功能归属 |
| `docs/openspec/specs/` | 查能力当前应有的行为和可通过或失败的验收场景 |
| `docs/openspec/changes/` | 查某次变更为什么做、怎么做、做到哪；已经完成的去 `archive/` 查 |
| `AGENTS.md` | 硬规则：分支、提交粒度、红线 |
| `CONTRIBUTING.md` | 外部贡献者入口、环境准备和常用命令 |
| `.agents/skills/review/references/` | 审查时的契约门禁、红线、验证映射 |
| `.agents/rules/rule.md` | 早期引入的 Flutter 通用规则，只作参考；与本仓库约定冲突时以 `AGENTS.md` 为准 |
| `.github/workflows/` | CI 和发布规则的实际配置 |

OpenSpec 的进行中变更一般包含 `proposal.md`、`specs/<capability>/spec.md`、`design.md` 和 `tasks.md`。规范差异随变更维护，归档时合并到 `specs/<capability>/spec.md`，整份变更移入 `changes/archive/`。修改已归档的能力时，从主规范起一个新的变更。变更 ID 用英文动词短语，能力 ID 用英文名词短语，统一用连字符分词。

其他文档按需补齐。首次正式发版前补 `docs/release.md`，记录构建号、签名、渠道、产物校验和回滚。相同缺陷第二次复发时再用 `docs/contracts/` 固化复现、边界和回归测试。有外部用户前补 `docs/guide/`。只对一次提交有用的说明可先放 PR 正文。

## 6. 验证

按 `AGENTS.md` 的验证矩阵选最小充分集。**基线待重建**：2026-12-05 清空 `app/lib` 之后，`app/test/` 仍 import 旧路径，分析与测试都会失败，重建完成前不要引用任何通过数。

重建前的最后一次记录（仅作对照，不可当现状）：

- `flutter analyze --no-fatal-infos` → 0 error / 0 warning / 81 info（全部来自 `app/third_party/code_editor`，现已迁到 `packages/code_editor`，不再进入 app 包的分析范围）
- `flutter test` → 17 通过 / 1 失败（`app/test/widget_test.dart` 是模板遗留的计数器测试，未修）

引用基线时必须说明口径，不能把「其余通过」写成「测试通过」。
