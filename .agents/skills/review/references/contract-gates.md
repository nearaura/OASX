# OASX 契约门禁
真源：`app/lib/views/routes.dart`（路由与 Binding）、`app/lib/controller/`（状态所有权）、`app/lib/service/` 与 `app/lib/api/`（外部边界）、`app/lib/controller/args/*.json`（fixture）、`app/analysis_options.yaml`。本文件仅列检查顺序，不存日期化常量；契约变更缺兼容策略/迁移/验证默认阻断。

## 门 1｜分层依赖方向
`views → controller → service/api → model`。`component/` 只依赖 Flutter 与 `get`，不得反向引用 `views/`；`utils/` 不依赖业务层；`config/` 可被任何层读，但不得从 `config/` 调 `controller/`。
阻断：为图方便从 `model` 或 `utils` 反向 import `controller`；把页面状态塞进 `service`。

## 门 2｜路由与 Binding
新页面必须同时出现在 `routes.dart` 的 `GetPage` 与对应 Binding 中；`initial` 路由与登录态守卫保持一致。
阻断：只加页面不加路由；页面里自建 controller 而 Binding 里已经 `Get.put` 同一个类型（重复实例）。

## 门 3｜`library` / `part` 组织
当前 `views/server/server_view.dart` 声明 `library server;` 并用 `part` 引入 `controller/server/server_controller.dart`。
阻断：新增 `part of` 却没在 library 文件里登记 `part`；把 `part` 文件当成可独立 import 的库。

## 门 4｜状态所有权（GetX）
`Get.find<T>()` 之前必须保证 `T` 已 `Get.put`（Binding 或 `main.dart` 初始化）；`onInit` / `onClose` 成对释放流订阅与资源。
阻断：异步回调复活已关闭的 controller；同一类型被 put 两次。

## 门 5｜fixture 与解析一致
`app/lib/controller/args/*.json` 被解析与测试共用；改字段必须同步 fixture、解析代码与测试断言。
阻断：只改解析不改 fixture；测试断言只验「不为空」而不验字段值。

## 门 6｜平台差异
`window_manager` 只在桌面启用；`sqflite` / 移动端 API 不得在 Web 无条件调用；Web 入口在 `app/web/`。
阻断：桌面专属调用没有平台判断，导致 Web 构建期或运行期崩溃。

## 门 7｜生成物与发布面
`app/build/`、`app/.dart_tool/` 不提交；发布由 `v*` 标签触发 `.github/workflows/release-*.yml`。
阻断：手改构建产物；在功能 PR 里改发布工作流的触发条件却不说明。

## 门禁自修改的证明义务
实现与保护 gate 同改须列：旧 gate 对坏实现的结果、新 gate 扩大/收窄的精确集合，并用独立 oracle 证明未开后门；脚本存在、CI 绿都不足以证明保护仍在。