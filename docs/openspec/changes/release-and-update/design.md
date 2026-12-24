# Design

## Motivation

平台更新方式各不相同，未来还会增加哪些平台也无法事先确定。因此本变更不追求一个库覆盖所有平台：共享层只定义与平台无关的更新流程、状态和契约。本变更只实现并验收 Windows 与 Android；macOS、Linux、Web 与 iOS 的 OASX 前端更新留待后续变更，不构成本次交付门槛。以后新增平台时只新增平台适配器，不推翻或替换现有实现。

同时，OASX 里的“更新”实际包含两个对象：OAS 本体更新和 OASX 前端自更新。两者的数据源、执行方、重启对象和入口不同，本变更把它们固定为两个独立界面、两套独立状态，不再共用一个“更新器”占位页。

## Context

- 当前 OASX 前端代码在 `app/lib/`。旧实现 `app/lib-bak/` 仍保留作参考，但不参与分析和构建。
- `app/lib` 还没有 OAS 传输层和 `Update` 主题 schema；`hasCredentialsProvider` 仍为 false，登录和引导页是占位。OAS 本体更新只能先提供投影契约与显式不可用态。
- OAS 本体更新由 OAS 的 `Update` 主题提供当前版本、最新版本、状态、进度和消息；更新与重启由 OAS 维护流执行。
- 这里的“OAS 本体更新”指 OAS 服务端整体更新，不是某个 OAS 实例或主机的更新。OASX 只保留一份 OAS 服务端更新对象；实例和主机是其他业务的上下文，不能据此复制 OAS 更新页面、状态、通知、菜单入口或路由参数。
- OASX 前端更新是客户端全局状态，平台差异由适配器吸收。Windows 和 Android 本次实现，其他平台后续扩展。
- 旧 Android OASX 的 `manifest.json` + APK 自更新和 dsh-Go 的整包 APK 更新可以作为参考；本次不采用差分更新，也不接入第三方统一更新库。
- 旧发版工作流在标签上直接创建正式 Release，Android release 使用 debug 签名，构建号由线上最新 tag 加一生成；本变更把发布时机、签名和构建号一起修正。
- 旧客户端（`app/lib-bak`）固定请求 GitHub 最新 Release，因此正式 Release 必须保持在 `nearaura/OASX`，标签为 `vX.Y.Z`，且是正式、非预发布、附件齐全；镜像只能作为新客户端可显式配置的补充源。

## Goals / Non-Goals

**Goals:**

- 固定两个更新对象：OAS 本体更新使用独立页面、独立状态和单个 OAS 服务端目标；OASX 前端更新使用独立面板、独立状态和客户端平台适配器。
- Windows 与 Android 完成 OASX 前端自更新的检查、下载、校验、用户确认安装、失败恢复和重启确认。
- 建立唯一 Python 发布入口、标签触发的草稿发布流程、必需产物回读校验、签名清单、正式发布后镜像同步和回滚验证。
- 在“设置 → 关于”提供版本、实时更新行、自动检查、OAS Star 和作者信息；更新面板只在空闲时自动打开，手动检查发现可用更新也打开面板，下载完成不自动安装。
- 发现可用更新就写入通知域的更新记录，不依赖通知开关；公告与更新保留 6 个自然月且不提供用户删除入口。
- 所有验证口径、守卫和 CI 挂载写成可执行检查，不靠人工记忆。

**Non-Goals:**

- 不把两类更新合并到同一界面、同一进度或同一操作。
- 不按实例或主机拆分 OAS 本体更新，也不为它们建立独立页面、状态、通知、菜单入口或路由参数。
- 不实现 macOS、Linux、Web 或 iOS 的 OASX 前端更新适配器。
- 不接入 Google Play / App Store 的应用内更新，也不使用企业分发或 TestFlight；iOS 客户端更新后续另行确定。
- 不做差分更新；OASX 客户端一律下载完整包。
- 不实现 OAS 后端自身的 pack 生成、依赖打包或维护流；不替 OAS 执行更新和重启。
- 不部署自有公开站/CDN、不实现内测私有桶的托管配置；当前只保留客户端显式源和可选 Gitee / GitCode 镜像路径。
- 不新增 OASX Star 入口，也不把 Star 提示的“不再提示”状态带到更新面板。

