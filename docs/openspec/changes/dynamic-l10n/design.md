# Design

## Context

OAS 后端会在运行时下发字符串，其中一部分看起来是给用户看的文案（value），实际上是查表用的 key。客户端因此需要：不发版新增 key、更新已有 key 的 value、启动前读 JSON 合并 Map、context + key 复合匹配（两者精确匹配才用该翻译，否则回退默认）、保持 `'key'.tr` 链式调用。

编译期静态方案（`gen-l10n` / `slang` codegen）无法运行时增删词条。GetX 生态没有现成 OTA 封装库，smart_localization 太早期，其余库绑第三方平台或不支持运行时下发。结论是抽离 GetX 翻译逻辑、移植到 Riverpod 自建。调研的技术依据（老方案源码位置、内存实测、候选库对比）完整保留在本文第一至三章。

### 必须澄清的认知

- ARB 的 `context` 字段不是所需：ARB 里 `@//key.context/` 只是给译者看的元数据，生成代码靠不同方法名（不同 key）区分语境。
- ARB 的 `select` 也不是：select 是"根据参数值选择分支"的运行时条件选择，不等于"context 与 key 共同匹配、不匹配则回退"。
- 本需求不是"根据上下文决定值"：不是传入 context 由它决定用哪个翻译，而是 context 和 key 一起构成查找标识，两者都匹配才命中，否则回退默认。
- 结论：ARB 原生给不了复合匹配语义，必须在自建查找层实现。

## Goals

- 运行时可增删词条、可更新 value，不发版生效。
- context + key 复合匹配，未命中按默认 → key 本身回退。
- 启动用本地缓存出首帧，网络可用时同步最新，全程不阻塞。
- 保持 `'key'.tr(context)` 链式调用，业务代码无感。
- 翻译层独立于 GetX 与 Flutter 本地化体系。

## Non-Goals

- 不引入 GetX 或 smart_localization 等第三方翻译库。
- 不用 `localizationsDelegates` / `Localizations.of` 接 Flutter 官方体系。
- 不实现 ICU plural/select（本需求明确排除；`trPlural` 只判 `i == 1`，不够用）。
- 不改 `app/lib/l10n/host_text.dart`（宿主文本选择，独立工具）。
- 不复制原生路径常量到业务层，不把业务键混进通用存储层。

## 一、老方案（GetX）的底层实现

GetX 版本：项目锁 `get: ^4.6.6`，pub cache 实际解析为 4.7.3。以下源码位置基于 4.7.3。

### 1. 数据结构：全局单例 + 可变 Map

`get_utils/src/extensions/internacionalization.dart:5-11`：

```dart
class _IntlHost {
  Locale? locale;
  Locale? fallbackLocale;
  Map<String, Map<String, String>> translations = {};
}
```

`Get` 是全局单例，这张表挂在它上面（`LocalesIntl` extension，同文件 `:23-53`）。`Translations` 抽象类本身只有一个 getter（`get_navigation/src/root/internacionalization.dart:9-11`）：

```dart
abstract class Translations {
  Map<String, Map<String, String>> get keys;
}
```

`GetMaterialApp` 在 `initState` 里调用 `Get.addTranslations(translations!.keys)` 把表灌进去（`get_material_app.dart:218-222`）。**`keys` 是 getter 而非 final 字段，这是动态更新的关键**：它可以返回一张可变 Map，后端下发新词条后往里 `addAll`，下一次 `.tr` 就能读到。

### 2. 读取：String 扩展，同步查表

`Trans` extension（`internacionalization.dart:55-145`）给 `String` 加了 `.tr`、`.trArgs`、`.trParams`、`.trPlural` 等。`.tr` 的查找链（`:81-115`）：

1. 精确 `languageCode_countryCode`（如 `zh_CN`）命中；
2. 去掉国家码的相似语言（如 `zh`）命中；
3. `fallbackLocale` 命中（先精确后语言码）；
4. 都没有 → **原样返回 key 本身**。

第 4 条正是"以为是 value 其实是 key"能成立的原因：一条没译文的下发字符串会被原样显示，不会变成空串或报错。

