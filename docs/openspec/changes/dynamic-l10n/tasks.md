# Tasks

## 1. 翻译表与查找语义

- [x] 1.1 建立 `app/lib/l10n/translation_map.dart`：`TranslationMap` 持有 `Map<locale, Map<String,String>>`，key 含 `context::` 前缀。
- [x] 1.2 实现 `lookup(key, locale, context)`：先按 locale 选表（精确 → 相似语言 → fallbackLocale），再按复合 key → 裸 key → key 本身的链查找。
- [x] 1.3 实现 `merge(locale, entries)`：新增 key 与覆盖已有 value，支持 OTA 增量更新。
- [x] 1.4 实现 `convertCnToUsMap()` 英文兜底：未译文的 key 下划线转空格、首字母大写。
- [x] 1.5 在门面实现 context 校验：正则 `[A-Za-z0-9_]+`、大小写敏感、非法输入抛 `ArgumentError`。
- [x] 1.6 编写查找链单元测试：复合命中、裸 key 优先、无 context、key 兜底、相似语言与 fallback 回退、新增/覆盖更新、context 合法性与大小写敏感。
- [x] 1.7 建立 `app/lib/l10n/base_messages.dart`：把 `l10n.dart` 现有的 8 条主题文案迁成按语言分组的基础表，`TranslationMap` 初始化时装入。
- [x] 1.8 编写 `app/test/l10n/base_key_parity_test.dart`：断言所有支持语言的 key 集合完全一致，缺一个或多一个都失败；覆盖"只加一种语言"反例。

## 2. 门面与链式调用

- [x] 2.1 建立 `app/lib/l10n/l10n.dart`：以 String 扩展暴露 `'key'.tr(context)`，context 为可选位置参数；提供无 BuildContext 的全局入口 `appL10n`，保留原 `ThemeL10n` getter 与 `AppLocale`。
- [x] 2.2 门面内部转调 `TranslationMap.lookup`，业务代码只 import 门面；l10n 就绪门闩 `ui/skeleton/gate/l10n_gate.dart` 是导入 provider 的唯一例外，由架构守卫登记。
- [x] 2.3 编写门面测试：链式调用、无 context 调用、无 BuildContext 全局调用。

## 3. 持久化与存储边界

- [x] 3.1 `LocaleController.loadFromDisk()` 用 `ref.read(blobStoreProvider).read('i18n/{locale}.json')` 读缓存并合并进 `TranslationMap`，捕获 `BlobMissing` 当无缓存。
- [x] 3.2 `syncFromOas()` 收到 payload 后用 `BlobStore.writeFolder('i18n', {...})` 整目录原子提交（map 的 key 是相对 `i18n/` 的文件名）；写全量快照，避免只推单语言时抹掉别的语言文件。
- [x] 3.3 不修改 `StoragePaths`、不新增 store 业务路径 API；业务键与 JSON 格式留在 l10n。
- [x] 3.4 运行 `dart run tool/check_store_boundary.dart` 与 `flutter test test/arch`，确认 l10n 只走 store 门面、业务键不混入 store。

## 4. l10n 就绪门闩与 OAS 同步

> 本节的门闩是 l10n 自己的就绪门闩（`L10nGate` / `l10nReadyProvider`），不是启动落点判定；启动落点归 [`root-gate`](../root-gate/design.md)，本文不重复定义。

- [x] 4.1 建立 `connection_probe.dart`：`OasConnectionProbe` 契约 `Future<bool> isReachable()` + `FakeConnectionProbe`（默认可达，测试可注入不可达）。
- [x] 4.2 建立 `oas_translation_source.dart`：`OasTranslationSource` 契约暴露 `Stream<OasTranslationPayload>`；`FakeOasTranslationSource` 用夹具延迟异步推送按语言分组的词条，不接 OAS 后端。
- [x] 4.3 实现 `syncFromOas()`：连接探针放行后订阅数据源，每条 payload 走内存合并 + 原子写盘 + revision notify。
- [x] 4.4 在 `app.dart` 的 `StorageGate` 内挂 `L10nGate`：先 `loadFromDisk()` 用缓存出首帧，再后台判 OAS 可达并 `syncFromOas()` 双向同步，网络不阻塞首帧。
- [x] 4.5 保证不可达时只用缓存、不报错、不阻塞；夹具异步数据到达时当场生效；订阅/写盘异常被收口，不影响应用。
- [x] 4.6 编写启动链路测试：有缓存/无缓存 × 可达/不可达四种组合，含夹具延迟推送与"下发词当场生效"。