## Decisions

### 1. 一个更新域，两个独立界面和两套状态

- OAS 本体更新页面：`app/lib/ui/update/oas_update_view.dart`，固定在 Home 菜单下的 `/updaterview`；OASX 只保留一份 OAS 服务端更新，不按实例或主机拆分，页面和状态不接收实例或主机参数；状态投影在 `app/lib/state/update/oas_update_state.dart`。
- OASX 前端更新面板：`app/lib/ui/update/app_update_sheet.dart`，由关于页或自动检查通过 `showAppSheet` 打开；状态在 `app/lib/state/update/app_update_state.dart`。
- 关于页在 `app/lib/ui/settings/about_view.dart`，不能直接 import `ui/update`；它通过 `appUpdateSheetPresenterProvider`（`app/lib/state/update/update_sheet_presenter.dart`）注入面板打开动作，装配在 `main.dart`。
- 旧通用 `ui/home/updater_view.dart` 占位不恢复；Home 菜单的更新入口直接指向新的 OAS 本体更新页 `/updaterview`，不保留第二个更新入口。

### 2. OAS 本体更新是 OAS 流程的投影

- OAS 本体更新是单个 OAS 服务端的全局更新：OASX 只维护一份该服务端的更新，一次更新覆盖整个服务端。版本、状态、进度和通知 MUST NOT 按实例或主机拆分；路由、状态和通知 MUST NOT 接收 `instanceId` 或 `hostId` 作为更新目标，实例或主机切换不改变更新对象。
- `OasUpdateProjection` 只承载 OAS 给出的版本、状态、进度和原因；`OasUpdateSource` 是读取契约。
- 页面按 `OasUpdateAvailability` 显示：当前只有 `unavailable`，默认实现 `UnavailableOasUpdateSource` 明确返回不可用原因，不伪造版本、进度或成功。
- 页面不提供本地安装、重启 OASX 或自行拼装更新的动作。等 OAS 连接层和 `Update` 主题落地后，由适配器填充投影和受支持动作。
- OAS 本体更新的通知记录和回跳路由已按单个 OAS 服务端支持，但当前没有真实 OAS 推送入口，不能验收真实检查/更新/重启；这是当前实现的明确限制，不作为伪造成功的理由。

### 3. OASX 前端更新的共享层与平台适配

共享层定义版本比较、渠道/架构、发行说明、忽略版本、自动检查、状态机、下载和更新提示；偏好经 `package:oasx/store/store.dart` 门面保存，业务键不写进 `store/` 实现。

| 平台 | 更新方式 | 说明 |
|---|---|---|
| Windows | 自建 appcast 适配器 + 共享下载器 + PowerShell helper | 不采用 `auto_updater`；整包 zip，校验后解压暂存，用户确认后由 helper 替换并重启。 |
| Android | 自建 `release.json` 适配器 + Kotlin/PackageInstaller 桥 | 不采用 `app_self_update` / `ota_update`；整包 APK，校验后交给系统安装器。 |
| macOS / Linux / Web / iOS | 后续变更 | 不在本次实现与验收范围。 |

- 更新平台契约在 `app/lib/update/update_platform.dart`，共享下载器在 `app/lib/update/update_downloader_io.dart`；平台实现位于 `app/lib/platform/update/`。
- 下载、校验和安装分离。下载时不自动安装；校验完成进入 ready，再次点击“更新”才调用平台安装器。
- 关闭面板不取消下载；进度、阶段和目标保存在共享状态，重新打开面板从共享状态恢复。

### 4. 更新源、渠道和签名