参数替换是朴素的字符串操作：`.trArgs` 用正则替换 `%s`（`:117-125`），`.trParams` 替换 `@key`（`:131-139`），`.trPlural` 只在 `i == 1` 时选另一个 key（`:127-129`）。没有 ICU plural/select。

### 3. 切换语言：普通字段 + 整树 reassemble

`extension_navigation.dart:1040-1060`：

```dart
Future<void> updateLocale(Locale l) async {
  Get.locale = l;
  await forceAppUpdate();
}
Future<void> forceAppUpdate() async {
  await engine.performReassemble();
}
```

`locale` 是普通字段，不是 Rx，Obx 不参与。语言切换走 Flutter 的 `reassemble()` 把整棵树推倒重建，代价是全局重建、重建期间触摸失效。它没有用 InheritedWidget 依赖通知，所以才需要这种暴力手段。本方案用 Riverpod 精准 notify 替代。

### 4. 不接 Flutter 本地化体系

GetX 翻译不走 `localizationsDelegates` / `Localizations.of`，与 `intl` 的 DateFormat / NumberFormat、Material 自带 widget 的 tooltip 无关。它纯粹是"字符串 → 字符串"的查表工具。本方案延续这一点。

### 5. 老 OASX 的 OTA 链路

- `config/translation/i18n.dart:11`：`Messages extends Translations`，`I18n.log_out = 'Log out'`（`i18n_content.dart:5`）即 key 是英文文案本身，中文表 `i18n_cn.dart:6` 里 `I18n.log_out → '退出登录'`。`convertCnToUsMap()`（`:26-34`）把没译文的 key 下划线转空格、首字母大写当英文兜底。
- `controller/ctrl_nav.dart:19-24`：`onInit` 先 `putChineseTranslate()` 上传整个中文 map，再 `GET /home/additional_translate` 拉 `{"zh-CN":{...},"en-US":{...}}`（`api/api_client.dart:181-189`）。
- `service/locale_service.dart:77-103`：`saveAdditionalTranslate()` 把两份写进 `getApplicationCacheDirectory()/i18n/{lang}.json`；下次启动 `onInit → loadMessage → translateUpdate()`（`:54-75`）读回文件合并进内存 map。
- 语言切换 `switchLanguage()` 写 GetStorage + `Get.updateLocale()`，`fallbackLocale = zh_CN`（`:28-47`），`GetMaterialApp` 用 `translations/locale/fallbackLocale` 接入（`main.dart:48-50`）。

**已知坑**：`saveAdditionalTranslate()` 只写盘，没有当场合并进内存，后端下发的词要下次启动才生效。本方案在同步时同时更新内存与文件修复此问题。

## 二、自己维护 Map 的代价

### 内存：不是问题

老表实测规模：

| 文件 | 行数 | 大小 |
| --- | --- | --- |
| `i18n_cn.dart` | 1157 | 57 KB |
| `i18n_content.dart` | 236 | 13 KB |
| `i18n_us.dart` | 173 | 11 KB |
| `i18n.dart` | 96 | 3 KB |

编译后是常量池里一张 `HashMap<String, String>`，几百到千余条 entry。几门语言叠加的运行时占用是几百 KB 量级，现代移动设备完全无感。`static const` map 会进 Dart snapshot，带来的是安装包体积（几十 KB），不是运行时内存爆满。

### 真正的代价

- **工程维护（最大）**：key 即英文文案，重命名一个 key 等于改所有引用点；多语言表必须逐条对齐，漏一条就走兜底。
- **动态更新的时机**：自建 Map 要自己决定"何时替换整表、何时增量合并"，以及合并后如何通知 UI。GetX 用整树 reassemble，代价粗暴但简单。
- **并发**：Flutter 单 UI isolate 下，直接 mutate 全局 map 的实际风险很低；但若拉取在 isolate 或后台线程，需要显式切回 UI isolate 再改。
- **查表性能**：O(1) HashMap，String hash 有一次性开销，可忽略。
- **无的类型安全**：key 拼错不会编译报错，只会静默走兜底显示原文。这是 key/value 二义性方案共有的取舍。