## 5. 语言状态与 UI 刷新

- [x] 5.1 建立 `LocaleController`（Riverpod `Notifier`）持有当前 `Locale` 与 `fallbackLocale`。
- [x] 5.2 `setLocale()` 切换后 notify 依赖方精准重建（经 `l10nRevisionProvider` / locale state），不使用整树 `reassemble()`；业务 widget 按需 watch revision。
- [x] 5.3 语言偏好持久化：状态放 `state/locale_mode_state.dart`，三选一 `LocaleMode`，用 `persist` + `kv` 持久化；缺省或非法值回退 `system`。
- [x] 5.4 编写语言切换刷新测试，验证门面立即读新语言且 revision 变化。

## 5.5 语言偏好设置（跟随系统 / 中文 / 英文）

- [x] 5.5.1 建立 `state/locale_mode_state.dart`：`LocaleMode { system, chinese, english }` + `LocaleModeController`，`persist` + `kv` 存储，暴露 `restored` future；业务键归 l10n 域，不混入通用 store。
- [x] 5.5.2 `LocaleController` 用 `ref.listen(localeModeProvider, ...)` 感知偏好变化并切语言；`_localeForMode(mode)` 把 `system` 映射到平台 locale、`chinese`/`english` 映射到对应 Locale。
- [x] 5.5.3 l10n 就绪门闩 `l10nReadyProvider` 先 `await` 偏好恢复，再按偏好定语言，然后 `loadFromDisk()`，保证首帧不闪切。
- [x] 5.5.4 `ui/settings/settings_view.dart` 加「语言」三选一入口，只写 `localeModeProvider`，不 import l10n 内部；subtitle 显示当前选择。
- [x] 5.5.5 编写 `test/l10n/locale_mode_test.dart`：三选一映射、持久化恢复、门闩等恢复、运行时切换立即生效、非法值/缺省回退；架构守卫确认设置页未 import l10n 内部。

## 6. 写入健壮性

- [x] 6.1 写盘只调用 `BlobStore.writeFolder`，代码中没有裸 `File.writeAsString`；由 `test/arch` 守卫检查。
- [x] 6.2 运行 `dart format lib test`、`flutter analyze --no-fatal-infos`、`flutter test`，全绿后进入质量门禁。

## 7. 平台验证

- [ ] 7.1 Windows 验证 l10n 就绪门闩读缓存、语言切换、OAS 同步（可达与不可达）流程。未运行：本轮只做桌面单元测试，未打包 Windows 应用。
- [ ] 7.2 Web 验证 BlobStore 路径差异下的 `i18n/` 读写与语言切换。未运行：无浏览器验证环境。
- [ ] 7.3 Android 验证 OTA 同步涉及网络与文件系统的流程。未运行：无设备和模拟器。
- [ ] 7.4 上述未运行项不写成通过；后续实测记录补进 `docs/testing/`。

## 8. 代码质量管理体系落地

对应 `design.md` 第七章，规则全部机器可跑：