- **源配置**：`app/lib/update/update_feed_config.dart`。stable 默认读 GitHub Release 最新下载路径的 `appcast.xml`（Windows）或 `release.json`（Android），可用 `OASX_UPDATE_FEED_URL` 覆盖，并读取 `OASX_MIRROR_FEED_URLS` 显式镜像；beta 只读 `OASX_BETA_FEED_URL`，可带 `OASX_BETA_SIGNATURE_URL` 和 `OASX_BETA_TOKEN`，不回退公开源。
- **长期源层级**：正式版公开源 → 显式镜像（Gitee / GitCode）→ 后续自有公开站与公共镜像；内测只读私有源。当前公开站、公共镜像和 GitHub API 兜底尚未接线。
- **选择**：客户端读取全部适用源，取 semver 最高、同版本构建号最高的候选；同版本保留先出现的来源顺序。单源失败不影响其他源，全部失败才报告失败。
- **清单**：Windows 用 Sparkle appcast（`version` 构建号、`shortVersionString`、channel/platform/architecture、`sha256`、`publishedAt`、`edSignature`）；Android 用 `release.json`（`schema: 1`、`appId`、channel、version、build、publishedAt、notes、releasePage、assets）。
- **签名**：产物摘要与 Ed25519 签名写入清单；清单另有 detached signature `appcast.xml.sig` / `release.json.sig`。客户端内置公钥 `vCbe9FtRnZdvwLNwGLX0gxZ21lWcgt1eIZY7S+6KC+o=`，私钥只在本地和 GitHub Secrets。
- **构建号**：所有平台共用 UTC+8 时间序列 `(year - 2026) * 100000000 + MMDDhhmm`；Android 写 `versionCode`，Windows 写 appcast 构建号。比较先 semver，再构建号。
- **整包策略**：不生成、不下载、不应用差分补丁；更新包按平台/架构/渠道匹配。

### 5. Windows 更新实现

- `WindowsUpdatePlatform` 从 appcast 取 Windows zip；下载用共享 `IoUpdateDownloader`，校验大小、SHA-256 和 Ed25519。
- 下载目录在应用支持目录的 `updates/` 下；安装前重新确认文件位于下载目录、zip 可安全解压、根目录存在 `oasx.exe`。解压使用 `archive` 的 `extractFileToDisk(verify: true, maxSize: ...)`。
- 安装时写出 PowerShell helper（`install-windows.ps1`），以分离进程启动；helper 等待当前进程退出，备份旧目录、复制暂存内容、启动新 exe；复制失败时恢复备份。Dart 侧返回 `restarting` 并退出当前进程。
- 错误会清理暂存并返回可读失败；不把退出前无法确认的替换结果当作成功。旧的安装目录清理和日志按 best effort 处理，不吞掉安装失败。

### 6. Android 更新实现

- `AndroidUpdatePlatform` 通过 MethodChannel `oasx/update` 调 Kotlin 侧 `inspect`、`openInstallPermission`、`install`。
- 安装前校验包名、签名（含 v3 rotation）、版本不降级、APK 内容与目标版本，验证通过后才创建 `PackageInstaller` 会话；不覆盖 Google Play 安装来源，不做 Shizuku/ADB 或特权安装。
- 首次需要“安装未知应用”时，页面提供打开系统权限页的动作；返回应用后在后台恢复并继续待安装。用户在系统确认框取消时回到可重装状态。
- 安装结果未知时不显示成功、不自动重装；下次启动按实际安装版本确认。
- `AndroidManifest.xml` 声明 `REQUEST_INSTALL_PACKAGES`；`app/android/app/build.gradle` 拒绝 debug 签名并读取 `key.properties`，release 构建缺配置即失败。

### 7. 唯一发布入口与发布时机

唯一入口是 `app/tool/release.py`，工作流和人工发布都调用它。旧的 `release_windows.py` 等由其他脚本复用的平台 helper 可以保留，但不能成为第二个发布入口。