## 三、候选库对比与结论

| 方案 | 版本/状态 | 与本需求的匹配 | 主要问题 |
| --- | --- | --- | --- |
| GetX `Translations`（老方案） | 4.7.3，稳定 | key/value 二义性 + 动态 map 天然契合；已有 OTA 链路 | 依赖整个 GetX；整树 reassemble；无版本/缓存管理；update 不即时生效 |
| `smart_localization`（笔记里选过） | 0.0.3，2026-03 | `translate(text,{id})` = 拿 id 查表、查不到返回传入文本，语义契合；`TranslationBackend` 可对接 OAS 后端 | 极早期；内部写死 SharedPreferences；按语言拉全量；冷启动首帧靠兜底 |
| StringCast | 活跃 | lookup 链 `release→base→bundle→defaultValue→key` 覆盖二义性；缓存 + 后台更新 + widget 自动重建，OTA 最完整 | 绑定其 portal/release 格式与 projectId/sdkKey，非 backend-agnostic |
| `network_localization` | 0.2.0 | 远程拉取 + 版本 + 缓存 + asset 兜底，全量包模型 | 需按它的 JSON 结构与 API 走 |
| `easy_localization` + network loader | 老牌 + loader 0.0.8 | 四级 fallback（缓存→网络→过期缓存→asset） | 整包按 locale 下载，偏翻译平台模型；维护一般 |
| `slang` | 活跃 4.x | 编译期类型安全，`t['动态key']` 可查 | 核心是 codegen，不擅长运行时下发，基本排除 |

用户笔记（`90-journal/daily/2026-11-06.md:14-21`）里选 `smart_localization` 的理由是 **backend-agnostic**（对接 OAS 自有后端，不绑第三方平台）。该硬约束让 StringCast 出局；剩余两条路是把老 OASX 链路移植到 Riverpod，或用 `smart_localization` 的 `TranslationBackend` 接 `/home/additional_translate`。**最终结论：自建，抽离 GetX 翻译逻辑移植到 Riverpod。**

## 四、已定决策

### 1. 复合 key：`"context::key"`

context 和 key 用 `::` 拼成一个复合 key，存进扁平 Map，不建二维结构。例如上下文 `dialog` 下的 `save` 写作 `dialog::save`，默认（无上下文）的 `save` 就是裸 key。

JSON 下发形态（按语言分文件）：

```json
{
  "save": "保存",
  "dialog::save": "确认保存",
  "toolbar::save": "存盘"
}
```

### 2. 调用形态：`'save'.tr('dialog')`

`tr` 接一个**可选位置参数**作为 context，无上下文时仍写 `'save'.tr()`。保持链式、输入简洁，不引入命名参数或 builder。

### 3. 查找链（复合匹配 + 回退）

在选中的语言表内按顺序查：

1. 传了 context → 查 `context::key`，命中即返回上下文译文；
2. **`context::key` 未命中（或调用时根本没传 context）→ 只要裸 `key` 存在，就先用这个裸 `key` 的默认译文**。不论是否传了 context，也不论表里是否有其他 context 下的同名条目，裸 `key` 优先于继续找别的、也优先于兜底；
3. 裸 `key` 也不存在 → 返回 `key` 本身（兜底，承接"看起来是 value 其实是 key"的语义）。

语言维度（精确 locale → 相似语言 → fallbackLocale）与复合 key 维度是两层：先按 locale 选表，再在表内按上面的链查。

### 4. 启动与同步链路

**启动落点由 [`root-gate`](../root-gate/design.md) 判定，本文不重复定义**：根门在启动壳显示期间按三件本地事实决定进引导、登录还是首页，l10n 不参与那次判定，也不自己发明门闩顺序。

l10n 只负责两件事，且都不阻塞根门：

1. 首帧前读本地缓存：若 BlobStore 逻辑路径 `i18n/{locale}.json` 存在，读回并合并进内存 Map，用缓存文案出界面（不卡在网络上）。缓存缺失就用内置表，不报错。
2. 连接判断走**假探针**（stub），后续换真实 OAS 可达性判断。探针放行时通过 **OAS WebSocket 消息订阅**异步接收 OTA 翻译（当前用夹具模拟），收到数据做**双向同步**——同时更新内存 Map 和本地 JSON 文件。探针不放行时只用本地缓存，不报错、不阻塞。

