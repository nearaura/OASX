# 发版与应用内更新

OASX 是覆盖 Windows、macOS、Linux、Android、iOS 和 Web 的 Flutter 客户端。OAS 本体更新由 OAS 自己的更新流程执行，本文只约束 OASX 前端的发版和自更新：产物、版本、更新源、签名、发布顺序、各平台更新方式和失败恢复。

本文保留全平台长期发布方案；当前 `release-and-update` 变更只实现并验收 Windows 与 Android 的 OASX 前端更新。macOS、Linux、Web 和 iOS 的客户端更新及发布工作流不属于本次交付门槛。OAS 本体更新的界面与投影在本变更有独立页面，但当前 `app/lib` 还没有 OAS 连接层和 `Update` 主题，因此真实 OAS 更新能力尚不可运行，见下文“已知限制”。

## 当前实现情况

- **唯一发布入口**：`app/tool/release.py`。所有发布动作都通过这个 Python 脚本的子命令完成；`release.py` 生成更新清单、Ed25519 签名并上传回读。旧的 `release_windows.py` 等脚本不再作为独立发布入口，工作流也不再调用它们。
- **标签工作流**：`.github/workflows/release-create.yml` 在 `v*` 标签上创建或复用草稿 Release，调用可复用的 `release-windows.yml` 与 `release-android.yml` 构建并上传产物，最后调用 `release.py finalize` 生成清单并把草稿转为正式 Release。只有正式 Release 完成后才调用 `release.py mirror` 同步可选镜像。
- **草稿时机**：标签推送只创建草稿，不创建正式 Release。Windows 和 Android 的必需产物全部上传并逐条回读校验通过后，才生成 `appcast.xml`、`release.json` 及各自的 detached signature；四份清单文件全部存在后才转正式。
- **客户端**：Windows 使用自建 appcast 适配器、共享下载器和 PowerShell 安装 helper；Android 使用自建 `release.json` 适配器和 Kotlin `PackageInstaller` 桥。两者都走整包下载、Ed25519 校验、下载完成后再次点击安装，不依赖 `auto_updater`、`app_self_update` 或 `ota_update`。
- **构建号**：Android `versionCode` 与 Windows appcast 的构建号共用 `docs/release.md` 定义的 UTC+8 时间序列；发布工作流先调用 `release.py stamp` 写入 `app/pubspec.yaml`。
- **Android 分 ABI 构建**：`release-android.yml` 使用 `--android-project-arg=force-version-code-ignoring-abi=true`，让 universal 与分 ABI APK 都使用同一个基础 `versionCode`，不采用 Google Play 的 ABI 偏移；CI 用 `aapt` 校验四个 APK 的 `versionCode` 等于构建号，客户端安装预检也只接受这个值。
- **Android 签名**：`app/android/app/build.gradle` 从 `app/android/key.properties` 读取固定发布签名；缺少配置时 release 构建失败，不再回退 debug key。`release-android.yml` 在 CI 中解码 `OASX_ANDROID_KEYSTORE_BASE64`。
- **MSIX**：`release-msix.yml` 只保留 `workflow_dispatch` 手动入口，不再跟随标签创建第二条 Microsoft Store 发布路径。MSIX 的最终渠道与更新接入待后续变更。
- **Web**：`release-web.yml` 仍从 `master` 部署页面，属于 Web 部署流程，不在本次客户端更新链路内。
- **旧客户端兼容**：旧实现（`app/lib-bak/config/constants.dart`）固定请求 `https://api.github.com/repos/nearaura/OASX/releases/latest`，下载按钮固定打开 `https://github.com/nearaura/OASX/releases`。正式版必须继续以 `nearaura/OASX` 的公开 GitHub Release 发布，保持 `vX.Y.Z` 标签、非草稿、非预发布和完整附件；旧客户端无法获得镜像能力，需先通过 GitHub 完成一次升级。

## 平台与产物约定