- `ensure-draft`：按 tag 创建/复用草稿，读取 `docs/changelog.md` 对应版本正文，写入版本/构建/渠道元数据标记；失败时不创建正式发布。
- `stamp`：写入 `app/pubspec.yaml` 的版本与构建号。
- `upload`：按 Windows / Android 必需文件名上传产物并逐字节回读；草稿可替换不同内容，正式 Release 不可再改。
- `finalize`：确认 Windows 与 Android 必需产物齐全，生成并签名 `appcast.xml`、`release.json` 及 `.sig`，上传回读；四份清单全部存在后草稿才转正式。
- `mirror`：仅正式发布后运行，预发布跳过；上传产物/清单、回读校验并切换镜像活动清单；镜像失败不回滚官方 Release，重跑幂等。
- `rollback`：撤回正式版本并重新验证活动源；用与客户端相同的选版逻辑模拟读取全部适用源，拒绝仍能选中撤回版本或候选高于回滚目标的回滚。

发布工作流：`.github/workflows/release-create.yml` 是唯一标签触发入口；`release-windows.yml` 与 `release-android.yml` 改为可复用 `workflow_call`；`release-msix.yml` 只保留手动 dispatch；`release-web.yml` 是 Web 部署，不参与客户端更新链路。

签名与 token：`OASX_UPDATE_SIGNING_KEY`、Android 四项签名 secrets、可选 `RELEASE_TOKEN`、可选 Gitee/GitCode mirror token 和 repo variables。Android 缺签名配置必须让 job 失败。任何令牌不进入公开清单或日志。

### 8. 关于页与更新面板

关于页的固定顺序：

1. **应用**：当前版本显示为 `版本号+构建号`（例如 `0.3.2+1`），构建号缺失时只显示版本号；版本不可用时显示“版本信息暂不可用”。
2. **更新**：只在当前平台可检查时显示。更新行是实时摘要，按共享状态显示检查中、新版本、下载中（含百分比）、校验中、可以安装、安装中、需要安装权限、已忽略、已是最新或暂时检查不了；已有候选时失败保留候选。已有候选且正在下载/校验/安装时点击打开面板，其他点击触发检查；检查中不可重复触发。
3. **支持**：OAS Star 行，目标 `https://github.com/nearaura/OnmyojiAutoScript`；不因 Star 提示结束或编译开关关闭而隐藏。
4. **作者**：作者名（l10n `aboutAuthorName`，当前为“不知火”）、Bilibili 主页、GitHub 主页。外链打不开时复制地址并轻提示。Bilibili 地址目前是占位 `https://space.bilibili.com/`，发布前替换。

更新面板：

- 通过 `showAppSheet` 以模态 sheet 打开；`SheetTitleBar` 提供关闭。关闭只关界面，不取消下载；重开从共享状态恢复。
- 标题：无候选时“更新 OASX”；有候选且最近检查成功时“发现新版本”；有候选但最近检查失败时“暂时检查不了”。
- 信息区：当前版本、目标版本、大小、来源和发行说明；空值显示明确未知文案，不写假值。
- 状态区：下载中显示百分比、已下载/总大小和进度条，比例未知时用不确定进度，并提示关闭面板后仍可在后台下载；校验中、安装中显示不确定进度和对应状态；ready、权限、安装未知、错误显示对应提示和可执行动作。
- 动作区固定底部：始终有 OAS Star；按阶段提供稍后、取消下载、忽略/取消忽略、打开发布页、立即更新、后台下载、更新、重试、打开安装权限。只有 ready 的“更新”才调用安装；下载完成不自动安装。
- 关于页和更新面板的 UI 质感与 dsh-Go 保持一致。

### 9. 通知、保留与回跳