这一步修掉老方案"只写盘不合并、下发词下次启动才生效"的坑：远端拉取后当场合并进内存并触发一次刷新。

### 5. 持久化位置与原子写入

写入走存储门面的 `blobStoreProvider`（`store.dart:28`），逻辑路径 `i18n/{locale}.json`（如 `i18n/zh-CN.json`、`i18n/en-US.json`）。物理落点是 `StoragePaths.supportRoot()/blobs/i18n/{locale}.json`——`blobs/` 是 BlobStore 的根（`store/common/storage_paths.dart:14`、`blob_store_io.dart:22`），因此 `i18n/` 实际在 `blobs/` 内，**不再与 `db/`、`blobs/` 平级**。这是为了让写盘复用存储系统的原子能力，取代早先"在 supportRoot 下新建同级 i18n/ 目录"的设想。

原子性由存储系统提供，l10n 不再自己写临时文件 + rename：

- `BlobStore.writeAtomic`（`blob_store.dart:32-33`）：原生实现 `blob_store_io.dart:51-64` 写临时文件、`flush: true`、`rename` 提交，失败清临时文件；Web 实现 `blob_store_web.dart:43-44` 走 OPFS `createWritable`/IndexedDB 事务（`:178-183`、`:385-391`）。
- 每次订阅推送用 `BlobStore.writeFolder('i18n', {相对文件名: bytes})` 做目录级原子提交（`blob_store.dart:35-37`、`blob_store_io.dart:67-99`）；写入的是合并后的全量快照，map 的 key 相对 `i18n/`（如 `zh-CN.json`），避免只推单语言时抹掉别的语言文件，也避免多文件写一半。
- 读用 `BlobStore.read`，不存在抛 `BlobMissing`（`blob_store.dart:29-30`）；l10n 捕获它当"无缓存"，不把存储内部异常暴露给业务。

边界：业务键、JSON 格式、locale 文件名由 l10n 定义；store 只提供通用字节存储与原子写入。按存储门面约束，l10n 只 import `package:oasx/store/store.dart`，不直接引用 `blob_store_io.dart` 等内部文件。

### 6. UI 刷新

语言切换和 OTA 合并后，用 Riverpod 精准 notify 依赖方重建，不再用 GetX 的 `performReassemble()` 整树重建。缓存文案在启动时就可用，不依赖网络。

UI 层统一 `ref.watch(l10nRevisionProvider)`（经 `l10n.dart` 门面暴露）驱动重建：菜单 provider 随 revision 现算译文，路由 `routeMeta` 只存词条 key、由骨架 `_MainFrame` 按当前译文现算标题；静态或顶层字段不得缓存 `.tr()` 结果。

## 五、抽离 GetX 翻译层的结构

GetX 翻译的核心与它的路由/状态管理完全解耦，可独立抽出一个纯 Dart 模块。

### 要抽的东西

- `Trans` extension 的查找链 —— 来自 `get_utils/src/extensions/internacionalization.dart:55-145`；
- `_IntlHost` 的三个状态（locale / fallbackLocale / translations map）—— 同文件 `:5-11`；
- `appendTranslations` 的增量合并逻辑 —— 同文件 `:44-52`。

`GetMaterialApp` 的注入部分改成启动时 provider 初始化即可，不需要复制。

### 目标结构（文件树）

```
app/lib/l10n/
├── l10n.dart                 # 门面：暴露 'key'.tr(context) 扩展与 appL10n，隐藏实现
├── base_messages.dart        # 内置基础翻译表：各语言 key 集合必须一致
├── translation_map.dart      # 翻译表：持有 map，实现复合 key 查找链与合并
├── locale_provider.dart      # Riverpod provider：locale + OTA 加载/同步，挂在 l10n 就绪门闩
├── oas_translation_source.dart # OAS 数据源契约 + 假夹具（WebSocket 订阅语义）
├── connection_probe.dart     # OAS 连接判断契约 + 假探针（后续换真实实现）
└── host_text.dart            # 宿主文本选择（已存在，保持独立）

app/lib/state/
└── locale_mode_state.dart    # 语言偏好（system/zh/en）三选一，persist + kv 持久化

app/lib/ui/settings/
└── settings_view.dart        # 设置页：语言偏好三选一入口（改偏好状态，不 import l10n 内部）
```

