# Proposal

## Why

OAS 后端会在运行时下发字符串，其中一部分看起来是显示文案（value），实际是查表用的 key；同一个 key 在不同上下文中还要对应不同翻译。当前 `app/lib/` 重建后只剩一个写死 theme 文案的极简 l10n（`app/lib/l10n/l10n.dart`），没有动态下发、没有持久化、没有语言切换。旧实现 `app/lib-bak/` 用 GetX `Translations` 自建过一条 OTA 链路，但只写盘不合并内存、下发词要下次启动才生效，且依赖整个 GetX。

需要的能力：不发版新增 key、更新已有 key 的 value、启动前读本地 JSON 合并进 Map、context + key 复合匹配并回退默认、保持 `'key'.tr` 链式调用。编译期静态方案（`gen-l10n` / `slang` codegen）无法运行时增删词条；第三方动态库各有绑定或成熟度问题。因此抽离 GetX 翻译逻辑、移植到 Riverpod 自建是合理路径。完整调研与技术依据见 `design.md`。

## What Changes

- 建立 `app/lib/l10n/` 自包含翻译域：门面 + 内置基础表 + 翻译表 + locale provider，业务代码只 import 门面。
- 内置基础表要求所有支持语言的 key 集合完全一致，用专门的对齐测试阻断"只做中文、别的语言没做"；OTA 运行时增量不受此约束。
- 采用复合 key `context::key` 做精确匹配，未命中回退裸 key，再回退 key 本身。保留 `'key'.tr(context)` 链式写法。
- 建立启动同步链路：l10n 就绪门闩先读本地 OTA JSON 合并进内存并用缓存出首帧，再经可替换的连接判断契约探测 OAS，可达则通过 WebSocket 消息订阅异步接收翻译并同时更新内存与文件。当前用假连接探针 + 夹具异步推送，不接 OAS 后端；后续换真实实现不动门面与翻译表。
- 约束 context 为只含字母、数字、下划线的大小写敏感字符串，非法输入明确抛错；不采用枚举。
- OTA 翻译按语言经 `blobStoreProvider` 持久化到逻辑路径 `i18n/{locale}.json`（物理在 `supportRoot()/blobs/i18n/`），走存储系统自带的 `writeAtomic` / `writeFolder` 原子写入，不在业务层重复实现临时文件 + rename。
- 语言切换与 OTA 合并后用 Riverpod 精准 notify 刷新依赖方，不采用 GetX 的整树 `reassemble()`。
- 语言偏好做「跟随系统 / 简体中文 / English」三选一，状态放 `state/locale_mode_state.dart` 并用 `persist` + `kv` 持久化；l10n 就绪门闩等偏好恢复后再定语言，避免首帧闪切；设置页只改偏好状态，由 `LocaleController` 监听切换。
- 在 `design.md` 单列「代码质量管理体系」一章：检查命令、lint/守卫规则、CI 挂载与验证矩阵，按 `AGENTS.md` 的新约定执行。
- 不引入 GetX 或第三方翻译库；`app/lib/l10n/host_text.dart` 保持独立不改动。

## Capabilities

### New Capabilities

- `dynamic-l10n`：定义运行时可下发的翻译表、context + key 复合匹配与回退、启动缓存与 OAS 同步、按语言持久化、链式调用与精准刷新的行为。

### Modified Capabilities

- 无。本次为新增能力，不修改已有归档规范。

## Impact

影响 `app/lib/l10n/`（新增实现文件）、`app/lib/state/locale_mode_state.dart`（新增语言偏好状态）、`app/lib/ui/settings/settings_view.dart`（新增语言设置入口）、`app/lib/app.dart` 的 l10n 就绪门闩装配、`app/test/l10n/` 与 `app/test/arch/`（新增测试守卫）。`package:oasx/store/store.dart` 不需要新增业务路径 API：复用已有 `blobStoreProvider` 的字节存储与原子写入。按存储门面约束，业务键与 JSON 格式归 l10n 功能域，store 只提供通用能力。不改动 `pubspec.yaml` 依赖，不引入 GetX。该变更只建立规范与任务，不直接写实现代码。完整设计依据与候选库对比见 `design.md`。