- `state/update` 不直接 import `state/notifications`；它通过 `UpdateNoticePort` 发布 `AppUpdateNoticeEvent`，应用根在 `main.dart` 装配真实 `NotificationUpdateNoticePort`。
- 发现 OASX 前端或 OAS 本体可用更新时写入 `update` 记录，不依赖通知总开关。记录包含对象、版本、构建、发行说明、来源、平台/渠道（OASX 前端）、发布时间和通知时间；OAS 本体记录不带实例或主机字段。
- 同一稳定身份 upsert，保留原已读状态和创建时间；不同版本创建新记录；随机 id、标题和正文不参与身份。
- 更新和公告记录从创建时间起保留 6 个自然月，到期在启动恢复、接收常驻通知、打开通知中心、回读/回写时整条删除；不提供用户删除按钮和控制器删除方法。其他通知类别只在当前进程保留。
- `NoticeRoute` 是类型化目标：OASX 更新点击进 `/settings/aboutview`，OAS 本体更新点击进 `/updaterview`，路由不带实例或主机参数，点击不直接安装。冷启动点击在控制器启动恢复阶段匹配置顶记录。
- 旧 v1 记录和缺更新字段的旧更新记录不伪造回跳；损坏记录按条跳过，写入失败不静默清空内存记录。

### 10. 存储与代码边界

- 更新偏好经 `package:oasx/store/store.dart` 保存；通知 schema 归通知域。
- `state/<domain>` 不引用其他 `state/<domain>`；跨域状态放 `state/common/`。关于页不能 import `ui/update`；`ui/update` 不能 import `ui/settings` 的设置部件。
- 平台能力只经 `platform/` 适配；UI 不引用 `dart:io`。
- 生成物（`*.g.dart`、`*.gr.dart`、`*.freezed.dart`）不手改，改输入后重新生成。

### 10.1 后续结构优化路线

当前分支已经拆分平台能力契约、更新偏好仓储、清单传输与解析，并把自动检查宿主放入 `app/lib/ui/skeleton/`、发布实现放入 `app/tool/release_core/`。剩余的结构问题是 `app/lib/update/` 仍把不同职责的文件平铺在同一目录。下一步应整理物理目录，不再重复抽象这些已拆开的职责。

目标布局如下。`update/` 仍是更新域，不新增外层架构层；子目录按模型、来源、跨层契约和校验职责分组。每个文件只归入一个目录，避免同一模型的第二份转发出口。

```text
app/lib/update/
├── model/
│   ├── app_version.dart
│   ├── app_version_info.dart
│   ├── update_models.dart
│   └── update_preferences.dart
├── ports/
│   ├── update_downloader_contract.dart
│   ├── update_notice.dart
│   └── update_platform.dart
├── security/
│   ├── update_manifest_signature_verifier.dart
│   ├── update_public_key.dart
│   └── update_signature.dart
└── source/
    ├── http_update_manifest_client.dart
    ├── http_update_source.dart
    ├── update_checker.dart
    ├── update_feed_config.dart
    ├── update_source.dart
    └── manifest/
        ├── appcast_update_parser.dart
        ├── release_json_update_parser.dart
        └── update_manifest.dart
```

- `about_metadata.dart` 只由关于页使用，移到 `app/lib/ui/settings/about_metadata.dart`，不属于更新域。
- 下载器和 Windows / Android 安装实现继续放在 `app/lib/platform/update/`；`update/ports/` 只放共享契约，平台工厂由装配层持有。
- 控制器、版本 provider、偏好仓储、通知 provider 与 sheet presenter 继续放在 `app/lib/state/update/`；自动检查宿主继续放在 `app/lib/ui/skeleton/`。
- `app/test/` 按源码目录镜像整理；清单解析测试放到 `test/update/source/manifest/`，平台下载器测试放到 `test/platform/update/`。
- 迁移只改文件位置和 import，不顺手改类型职责或外部行为。保留现有测试并更新路径，然后运行更新域测试、架构测试和静态分析。

### 11. 代码质量管理体系

- **格式与静态分析**：`cd app && dart format lib test`、`flutter analyze lib test`。
- **测试**：
  - `cd app && flutter test test/update test/state/update test/notices test/ui/update test/ui/settings/about_view_test.dart test/arch`
  - 全量：`cd app && flutter test`
  - 发布脚本：从仓库根运行 `uv run --locked python -m unittest discover -s app/tool/tests -p "test_*.py"`，覆盖 R1–R3，使用假服务和哨兵令牌，不访问真实远端。