语言偏好状态放在 `state/` 而不是 `l10n/`：它是跨页共享的用户设置，与主题模式（`settings_state.dart`）同类；`l10n/` 只放翻译机制本身。设置页只写 `localeModeProvider`，由 `LocaleController` 监听偏好变化并切换，因此设置页不需要 import `l10n/locale_provider.dart`，门面 import 守卫不放宽。

### 类与职责

- `BaseMessages`：内置基础翻译表，按 locale 提供 `Map<String, String>`，key 已含 `context::` 前缀。**所有支持语言的 key 集合必须完全一致**，这是"本地做基础翻译时要一起翻译"的落地处；OTA 增量不在这里。
- `TranslationMap`：持有 `Map<locale, Map<String,String>>`，先装 `BaseMessages`，再叠加 OTA 词条；`key` 已含 `context::` 前缀；`lookup(key, locale, context)` 实现第四节的三步查找链；`merge(locale, entries)` 增量合并；`convertCnToUsMap()` 英文兜底。纯数据，无 Flutter 依赖。
- `LocaleController`（Riverpod `Notifier`）：持有当前 `Locale` 与 `fallbackLocale`；`setLocale()` 切换并 notify；`loadFromDisk()` 读 BlobStore 的 `i18n/` 缓存、`syncFromOas()` 订阅数据源并写回内存 + 文件。挂在 l10n 就绪门闩后执行。
- `OasTranslationSource`：数据源契约，暴露 `Stream<OasTranslationPayload>`（按语言分组的词条），模拟消息订阅。当前实现 `FakeOasTranslationSource` 用夹具延迟异步推送，不接 OAS 后端；后续替换为 WebSocket 实现时只换 provider 的绑定。
- `OasConnectionProbe`：连接判断契约，`Future<bool> isReachable()`。当前实现 `FakeConnectionProbe` 恒返回 `true`（或测试注入值），后续换真实探测。
- `LocaleModeController`（Riverpod `Notifier`，在 `state/locale_mode_state.dart`）：持有 `LocaleMode { system, chinese, english }` 三选一偏好，用 `persist` + `kv` 持久化（键归 l10n 业务域）。`build()` 通过 `persist` 的 `PersistResult.future` 暴露恢复完成信号，供 l10n 就绪门闩等待；缺省或非法值回退 `system`。`select(mode)` 修改偏好。
- `L10n` 门面：通过 String 扩展提供 `'save'.tr('dialog')`，内部先校验 context 合法性再转调 `TranslationMap.lookup`；无 BuildContext 处提供 `appL10n`。

### 耦合接口（谁调谁）

- `String.tr(context)` → context 合法性校验 → `TranslationMap.lookup(key, locale, context)`：把 context 拼成 `context::key` 查表；
- 设置页 `localeModeProvider.notifier.select(mode)` → 偏好写入 kv → `LocaleController` 通过 `ref.listen(localeModeProvider, ...)` 感知 → `setLocale(_localeForMode(mode))` → `L10nBinding.install` + revision bump → 依赖方精准重建；
- l10n 就绪门闩 `l10nReadyProvider` → 先 `await localeModeController.restored`（偏好从 kv 恢复完成）→ `setLocale(_localeForMode(偏好))` → 再 `loadFromDisk()`，确保首帧就是用户选的语言，不闪切；
- `LocaleController.setLocale()` → notify → 依赖它的 widget 精准重建（替代整树 reassemble）；
- l10n 就绪门闩 → `LocaleController.loadFromDisk()` → `BlobStore.read('i18n/{locale}.json')` → `TranslationMap.merge()` → 用缓存文案出首帧；
- l10n 就绪门闩 → `OasConnectionProbe.isReachable()` → `LocaleController.syncFromOas()` 订阅 `OasTranslationSource.translations` → 每条 payload 走 `TranslationMap.merge()` + `BlobStore.writeAtomic`/`writeFolder` + notify 刷新。