| 平台 | 产物 | 更新元数据 | 本次状态 |
|---|---|---|---|
| Windows | `oasx_<tag>_windows.zip` | `appcast.xml` + `appcast.xml.sig` | 已实现 |
| Android | `oasx_<tag>_universal.apk` 与按 ABI 拆分的 APK | `release.json` + `release.json.sig` | 已实现 |
| Windows（MSIX） | 手动工作流产物 | 待后续接入 | 不参与本次标签发布 |
| macOS | 待后续变更 | 待后续变更 | 不在本次实现与验收范围 |
| Linux | 待后续变更 | 待后续变更 | 不在本次实现与验收范围 |
| iOS | 待后续变更 | 不进入应用内更新源 | 不在本次实现与验收范围 |
| Web | 部署构建 | 页面刷新 | 不在本次客户端更新范围 |

约束：

- OASX 自更新走自有渠道；Android 不接 Google Play，iOS 不做应用内更新，也不使用企业分发、App Store 或 TestFlight。
- 各平台产物按平台、架构和渠道匹配；没有当前平台产物时报告不支持，不回退到其他平台或渠道的产物。
- 不做差分更新，OASX 客户端一律下载完整包。
- 更新产物、清单和签名密钥不能写进仓库。签名私钥只存在于本地和 GitHub Secrets。

## 发布包命名

GitHub Release 附件名沿用现有 `release-*.yml` 的命名规则。`<tag>` 是带前导 `v` 的发布 tag，例如 `v0.3.2`，文件名不能包含 `+`。

| 平台 | 附件名 | 示例（`<tag>` = `v0.4.0`） |
|---|---|---|
| Windows | `oasx_<tag>_windows.zip` | `oasx_v0.4.0_windows.zip` |
| Android universal | `oasx_<tag>_universal.apk` | `oasx_v0.4.0_universal.apk` |
| Android armeabi-v7a | `oasx_<tag>_armeabi-v7a.apk` | `oasx_v0.4.0_armeabi-v7a.apk` |
| Android arm64-v8a | `oasx_<tag>_arm64-v8a.apk` | `oasx_v0.4.0_arm64-v8a.apk` |
| Android x86_64 | `oasx_<tag>_x86_64.apk` | `oasx_v0.4.0_x86_64.apk` |

- 文件名只使用带前导 `v` 的 tag，不带 `+N` 构建号。
- 更新源 feed 中引用的文件名必须与 GitHub Release 附件名一致。
- 以后新增 macOS、iOS 发布流水线时，继续沿用 `oasx_<tag>_` 前缀和现有下划线分隔方式；已经发布的 Windows / Android 附件不改名。

## 版本与构建号

- 版本名使用 semver，发布 tag 为 `vX.Y.Z`（预发布可带后缀，如 `v0.4.0-beta.1`），不带 `+N`；预发布版低于同版本名的正式版。
- `versionName` 与发布 tag 一致。`+N` 是构建号，不是版本名；同一个版本名重新打包不算新版本，要发新包就升版本名。
- 所有平台共用同一套单调递增构建号，开发包和正式包保持同一序列，后打的包号必须能覆盖先打的包。Android 将它作为 `versionCode`；Windows 将它作为 appcast 的构建号，供客户端比较。
- 构建号统一按 UTC+8 当前时间生成：

  ```text
  buildNumber = (year - 2026) * 100000000 + month * 1000000 + day * 10000 + hour * 100 + minute
  ```

  当前年份下为 8 位数字，随年份自然增长；不依赖线上最新 Release，也不允许流程脚本再计算 `+1`。
- 版本比较先比 semver，再比构建号。预发布版只进入 beta 通道；正式版只进入 stable 通道。
- 发布 tag 的版本必须在 `docs/changelog.md` 有对应章节且正文非空，`release.py ensure-draft` 会拒绝缺失或空正文。

## 更新源与签名

- **当前客户端源**：
  - stable 构建默认读取 `https://github.com/nearaura/OASX/releases/latest/download/` 下的 `appcast.xml`（Windows）或 `release.json`（Android），并可用 `OASX_UPDATE_FEED_URL` 覆盖；额外镜像通过 `OASX_MIRROR_FEED_URLS` 显式配置。
  - beta 构建只读取 `OASX_BETA_FEED_URL` 指定的内测源，可带 `OASX_BETA_SIGNATURE_URL` 和 `OASX_BETA_TOKEN`，不回退公开源。
  - 自有公开站、公共镜像站点、GitHub API 兜底和更多源层级保留在长期方案中，当前客户端尚未接线。