- **架构守卫**：`app/test/arch/update_boundary_test.dart` 约束更新域隔离、关于页/更新面板不互引、通知无删除入口、更新面板 Star 入口；`import_direction_test.dart` 继续约束状态域和 UI 分层。
- **存储边界**：`cd app && dart run tool/check_store_boundary.dart`。
- **发布时机矩阵**：Windows 与 Android 必需产物全部上传并回读 → 生成签名清单 → 草稿转正式 → 镜像；缺产物、回读失败、签名失败阻断正式发布；镜像失败不回滚官方；预发布跳过公开镜像。
- **Android 构建守卫**：`release-android.yml` 用 `--android-project-arg=force-version-code-ignoring-abi=true` 关闭 Google Play 的 ABI 偏移，并用 `aapt` 校验 universal 与分 ABI APK 的 `versionCode` 等于构建号；避免客户端安装预检和版本显示与清单不一致。
- **CI**：Flutter 格式/分析/测试和 Python unittest 进入现有 `.github/workflows/ci.yml` 的 `test` job 与 `ci-ok`；不新增必需检查名。发布工作流只调用唯一 Python 入口。
- **人工平台记录**：Windows 和 Android 的实际检查、下载、校验、安装和重启记录写在 `docs/testing/release-and-update-windows.md` 与 `docs/testing/release-and-update-android.md`；未运行按仓库规则附命令输出。

#### 验证结果（2026-12-23）

| 命令 | 实际结果 |
|---|---|
| `cd app && dart format lib test` | `Formatted 319 files (1 changed)` |
| `cd app && dart run tool/check_store_boundary.dart` | 无输出（通过） |
| `cd app && flutter analyze lib test` | `No issues found! (ran in 52.3s)` |
| `cd app && flutter test` | `All tests passed!`（624 个测试） |
| `uv run --locked python -m unittest discover -s app/tool/tests -p "test_*.py"` | `Ran 78 tests in 0.337s` / `OK` |
| `flutter build windows --release --build-name=0.4.2 --build-number=2026122303 ...` | `Built build\windows\x64\runner\Release\oasx.exe` |
| `flutter build apk --release --android-project-arg=force-version-code-ignoring-abi=true ...` | `Built app-release.apk (72.9MB)` |
| `flutter build apk --release --split-per-abi --android-project-arg=force-version-code-ignoring-abi=true ...` | 三个分 ABI APK 构建成功 |
| 四个 APK 的 `aapt dump badging` | 全部 `versionCode='2026122303'`、`versionName='0.4.2'` |
| 工作流 YAML 解析（`ruamel.yaml`） | `workflows yaml ok` |
| `npx --yes @fission-ai/openspec@2.4.1 validate release-and-update --strict` | `Change 'release-and-update' is valid` |
| Windows 实跑（Windows 11 Pro `10.0.26300`） | `0.4.1+2026122302` → `0.4.2+2026122303` 安装成功，About 显示 `Up to date`，通知 `Open` 进 About；见 Windows 记录 |
| Android 实跑（Android 17/API 37 x86_64 模拟器） | `0.4.1+2026122302` → `0.4.2+2026122303` 覆盖安装成功，About 显示 `Up to date`，通知 `Open` 进 About；见 Android 记录 |

Windows/Android 的主要更新链路和通知回跳没有未解决的阻断级失败。未覆盖项（物理 Android 真机、Android 取消安装、下载面板关闭重开、6 个自然月保留到期、Windows 自动弹面板、生产签名、真实标签发布与镜像、OAS 真实传输层）已在两份平台记录中逐项列出；OAS 真实检查/更新/重启仍阻断，相关任务 1.4、3.1、3.2 保持未勾选。

### 12. 验证矩阵