### 文件依赖

- `l10n.dart` 只依赖 `translation_map.dart`，不反向依赖 provider，避免循环；
- `locale_provider.dart` 依赖 `translation_map.dart`（查表）、`oas_translation_source.dart`、`connection_probe.dart`、`state/locale_mode_state.dart`（读偏好）与 `package:oasx/store/store.dart`（`blobStoreProvider` 读写，按存储门面约束走），由 l10n 就绪门闩 `ui/skeleton/gate/l10n_gate.dart` 读取；
- `state/locale_mode_state.dart` 依赖 `package:oasx/store/store.dart`（`jsonSqlStorageProvider` + `persist`）与 Flutter SDK，不 import `l10n/` 任何文件，避免与翻译域循环；
- `ui/settings/settings_view.dart` 只 import `state/locale_mode_state.dart` 写偏好，不 import `l10n/locale_provider.dart`，门面守卫不放宽；
- `oas_translation_source.dart` / `connection_probe.dart` 只依赖 Dart SDK；
- `translation_map.dart` 依赖 `base_messages.dart`（内置表）与 Dart SDK、`dart:ui` 的 `Locale`；
- 业务代码只 import `l10n.dart`，不直接引用内部实现。

## 六、本轮确认的实施决策

原「尚需实施时确认的四个细节」已拍板如下：

1. **OAS 拉翻译的接口形态**：不用老的 `/home/additional_translate` REST，改用新的 OAS WebSocket 消息订阅机制（类似消息订阅）。当前**不接 OAS 后端**，先做夹具：`FakeOasTranslationSource` 异步推送一份 OTA payload，证明"订阅 → 合并内存 → 写盘 → 刷新"链路能跑通。真实 WS 实现后续替换 provider 绑定，不改门面和 TranslationMap。
2. **连接判断**：先做假的 `FakeConnectionProbe`，恒返回可达（测试中可注入不可达），真实探测后面再说。门闩只依赖 `isReachable()` 契约，不直接依赖任何网络实现。
3. **context 约束**：必须是字符串，只允许字母、数字与下划线 `[A-Za-z0-9_]+`，不得含 `:`、`::`、空格、`-` 或其他符号；大小写敏感，`Dialog` 与 `dialog` 是两个不同 context。不做枚举。非法 context 属调用方错误，门面在拼 key 前明确抛 `ArgumentError`，不静默走兜底。
4. **写入原子性**：走存储系统的 `BlobStore.writeAtomic` / `writeFolder`，不在 l10n 里自己写临时文件 + rename；物理路径随 BlobStore 根改到 `supportRoot()/blobs/i18n/{locale}.json`，详见第四节第 5 小节。
5. **语言偏好**：三选一「跟随系统 / 简体中文 / English」，状态放 `state/locale_mode_state.dart`，走 `persist` + `kv` 持久化（与主题模式同类）。启动默认跟随系统（不做"默认强制中文"），偏好恢复后再按选择定语言，避免闪切。持久化复用现有 kv 机制，不为语言单开存储。

## 七、代码质量管理体系

按 `AGENTS.md`「工程文档与技能」的约定，本域单列本章，规则以机器可跑的命令和守卫落地，不靠人工记。参照 dsh-Go 的做法：生成物配 `--check`、架构约束写成测试守卫、契约写成 gate 清单、CI 强制汇总。

### 检查命令（执行前必跑）

```
cd app && dart format lib test
cd app && flutter analyze
cd app && flutter test
cd app && dart run tool/check_store_boundary.dart
cd app && flutter test test/arch
```

本域没有生成物（`gen-l10n` 已排除），因此**不需要**生成物 `--check` 脚本；夹具 JSON 若日后改成外部真源，再补 `--check` 并挂 CI 的 `git diff --exit-code`。

### lint / 守卫规则

