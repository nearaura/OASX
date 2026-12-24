# Spec Delta

## Purpose

为 OASX 的 Windows 与 Android 发版提供唯一、可回读、可回滚的发布链路，并固定“草稿 → 产物验证 → 正式发布 → 可选镜像”的时机。macOS、Linux、Web 和 iOS 的发布不在本能力当前实现范围内。

## ADDED Requirements

### Requirement: 唯一 Python 发布入口

OASX 的标签发布与人工发布 SHALL 只调用 `app/tool/release.py`。该脚本 MUST 支持草稿、版本写入、产物上传与回读、正式化、镜像和回滚；工作流 MUST NOT 再维护第二条独立的版本、签名或正式发布实现。

#### Scenario: 标签触发只走一个入口

- **WHEN** 维护者推送 `v*` 标签
- **THEN** 发布工作流通过 `app/tool/release.py` 的 `ensure-draft`、`stamp`、`upload`、`finalize` 和 `mirror` 完成发布，不调用旧发布脚本创建正式 Release

#### Scenario: 人工发布复用同一入口

- **WHEN** 维护者手工执行发布、镜像或回滚
- **THEN** 使用同一个脚本的对应子命令，并可用 `--dry-run` 查看计划而不修改远端

### Requirement: 标签推送只创建草稿

标签推送 SHALL 只创建或复用草稿 Release，并写入版本、构建号、渠道和 changelog 正文；在 Windows 与 Android 的必需产物全部上传并回读校验通过前，MUST NOT 把草稿转为正式 Release。

#### Scenario: 标签推送

- **WHEN** 维护者推送一个符合 semver 的 `v*` 标签
- **THEN** 远端出现草稿 Release，正文来自 `docs/changelog.md` 对应版本章节，草稿包含版本、构建号、渠道和发布时间元数据；此时没有正式 Release

#### Scenario: 版本记录缺失

- **WHEN** 标签对应的版本在 `docs/changelog.md` 没有章节或正文为空
- **THEN** `ensure-draft` 失败并阻止发布，不创建缺少说明的正式 Release

### Requirement: 必需产物与逐条回读

正式化前 SHALL 校验 Windows 与 Android 的必需产物全部存在，并按附件名、大小和字节内容逐条回读；缺少任一产物、回读不一致或构建失败时 MUST 阻止发布。

#### Scenario: 产物齐全

- **WHEN** Windows zip、Android universal APK 和三个 ABI APK 全部上传且回读一致
- **THEN** 发布流程继续生成清单并进入正式化

#### Scenario: 缺少必需产物

- **WHEN** 任一必需产物没有上传，或上传后的回读内容与本地不一致
- **THEN** 发布流程失败并保持草稿，不生成可被客户端选中的正式更新

### Requirement: 签名清单与构建号

发布过程 SHALL 生成 Sparkle 兼容 `appcast.xml` 和 Android `release.json`，为每个产物写入大小、SHA-256 和 Ed25519 签名，并生成清单的 detached signature；清单和签名 MUST 使用同一构建号、版本、渠道和平台产物。Windows 与 Android SHALL 使用 UTC+8 时间序列生成的共同单调构建号；Android 的 universal 与分 ABI APK MUST 全部使用与清单相同的 `versionCode`，发布构建 MUST 关闭 ABI 版本偏移，CI SHALL 用 `aapt` 逐个校验并在不一致时阻断发布；签名私钥 MUST 只来自本地配置或 GitHub Secrets，不得进入仓库、日志或公开清单。

#### Scenario: Android 分 ABI APK 的构建号一致

- **WHEN** 发布构建产出 Android universal APK 和三个分 ABI APK
- **THEN** 每个 APK 的 `versionCode` 都等于 `release.json` 中的构建号；不一致时发布失败，不生成可被客户端选中的正式更新

#### Scenario: 生成可复现清单

- **WHEN** 构建产物和固定时间/版本输入相同
- **THEN** 生成的 `appcast.xml`、`release.json` 及其签名字节可复现，且清单中的产物摘要与实际文件一致

#### Scenario: 签名不可用

- **WHEN** 发布环境没有可用的 Ed25519 私钥
- **THEN** 正式化失败，不把未签名的清单当作正式更新发布

### Requirement: 正式化后才允许镜像

Gitee / GitCode 是可选的显式镜像，MUST NOT 在草稿或预发布阶段同步；只有 GitHub 正式 Release 完成且目标不是预发布时，才 SHALL 调用镜像同步。镜像必须逐条上传和回读，并在全部校验通过后切换镜像活动清单；镜像失败 MUST NOT 回滚或撤回已完成的 GitHub 正式 Release。

#### Scenario: 正式发布完成

- **WHEN** GitHub Release 已由草稿转为正式，且渠道是 stable
- **THEN** 镜像步骤可选运行，上传产物与清单并回读校验；镜像成功或失败都不改变 GitHub 正式发布事实

#### Scenario: 预发布或内测

- **WHEN** 目标的渠道是 beta 或 Release 是预发布
- **THEN** 不触发公开 Gitee / GitCode 镜像，不推进公开更新源

#### Scenario: 镜像同步失败

- **WHEN** 镜像服务返回失败
- **THEN** 官方 GitHub Release 保持正式，发布工作流记录镜像失败，允许后续幂等重跑

### Requirement: 回滚可验证

回滚 SHALL 撤回目标正式版本，并用与客户端一致的选版逻辑重新读取所有适用源；如果撤回版本仍是客户端可选中候选，或镜像中仍暴露该版本，MUST 拒绝把回滚视为完成。回滚 SHALL 提供 `--dry-run` 查看计划和目标，不修改远端。

#### Scenario: 回滚已验证

- **WHEN** 维护者撤回一个正式版本，且所有适用源都排除了该版本
- **THEN** 使用客户端选版逻辑模拟读取各源后，候选不高于回滚目标，撤回版本不出现在候选中

#### Scenario: 镜像仍暴露撤回版本

- **WHEN** GitHub 已撤回但某个活动镜像仍返回撤回版本
- **THEN** 回滚校验失败，不能宣称回滚完成，需要继续处理镜像

### Requirement: 发布脚本自动测试与令牌隔离

唯一发布脚本 SHALL 有自动测试并接入现有 CI 的 `test` job，测试使用假服务和固定 fixture，MUST NOT 访问真实 GitHub、Gitee 或 GitCode；使用哨兵令牌验证令牌不进入公开清单、日志或错误信息。测试至少覆盖发布时机矩阵 R1–R3：草稿只创建草稿、必需产物与签名验证、正式发布后才镜像、预发布跳过镜像、镜像失败不回滚、重跑幂等、回滚选版和渠道隔离。

#### Scenario: CI 运行发布测试

- **WHEN** 仓库根目录运行 `uv run --locked python -m unittest discover -s app/tool/tests -p "test_*.py"`
- **THEN** 发布脚本测试在假服务上运行并通过，不要求真实镜像令牌

#### Scenario: 令牌泄露检查

- **WHEN** 测试使用哨兵令牌执行发布或镜像步骤
- **THEN** 公开清单、日志和错误信息中不出现该令牌
