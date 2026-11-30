# OASX 架构与代码地图

> 给要改这个仓库的人（或 AI）：§0 看全局，§1 找目录，§2 看分层，§4 按「要改什么」找入口，§5 查文档。
> **代码是事实来源**；本文与源码冲突时以源码为准，发现过时请直接改这里。
> 重构进行中（2026-11 起）：分层与目录都可能调整，动结构时先改本文对应一节，再改代码。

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
| `app/lib/views/` | 页面与路由 | `routes.dart` | 26 个文件 |
| `app/lib/controller/` | GetX 控制器、业务状态 | `ctrl_nav.dart`、各 `*_controller.dart` | 9 个文件 |
| `app/lib/service/` | 主题/语言/窗口/脚本/WebSocket | `service/` 下 5 个文件 | 单例，由 `main.dart` 初始化 |
| `app/lib/api/` | HTTP 客户端与模型 | `api_client.dart`、`api_interceptor.dart` | Dio 封装，带缓存 |
| `app/lib/model/` | 数据模型与存储 key | `storage_key.dart` | 3 个文件 |
| `app/lib/config/` | 常量、主题、i18n | `constants.dart`、`translation/` | i18n 是手写映射，不是 arb |
| `app/lib/component/` | 复用组件（日志、缓存） | `log/`、`dio_http_cache/` | 不反向依赖 `views/` |
| `app/lib/utils/` | 平台判断、YAML、日志、版本检查 | `platform_utils.dart` | 不依赖业务层 |
| `app/lib/controller/args/` | JSON fixture | `args_controller` 的数据源 | 被测试与 UI 共用 |
| `app/test/` | Widget 与单元测试 | `server_controller_test.dart` 等 | 5 个文件 |
| `app/third_party/code_editor/` | vendored 编辑器 | — | 81 条 info 告警的来源 |
| `app/tool/` | 构建/发布脚本 | `release_windows.py` | |
| `script/` | 发布说明提取 | `extract_changelog.py` | 读 `docs/changelog.md` |
| `docs/` | 工程文档 | 见 §5 | website 单向镜像 |
| `.agents/skills/` | 流程技能 | `pr`、`review`、`audit`、`bug`、`vuln-check` | |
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

## 5. 文档索引

| 位置 | 什么时候读 |
|---|---|
| `docs/architecture.md` | 本文，全局入口 |
| `docs/changelog.md` | 查某个版本改了什么、验证到哪一步 |
| `docs/testing/` | 真机/平台验证记录，改前先看有没有已知未覆盖项 |
| `contracts/`（待建） | 行为合同：改对应代码前读，改完用同一份合同验 |
| `AGENTS.md` | 硬规则：分支、提交粒度、红线 |
| `.agents/skills/review/references/` | 审查时的契约门禁、红线、验证映射 |
| `.agents/rules/rule.md` | 早期引入的 Flutter 通用规则，只作参考；与本仓库约定冲突时以 `AGENTS.md` 为准 |

## 6. 验证

按 `AGENTS.md` 的验证矩阵选最小充分集；当前基线是：

- `flutter analyze --no-fatal-infos` → 0 error / 0 warning / 81 info（全部在 `app/third_party/code_editor`）
- `flutter test` → 17 通过 / 1 失败（`app/test/widget_test.dart` 是模板遗留的计数器测试，未修）

引用基线时必须说明这一点，不能把「其余通过」写成「测试通过」。