- **基础翻译全语言对齐**：`flutter test test/l10n/base_key_parity_test.dart` 比较 `BaseMessages` 中所有 locale 的 key 集合，缺一个、多一个都失败。新增内置词条必须同时补齐所有语言，不允许只做中文。OTA 下发是运行时增量，不受此约束（未命中走回退）。该测试随现有 `flutter test` 在 CI 自动运行。
- **禁止硬编码中文文案（WARNING 阻断）**：`packages/style_lints` 的 `no_hardcoded_chinese` 规则经 `app/analysis_options.yaml` 启用。它只扫描 `app/lib/` 的字符串字面量与插值文本（注释不算），跳过 `lib/l10n/` 译文源表、`test/`、生成物与 `packages/`；命中中文文案报 WARNING，`flutter analyze --no-fatal-infos` 会因此失败。存量 606 行中文文案迁入 `base_messages` 中英词条并改用 `'key'.tr()` 前，analyze 保持阻断；不得靠降级或放宽规则绕过。内部日志与异常属技术文本，改英文；确需保留中文时用行内 `// ignore: no_hardcoded_chinese` 并写理由。规则单测在 `packages/style_lints/test/no_hardcoded_chinese_test.dart`，随 `style_lints` 的 `dart test` 在 CI 运行。
- **context 合法性**：门面层用 `[A-Za-z0-9_]+` 校验，单测覆盖空串、`::`、`-`、空格、大小写差异；非法输入必须抛 `ArgumentError`。
- **当前语言取值守卫**：`lib/` 禁止 `Localizations.localeOf`，统一用 `AppLocale.languageCode` / `AppLocale.isEnglish`。本应用未接 Flutter 本地化体系，`localeOf(context)` 恒为默认 `en_US`，会让主题包名、主题内标签等在中文界面显示英文；`test/arch/l10n_boundary_test.dart` 扫描阻断。
- **禁止缓存译文快照（WARNING 阻断）**：`packages/style_lints` 的 `no_cached_translation` 规则禁 `.tr()` 出现在 `static final`、`static const` 或顶层 `final`/`const` 初始化式中（豁免 `lib/l10n/`、测试、生成物、Riverpod Provider 声明及按固定语言取词的 `AppLocale.text`），避免像 `routeMeta` 那样把随界面变化的译文固化成快照；`flutter analyze --no-fatal-infos` 阻断，规则单测随 `style_lints` 的 `dart test` 在 CI 运行。
- **Provider 订阅刷新信号**：`test/arch/l10n_boundary_test.dart` 提取每个 `= Provider...` 的构造体，含 `.tr()` 时必须同时订阅 `l10nRevisionProvider`，防止菜单 provider 缓存旧语言列表；随 `flutter test test/arch` 在 CI 运行。
- **语言名按自身语言显示（autonym）**：语言选择器里的语言名是固有名称，不是界面文案，不得用 `'key'.tr()` 按当前界面语言翻译（否则英文界面会把中文项显示成 `Simplified Chinese`）。中文项用 `AppLocale.text('zh', 'settingsLanguageChinese')` 固定取中文，英文项固定 `English`；只有「跟随系统」这类行为描述走 `.tr()`。`test/ui/settings/language_settings_test.dart` 在英文界面下断言中文项仍显示「简体中文」且不含 `Simplified Chinese`。
- **跨语言切换端到端测试**：`test/ui/skeleton/language_switch_test.dart` 从中文界面走真实语言偏好切换，断言主菜单、子菜单和顶部标题栏同步变为英文；任何一环（revision 无人订阅、provider 未失效、标题存快照）断掉都会红灯，随全量 `flutter test` 在 CI 运行。
- **门面 import 守卫**：在 `test/arch/` 加测试，扫描 `app/lib/` 中除 `l10n/` 外的文件，禁止直接 import `translation_map.dart` / `locale_provider.dart` / `oas_translation_source.dart` / `connection_probe.dart`，只能 import `l10n.dart`。`ui/skeleton/gate/l10n_gate.dart` 是登记在守卫里的唯一例外：它是 l10n 就绪门闩，必须读 `l10nReadyProvider`。页面骨架测试用 `l10nReadyProvider.overrideWith((ref) async {})` 短路该门闩，OTA 链路另由 `test/l10n/` 覆盖。
- **依赖边界守卫**：同一守卫测试断言 `app/lib/l10n/` 不 import GetX、不走 `localizationsDelegates` / `Localizations.of`，也不直接引用 `store/` 内部文件（只能走 `package:oasx/store/store.dart`）。
- **原子写入 gate**：code review 检查 `syncFromOas()` 的落盘只调用 `BlobStore.writeAtomic` / `writeFolder`，不允许出现裸 `File.writeAsString`；改动 gate 本身时必须证明没放宽约束。
- **夹具契约**：`FakeOasTranslationSource` 的 payload 必须与真实 WS 契约同形（按语言分组的 `Map<String, Map<String, String>>`），fixture 改动要有测试证明异步链路仍生效。