- **选择规则**：客户端读取所有适用源，选择 semver 最高、同版本构建号最高的候选；同版本优先保留先出现的来源的产物顺序。某个源失败不影响其他源；全部失败才报告检查失败。已有候选时检查失败保留缓存。
- **文件格式**：
  - Windows `appcast.xml` 使用 Sparkle 命名空间字段：`version`（构建号）、`shortVersionString`（semver）、`channel`、`platform`、`architecture`、`sha256`、`publishedAt` 和 `enclosure edSignature`。清单本身有 detached 签名 `appcast.xml.sig`。
  - Android `release.json` 使用 `schema: 1`、`appId: com.oas.oasx`、`channel`、`version`、`build`、`publishedAt`、`notes`、`releasePage` 和 `assets` 列表；清单本身有 detached 签名 `release.json.sig`。
- **签名**：产物 SHA-256 与 Ed25519 签名同时写入清单；清单的 Ed25519 detached signature 由客户端在解析前验证。客户端内置公钥 `vCbe9FtRnZdvwLNwGLX0gxZ21lWcgt1eIZY7S+6KC+o=`；私钥由本地或 GitHub Secrets 持有，不能进入仓库、日志或 Release 正文。
- **令牌**：GitHub Token 只用于发布 API；内测 token 只随构建/请求使用；Gitee / GitCode token 只用于镜像。任何令牌都不能出现在公开清单或日志中。

## 发布入口

唯一入口：

```bash
uv run --locked python app/tool/release.py <subcommand> [options]
```

子命令：

| 子命令 | 作用 |
|---|---|
| `ensure-draft` | 按 tag 创建或复用草稿 Release，截取 changelog 正文，写入版本/构建/渠道元数据标记，输出 `tag`、`version`、`build`、`channel`、`prerelease`。 |
| `stamp` | 把版本和构建号写入 `app/pubspec.yaml`。 |
| `upload` | 上传 Windows 或 Android 必需产物，并逐字节回读核对；草稿阶段可替换内容不同的旧附件。 |
| `finalize` | 检查 Windows 与 Android 必需产物齐全，生成并签名 `appcast.xml`、`release.json` 及 `.sig`，上传回读后在四份清单都存在时转正式。 |
| `mirror` | 正式发布后把产物和清单同步到可选的 Gitee / GitCode 镜像，回读校验并切换镜像活动清单；幂等，预发布跳过。 |
| `rollback` | 把指定 tag 的正式 Release 标记回预发布/撤回，并用客户端相同的选版逻辑重新校验活动 feed；校验失败或撤回版本仍可被选中时拒绝完成。 |

常用参数：`--dry-run` 只输出计划不修改远端；`--tag` / `--version` / `--channel` / `--platform` 选择发布目标；`--github-output` 把结果写入 GitHub Actions 输出。

环境变量：

- GitHub：`OASX_GITHUB_TOKEN` 或 `GITHUB_TOKEN`，`OASX_GITHUB_REPO`（默认 `nearaura/OASX`），`OASX_GITHUB_API`（测试用可覆盖）。
- 签名：`OASX_UPDATE_SIGNING_KEY`（base64 32 字节 seed）、`OASX_UPDATE_SIGNING_KEY_PEM` 或 `OASX_UPDATE_SIGNING_KEY_FILE`。
- 镜像：`OASX_MIRROR_GITEE_TOKEN` / `OASX_MIRROR_GITEE_REPO` / `OASX_MIRROR_GITEE_API`，`OASX_MIRROR_GITCODE_TOKEN` / `OASX_MIRROR_GITCODE_REPO` / `OASX_MIRROR_GITCODE_API`。

GitHub 配置：

- Secrets：`OASX_UPDATE_SIGNING_KEY`（必需）、`OASX_ANDROID_KEYSTORE_BASE64`、`KEYSTORE_PASSWORD`、`KEY_ALIAS`、`KEY_PASSWORD`（Android 必需）、`RELEASE_TOKEN`（可选，缺省用 `github.token`）、`OASX_MIRROR_GITEE_TOKEN`、`OASX_MIRROR_GITCODE_TOKEN`（启用镜像时）。
- Variables：`OASX_MIRROR_GITEE_REPO`、`OASX_MIRROR_GITCODE_REPO`（启用镜像时）。
- Android 构建前会检查四个签名 secret 是否齐全；任何缺失都会让 job 失败。
- 内测 bearer token 通过构建时的 Dart define `OASX_BETA_TOKEN` 提供，正式构建不读取内测源。