| 项 | 覆盖内容 | 自动测试/证据 |
|---|---|---|
| U1 | 版本、构建号、平台、架构、渠道匹配；同版本取更高构建；不跨平台回退 | `app/test/update/app_version_test.dart`、`update_checker_test.dart` |
| U2 | 忽略版本、每日节流、检查单飞、失败保留缓存 | `app/test/state/update/app_update_controller_test.dart` |
| U3 | 下载、校验、取消、进度、关闭重开、下载完成不自动安装、二次确认、安装未知与重启确认 | `update_downloader_io_test.dart`、`app_update_controller_test.dart`、`app/test/ui/update/app_update_sheet_test.dart` |
| U4 | Windows/Android 平台适配、权限、安装前检查与实际安装 | 平台实跑记录；共享契约与下载/校验由 U1–U3 自动测试覆盖 |
| U5 | 两类更新隔离、OAS 投影与不可用态、对象和目标 | `app/test/ui/update/oas_update_view_test.dart`、`app/test/notices/update_notice_test.dart` |
| U6 | 关于页/更新面板版本、状态、进度、二次确认、手动反馈、Star、作者链接复制、自动检查空闲弹面板 | `app/test/ui/settings/about_view_test.dart`、`app/test/ui/update/app_update_host_test.dart`、`app_update_sheet_test.dart` |
| N1–N8 | 发现即入库、通知开关、身份去重、对象/目标、旧 JSON、保留到期、无删除路径、回跳 | `app/test/notices/update_notice_test.dart`、`pinned_notice_retention_test.dart`、`app/test/state/notifications` 相关测试 |
| R1–R3 | 唯一发布入口、草稿/正式/镜像时机、回读、渠道隔离、回滚选版、幂等、令牌不泄露 | `app/tool/tests/test_release.py` |

## Risks / Trade-offs

- **OAS 真实接入阻断**：当前没有 OAS 传输层和 `Update` 主题。OAS 本体更新只能显示不可用；真实 OAS 检查、更新、重启和推送未验收。要解除阻断，需要 OAS 连接层的独立变更，不应在本变更里伪造连接状态。
- **发布密钥未实跑**：本地没有生产 Android keystore、Ed25519 私钥和 GitHub/Gitee/GitCode 凭据。脚本用假服务验证了发布顺序和回读，真实标签发布仍需在 CI 中验证一次。
- **镜像配额和 API 未实测**：Gitee 单文件/单仓配额、GitCode 最大产物和实际回读未用真实仓库确认；失败重跑设计为幂等，但需要一次真实镜像验证。
- **公开站与内测托管未部署**：自有公开站、CDN、私有桶鉴权尚未接线；beta 需要显式 feed URL，正式包只读公开源。
- **作者资料占位**：Bilibili URL 仍是 `https://space.bilibili.com/`，发布前需要替换。
- **Windows helper 与 Android 模拟器**：Windows helper 在本地 Windows 桌面实跑；Android 在 x86_64 模拟器实跑，不是物理真机。系统安装行为依赖实际设备，物理 Android 真机、其他 ABI 和 OEM 安装器差异尚未验证。

## Migration Plan

1. 新关于页、OASX 更新面板和 OAS 本体更新页落地；OAS 本体更新页接回 Home 菜单的 `/updaterview` 入口，旧通用 `ui/home/updater_view.dart` 占位不恢复。
2. 更新偏好和通知记录按新 schema 恢复；旧 v1 记录兼容，缺更新字段的旧更新记录不伪造回跳，损坏记录跳过。
3. 发布工作流切到唯一 Python 入口；标签只建草稿，产物和清单验证后转正式，镜像只在正式后运行。
4. Android release 切到固定签名配置；缺签名时构建失败，不再产出 debug 签名 release。
5. 后续平台新增适配器，不改共享契约；OAS 连接层落地后只补 `OasUpdateSource` 真实实现和推送入库。

## Open Questions

- OAS 连接层和 `Update` 主题何时进入 `app/lib`。
- 自有公开站、CDN 和备案域名何时启用；Gitee / GitCode 的真实配额和镜像策略。
- 作者 Bilibili 正式地址和署名是否需要调整。

这些问题不阻塞本次 Windows / Android 的 OASX 前端更新实现，但在对应能力可用前不能声称已验收。