- [x] 8.1 在 `app/test/arch/l10n_boundary_test.dart` 加门面 import 守卫：非 `l10n/` 文件只能 import `l10n.dart`，l10n 就绪门闩 `ui/skeleton/gate/l10n_gate.dart` 登记为例外。
- [x] 8.2 同一守卫断言 `app/lib/l10n/` 不依赖 GetX、不走 Flutter 本地化体系、不直接引用 `store/` 内部实现。
- [x] 8.3 原子写入检查：扫描 `app/lib/l10n/`，出现 `File(`、`File.writeAsString` 或 `supportRoot` 即失败。
- [x] 8.4 context 守卫测试：非法字符（`::`、空格、`-`、空串）抛 `ArgumentError`；`Dialog` 与 `dialog` 不同。
- [x] 8.5 复用现有 `.github/workflows/ci.yml`：新增测试随 `flutter test` 与 `test/arch` 自动纳入，无需改路径过滤或新建 job；`ci-ok` 仍汇总为单一 `CI OK`。
- [x] 8.6 基础表对齐测试随现有 `flutter test` 在 CI 运行，新增内置词条漏语言会红灯。
- [x] 8.7 本域无生成物，不建 `--check` 脚本；若夹具 JSON 日后变成外部真源，再补 `--check` 与 `git diff --exit-code`。

## 9. 硬编码中文 lint（WARNING 阻断）

- [x] 9.1 在 `packages/style_lints` 实现 `no_hardcoded_chinese` 规则：检查 `lib/` 字符串字面量与插值文本中的中文（含中文标点），跳过 `lib/l10n/`、测试、生成物、`packages/`；单测覆盖字面量、插值、原始字符串、中文注释、译文表与路径豁免
- [x] 9.2 在 `packages/style_lints/lib/main.dart` 注册规则，`app/analysis_options.yaml` 以 WARNING 启用；存量未清零前 `flutter analyze --no-fatal-infos` 会被中文文案告警阻断
- [x] 9.3 存量迁移：`app/lib` 的 606 行中文文案（42 个 ui 文件 507 行、17 个非 ui 文件 99 行）迁入 `base_messages` 中英词条并改用 `'key'.tr()`；内部日志与异常改英文技术文本；主题包内置中英元数据经 `AppLocale.text` 读 `base_messages`；第三方许可文本转英文
- [x] 9.4 存量清零并恢复 `flutter analyze --no-fatal-infos` 全绿；`app/test/arch/l10n_boundary_test.dart` 守卫 `analysis_options.yaml` 挂载规则且规则级别为 WARNING，`packages/style_lints` 单测覆盖字面量、插值与路径豁免

## 验证记录（本机，2026-12-15）

| 命令 | 结果 |
| --- | --- |
| `cd app && dart format lib test` | 通过，152 个文件无待格式化改动 |
| `cd app && flutter analyze --no-fatal-infos` | 退出码 0；9 条 info 全为既存文件，l10n / state 新增文件无告警 |
| `cd app && flutter test` | 297 tests passed（含新增 5 条语言偏好测试与 1 条语言取值守卫） |
| `cd app && flutter test test/arch` | 17 tests passed |
| `cd app && dart run tool/check_store_boundary.dart` | 退出码 0，无违规 |

## 验证记录（硬编码清零，2026-12-22）

| 命令 | 结果 |
| --- | --- |
| `cd app && flutter analyze --no-fatal-infos` | 退出码 0；error / warning / info 均为 0，`no_hardcoded_chinese` 告警清零 |
| `cd app && flutter test` | 557 tests passed |
| `cd app && flutter test test/arch/l10n_boundary_test.dart` | 含新增挂载守卫，通过 |
| `cd packages/style_lints && dart test test/no_hardcoded_chinese_test.dart test/no_hardcoded_chinese_path_test.dart` | 通过 |

`app/lib` 除 `lib/l10n/` 译文表外已无中文字符串字面量；后续新增按 `no_hardcoded_chinese` WARNING 阻断。

页面骨架测试 `test/page_skeleton_test.dart` 只验 UI 骨架，用 `l10nReadyProvider.overrideWith((ref) async {})` 短路 OTA 缓存门闩；OTA 链路本身由 `test/l10n/startup_sync_test.dart` 覆盖。

## 交付边界

本任务列表只覆盖 `docs/openspec/changes/dynamic-l10n/specs/dynamic-l10n/spec.md` 中 `dynamic-l10n` 能力的 ADDED Requirements。task 1–8 中未勾选的仅剩 7.1–7.4（平台验证）；其余完成后可按 `openspec archive` 归档并同步主 specs。