发布顺序固定：

1. 标签推送运行 `release-create.yml` 的 `draft` job，调用 `ensure-draft`，只创建草稿。
2. 并行的 `windows` 与 `android` job 调用 `stamp` 后构建、打包、上传并回读产物。
3. `finalize` 在完整产物集合上生成签名清单，上传回读，确认四份清单后转正式 Release。
4. `mirror` 只在正式 Release 完成后、且目标不是预发布时运行；某个镜像同步失败不会回滚官方 Release，重跑 `mirror` 幂等。
5. 任一产物缺失、回读不一致、签名失败或草稿未通过验证时，正式 Release 保持草稿，镜像不运行。

旧版客户端兼容要求正式 Release 保持 `vX.Y.Z`、非草稿、非预发布和完整附件；镜像无法被旧客户端发现。

## 客户端更新

- **共享状态**：`app/lib/state/update/` 管理版本、渠道、平台、忽略版本、自动检查、下载、校验、安装、失败和重启确认。偏好经 `package:oasx/store/store.dart` 门面保存。`app/lib/update/` 放版本、源、签名、下载器和平台契约。
- **关于页**：`app/lib/ui/settings/about_view.dart` 独立路由 `/settings/aboutview`，显示当前版本、实时更新行、自动检查开关、OAS Star 和作者区。它在 `state.checkable` 为真时展示更新区，否则只显示版本并说明当前平台不支持。
- **更新面板**：`app/lib/ui/update/app_update_sheet.dart` 通过 `showAppSheet` 以模态 sheet 打开。关于页不能直接 import `ui/update`，需要通过 `appUpdateSheetPresenterProvider` 注入。
- **自动检查**：`AppUpdateHost` 在启动和回到前台时触发；自动检查本身可以运行，但只有前台、无输入焦点、无键盘、无菜单、无其他模态、无通知横幅时才打开面板，并通过 `ModalGate` 取得许可。下载、校验或安装进行中不启动自动检查。通知总开关不影响更新记录入库或自动检查。
- **手动检查**：发现可用更新打开面板；已是最新或没有可用更新的失败只给轻提示；已有候选时失败保留候选并打开面板，标题显示“暂时检查不了”。
- **Star 与作者**：关于页和更新面板的 Star 动作都指向 OAS 仓库 `https://github.com/nearaura/OnmyojiAutoScript`，不是 OASX。更新面板只要打开就显示该 Star。作者区当前显示作者名（`aboutAuthorName`，现为“不知火”）、Bilibili 主页和 GitHub 主页；外链打不开时复制地址并轻提示。Bilibili 地址当前仍为占位 `https://space.bilibili.com/`，发布前需替换。
- **下载与安装**：客户端先下载完整包，校验大小、SHA-256 和 Ed25519，再进入可安装状态；下载完成不自动安装。关闭面板不丢进度，重新打开从共享状态恢复。用户再次点击“更新”才调用平台安装器。
- **Windows**：`WindowsUpdatePlatform` 从 appcast 取 Windows zip，使用共享下载器校验，解压到暂存目录并确认 `oasx.exe` 存在；随后启动分离的 PowerShell helper，等待当前进程退出、备份旧目录、复制新文件、重启并失败回滚。
- **Android**：`AndroidUpdatePlatform` 通过 MethodChannel `oasx/update` 调用 Kotlin 侧 `inspect`、`openInstallPermission`、`install`；安装前验证包名、签名（含 v3 rotation）、版本号不降级、APK 内容和目标版本，再交给 `PackageInstaller`。首次可能需要“安装未知应用”权限；不覆盖 Google Play 安装来源，不做特权安装。
- **通知**：发现 OASX 前端或 OAS 本体可用更新时写入 `update` 类通知记录，即使通知总开关关闭；记录带对象、版本、构建、发行说明、来源和目标。OASX 更新点击进入 `/settings/aboutview`；OAS 本体更新点击进入 Home 菜单下的 `/updaterview`，目标不随实例或主机变化；点击不直接安装。
- **保留与删除**：更新和公告记录从创建时间起保留 6 个自然月，到期在启动恢复、接收常驻通知、打开通知中心、回读/回写时整条删除；不提供用户删除按钮或控制器删除路径。其他通知类别仍在当前进程内保留。
- **OAS 本体更新**：`app/lib/ui/update/oas_update_view.dart` 在 Home 菜单下的 `/updaterview` 提供独立页面；OASX 只保留一份 OAS 服务端更新，不按实例或主机拆分，路由和状态不带实例或主机参数。`app/lib/state/update/oas_update_state.dart` 定义 `OasUpdateSource` 投影契约。当前默认实现 `UnavailableOasUpdateSource` 明确显示不可用，不伪造版本、进度或成功状态。