### CI 挂载方式

仓库已有 `.github/workflows/ci.yml`，本域复用它，不新建 workflow：

- 路径过滤已存在：`changes` job 的 `app` 过滤器覆盖 `app/**`（`ci.yml:44-47`），`app/lib/l10n/`、`app/test/` 的改动自动触发 `analyze` 与 `test`，无需新增过滤规则。push 到 `solana` 跑全量。
- 检查已挂好：`analyze` job 已跑 `dart format --set-exit-if-changed`、`check_store_boundary.dart`、`flutter test test/arch`、`flutter analyze`（`ci.yml:70-93`）；`test` job 跑全量 `flutter test`（`:95-114`）。新增的 l10n 测试随 `flutter test` 自动纳入。
- 汇总门已存在：`ci-ok` job 用 `needs` 聚合 `changes`/`analyze`/`test`，任一必需 job 失败整体红（`ci.yml:116-136`）。本域不新增 job，只在上述命令里加测试和守卫。
- PR 正文按 `.github/PULL_REQUEST_TEMPLATE.md` 写实际执行的命令与结果；跳过写「未运行 + 原因」，不许写成通过。平台验证记录写进 `docs/testing/`。

### 验证矩阵

| 改动面 | 命令 | 说明 |
| --- | --- | --- |
| 格式与静态分析 | `cd app && dart format lib test`、`flutter analyze` | 全量检查 |
| 查找语义 | `cd app && flutter test test/l10n` | 复合匹配、裸 key 优先、key 兜底、语言回退、context 合法性、新增/覆盖更新 |
| 基础表对齐 | `cd app && flutter test test/l10n/base_key_parity_test.dart` | 所有语言 key 集合完全一致，缺一个即失败 |
| 启动与订阅 | `cd app && flutter test test/l10n` | 夹具异步推送、假连接探针、本地缓存 × 可达性组合、当场生效 |
| 语言偏好 | `cd app && flutter test test/l10n/locale_mode_test.dart` | 三选一映射、持久化恢复、门闩等恢复再定语言不闪切、运行时切换立即生效、非法值回退 |
| 语言名与切换刷新 | `cd app && flutter test test/ui/settings/language_settings_test.dart test/ui/skeleton/language_switch_test.dart` | 语言名按自身语言显示；切语言后菜单、子菜单、标题栏同步更新 |
| 译文快照 lint | `cd packages/style_lints && dart test test/no_cached_translation_test.dart`；`cd app && flutter analyze --no-fatal-infos` | static/顶层字段不缓存译文，Provider 订阅刷新信号 |
| 存储边界 | `cd app && dart run tool/check_store_boundary.dart && flutter test test/arch` | 只走 store 门面，业务键不混入 store，门面 import 与依赖守卫 |
| 硬编码中文 lint | `cd packages/style_lints && dart format --output=none --set-exit-if-changed lib test && dart analyze && dart test` | 新规则单测、路径豁免；`app` 侧命中即 WARNING，存量未清零前 analyze 会阻断 |
| 平台 | Windows / Web / Android 各跑一次启动与语言切换 | OTA 同步涉及网络与文件系统，桌面跑通不等于移动端跑通；无设备时注明「未运行」及原因 |
