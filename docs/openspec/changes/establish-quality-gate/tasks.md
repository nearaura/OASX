# Tasks

## 1. 修复测试基线

- [x] 1.1 将参数测试改用跨平台夹具路径，并断言已知字段能够正确解析。按验证矩阵在 Ubuntu 运行该测试。
- [x] 1.2 用真实应用行为的最小回归替换计数器模板测试。按验证矩阵在 Ubuntu 跑全量 Flutter 测试，并记录结果。

## 2. 补齐代码结构测试

- [x] 2.1 在 `test/arch/import_direction_test.dart` 加入 ui 内部分层规则：`ui/themes/` 与 `ui/common/` 为底层，业务域不得被底层反向引用。
- [x] 2.2 加入 `ui/` 下不得引用 `dart:io` 的规则，并确认现有 `app_theme.dart`、`frame_clock.dart` 等调用是否要走平台封装。
- [x] 2.3 加入纯 `export` 转发文件检查，登记 `ui/themes/theme.dart` 为唯一允许的出口白名单。
- [x] 2.4 运行 `flutter test test/arch`，确认新增三条规则生效且没有历史遗留违规。

## 3. 把纠偏落成 lint

- [x] 3.1 在 `app/analysis_options.yaml` 启用需要强制的 lint 规则，每条对应一个已发生过的错误写法。
- [x] 3.2 用 `// ignore` 处理存量违规，单点标注并写明原因，不整文件豁免。（本次无存量违规；`unawaited_futures` 有 2 处，未启用）
- [x] 3.3 运行 `flutter analyze --no-fatal-infos`，确认 error 与 warning 为零。

## 4. 接入 CI 检查

- [x] 4.1 `changes` 输出 `app_files` 与 `full_format`，`analyze` 加入 Dart 格式检查、结构测试与 lint，`test` 删除 `continue-on-error`。
- [x] 4.2 加入固定名称 `CI OK` 的 `always()` 汇总 job，覆盖 `changes` 失败、应用检查失败/跳过/取消与纯文档跳过。
- [x] 4.3 同步 `CONTRIBUTING.md`、`docs/architecture.md` 验证矩阵和 `docs/testing/` 的检查口径。
- [ ] 4.4 核验应用改动通过、应用改动失败、纯文档改动跳过 Flutter 三种 PR 的汇总结果。记录每种情形的提交与运行链接。

## 5. 核验合并保护

- [ ] 5.1 由有权限的维护者核对直接提交流程与外部 PR 审批，确认分支规则范围，并为 `solana` 登记实际显示的 `CI OK` 必需检查。用真实 PR 确认失败结果会拦合并，纯文档 PR 可以满足检查要求。
- [ ] 5.2 将实际检查、结果和覆盖范围写入 PR 验证表。检查各场景的证据链接，以及仍需维护者操作的项目。

## Workflow follow-up

- 行为与分支规则验收通过后，按 OpenSpec 流程归档。