## 失败恢复

| 失败 | 行为 |
|---|---|
| 清单无法读取或签名不通过 | 当前版本继续运行，不下载、不安装；更新面板给出错误和重试；可回退到其他源。 |
| 产物大小、SHA-256 或签名不通过 | 清理下载文件，保留当前版本；重试时重新下载。 |
| 下载中断 | 保留可续传部分和阶段；下次检查/重试使用 Range 续传；关闭面板不取消。 |
| 磁盘空间不足 | 下载前失败并给出空间错误，不写入半成品。 |
| Windows 替换失败 | helper 恢复备份目录并保留日志；下次启动按实际版本确认。 |
| Android 签名不一致、降级或包名不符 | 在系统安装弹窗前拒绝，不交给安装器；提示需要正确签名的新包或重新安装。 |
| Android 用户在系统确认框取消 | 回到可重新安装状态，不当作安装成功。 |
| 安装结果未知 | 不显示成功，不自动重装；下次启动按实际安装版本确认。 |
| 镜像同步失败 | 官方 Release 保持不变，不撤回正式版本；重跑 `mirror` 幂等。 |
| 回滚后客户端仍能选到撤回版本 | `rollback` 校验失败并拒绝完成，需继续处理镜像或清单。 |

## 代码质量管理体系

本次更新域与发布域的检查、守卫和 CI 挂载方式已在 `docs/openspec/changes/release-and-update/design.md` 的“代码质量管理体系”一节登记。要点：

- 生成物与清单：`release.py` 生成 `appcast.xml`、`release.json` 与 detached signature；测试用固定 fixture 验证可复现性，不手改生成物。
- 架构守卫：`app/test/arch/import_direction_test.dart` 与 `app/test/arch/update_boundary_test.dart` 约束状态/UI 分层、关于页与更新面板隔离、更新域不直接操作通知删除。
- 自动化测试：Flutter 测试覆盖 U1–U6 与 N1–N8；Python `unittest` 覆盖 R1–R3 的草稿、回读、渠道隔离、镜像时机与回滚选版；测试在现有 `ci.yml` 的 `test` job 中运行。
- 发布工作流：标签工作流只调用唯一 Python 入口；必需产物、清单和签名全部回读通过才转正式，正式后才同步镜像。
- 验证矩阵与未运行项：见 `docs/openspec/changes/release-and-update/design.md`；平台人工记录见 `docs/testing/release-and-update-windows.md` 与 `docs/testing/release-and-update-android.md`。

## 已知限制

- **OAS 真实接入**：当前 `app/lib` 没有 OAS 传输层、连接状态和 `Update` 主题 schema，`hasCredentialsProvider` 仍返回 false，登录/引导页仍是占位；因此 OAS 本体更新只能显示不可用，不能触发真实检查、更新或重启。通知和路由已为单个 OAS 服务端预留，但真实推送未接入。
- **真实发布密钥与 CI**：本地没有生产 Android keystore、Ed25519 私钥和 GitHub/Gitee/GitCode 凭据；本变实验证的是脚本假服务测试、构建和本地可用设备记录，不能代替一次真实标签发布。
- **镜像和公开站**：Gitee / GitCode 镜像的 API、配额和实际回读尚未用真实仓库验证；自有公开站、公共镜像站点和 GitHub API 兜底尚未接线。
- **作者 Bilibili 地址**：`kOasxAuthorBilibiliUrl` 仍是占位 `https://space.bilibili.com/`，发布前替换。
- **其他平台**：macOS、Linux、Web 和 iOS 的客户端更新按原计划留待后续变更；MSIX 只保留手动工作流。
