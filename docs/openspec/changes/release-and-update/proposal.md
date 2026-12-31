# Proposal

## Why

OASX 里的“更新”实际包含两个对象：OAS 本体更新由 OAS 的更新流程驱动，OASX 前端更新是客户端自己的跨平台安装与更新。这里说的 OAS 本体更新只指 OAS 服务端整体更新，不是某个 OAS 实例或主机的更新；OASX 只保留一份该更新对象。两者的数据源、执行方、重启对象、失败恢复和入口都不同，但改造前仓库只有一个 `ui/home/updater_view.dart` 占位页，规划文档也只把它们写在同一个功能枝下，没有记录为两个独立界面。继续按一个界面、一套状态推进会把两个对象的版本、进度和动作混在一起；先开更新域，把两个对象、OAS 更新页面与 OASX 更新面板和各自边界固定下来。

平台更新机制本来就不统一，未来还会增加哪些平台也无法事先确定，因此 OASX 前端更新不按“一个库覆盖所有平台”来设计。本次只实现并验收 Windows 与 Android。共享层定义与平台无关的更新流程和契约；macOS、Linux、Web 与 iOS 的客户端更新不在本次实现及验收范围内，后续平台各自按原生机制扩展，不要求改变共享契约。

发布侧同样存在时机问题：标签推送直接创建正式 Release、Android release 使用 debug 签名、构建号依赖线上最新 tag 加一，会让自更新在安装前就遇到不可信的产物。本变更把唯一 Python 发布入口、草稿/正式/镜像时机、签名清单和回滚验证一并落地。

## What Changes

- 新增更新域，按更新对象拆成 OAS 本体更新页面和 OASX 前端更新面板，配两套独立状态，不合并成一个更新界面：
  - **OAS 本体更新**：建立 `OasUpdateSource` 投影契约和独立页面，固定在 Home 菜单的 `/app/updaterview`；OASX 只保留一份 OAS 服务端更新，一次更新覆盖整个服务端，不按实例或主机拆分，路由和状态不接收实例或主机参数；状态以 OAS 的 `Update` 主题为准，OASX 不自行推断或替换 OAS 本体。当前 `app/lib` 没有 OAS 连接层和 `Update` 主题，默认实现明确显示不可用；真实 OAS 检查/更新/重启和推送入库待连接层落地后补。
  - **OASX 前端更新**：本变更实现 Windows 与 Android 客户端自身的更新，使用自有分发渠道，不接入 Google Play 更新。Windows 使用自建 appcast 适配器、共享下载器和 PowerShell helper；Android 使用自建 `release.json` 适配器和系统 `PackageInstaller`。macOS、Linux、Web 和 iOS 客户端更新留待后续变更。
- 不引入 `auto_updater`、`app_self_update` 或 `ota_update`，不做差分更新；OASX 客户端一律下载完整包并按平台、架构、渠道匹配产物。清单使用 Ed25519 签名，客户端校验产物和清单。
- 两个更新界面使用独立入口、独立状态、独立动作和独立失败展示；更新通知与徽章必须带更新对象，OAS 本体提示标明 OAS 对象。
- 在“设置 → 关于”落地独立页面和 Windows / Android 更新面板，展示当前版本、实时更新行、自动检查更新、给 OAS 点 Star 和原作者信息（Bilibili、GitHub）；检查、下载、校验与安装行为按共享更新状态机运行。自动检查发现可用且未忽略的更新、界面空闲时直接打开更新面板；不空闲时不打断。手动检查发现可用更新打开面板，已是最新或没有可用更新的失败只给轻提示；已有可用更新时检查失败不清除缓存。下载并校验完成后主按钮变为可点击的“更新”。只要更新面板打开就显示指向 OAS 的 Star 动作。
- 只要发现可用更新就写入通知中心的更新存储，不依赖通知开关；通知卡片移除删除按钮，公告和更新保留 6 个自然月，到期自动删除整条记录，其余类别仍只在当前进程内保留。通知条目必须带更新对象、版本、构建、发行说明和目标，不能在通知点击里直接安装；OAS 本体更新目标固定为 `/app/updaterview`，不随实例或主机变化。
- OAS 本体更新页落在 `ui/update/`，并接回 Home 菜单的 `/app/updaterview` 入口；旧通用 `ui/home/updater_view.dart` 占位不恢复。
- 实现唯一 Python 发布入口 `app/tool/release.py`，提供草稿、版本写入、上传回读、正式化、镜像和回滚子命令；标签推送只创建草稿，Windows 与 Android 必需产物全部上传并回读、清单签发后才转正式；正式发布后才可选同步 Gitee / GitCode，镜像失败不回滚官方 Release，重跑幂等。发布脚本自动化测试覆盖 R1–R3 并接入现有 CI。
- 更新 Android release 签名配置，固定发布签名并拒绝 debug key；Windows appcast 与 Android `versionCode` 接入共同的 UTC+8 单调构建号。
- 同步 `docs/release.md`、`docs/architecture.md`、能力清单、功能结构树和平台验证记录，并在本变更的 `design.md` 单列“代码质量管理体系”。

## Capabilities

### New Capabilities

- `oas-update`: OAS 本体更新的独立页面、投影契约、不可用态、通知目标与后续真实接入边界。
- `app-release-update`: 本次 Windows 与 Android 的 OASX 前端更新、检查、校验、安装、失败恢复、通知目标与更新提示；其他平台由后续变更覆盖。
- `release-pipeline`: Windows 与 Android 的唯一发布入口、草稿/正式/镜像时机、签名清单、构建号、回滚与发布脚本测试。

### Modified Capabilities

无。当前归档规范目录为空。

## Impact

- `app/lib/ui/update/`、`app/lib/state/update/`、`app/lib/update/`：OAS 更新页面、OASX 更新面板、独立状态、共享更新契约和平台适配；Home 菜单的 `/app/updaterview` 入口指向新的 OAS 本体更新页，旧通用 `app/lib/ui/home/updater_view.dart` 占位不再保留。
- OAS 连接层：本变更只建立读取契约和不可用态；真实 `Update` 主题接入和动作转发需要独立变更，未完成前不能声称 OAS 更新可用。
- 发布依赖：`app/tool/release.py`、`app/tool/tests/test_release.py`、`.github/workflows/release-create.yml`、`release-windows.yml`、`release-android.yml`；MSIX 工作流改为手动，Web 部署不在客户端更新链路内。
- 设置页：将现有“关于”分区改为独立页面，增加版本、实时更新行、检查更新、自动检查、Star、原作者 Bilibili/GitHub 信息；自动检查和手动检查发现更新时打开面板（自动检查需空闲），已是最新或没有可用更新的失败只给轻提示，更新状态来自共享层，不复制平台逻辑。
- 通知域：更新条目需要携带更新对象、版本、构建、发行说明与目标，发现可用更新就写入通知存储；移除通知卡片删除入口，公告与更新改为 6 个自然月自动过期并删除整条记录，相关通知域文档与测试一并修订；存储经 `store/store.dart` 门面。
- 文档：更新域与 OAS 页面、OASX 面板的关系，能力清单、功能结构树、发布约定和验证矩阵同步更新。
- 测试与验收：更新状态机、下载/安装闸门、发现即入库、身份去重、通知保留与清理、点击回跳、Windows / Android 平台适配器和发布脚本分别建立自动测试或可重复脚本证据；Windows 桌面与 Android 模拟器/设备实际跑过的结果写入 `docs/testing/`，不能用单个平台结果代替另一个平台验收。真实 OAS 更新、真实发布密钥/镜像和生产环境不在已有设备证据时不得写成通过。
