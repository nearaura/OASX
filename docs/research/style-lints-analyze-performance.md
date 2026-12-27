# style_lints 静态检查性能调研与 CLI 方案

调研日期：2026-12-27。本文记录 `style_lints` 分析慢的根因、各方案实测数据，以及已落地的 `dart run style_lints` CLI 设计。正式检查命令以 [CONTRIBUTING.md「常用检查」](../../CONTRIBUTING.md#常用检查) 为准；本文命令用于调研和说明实现。本地执行约定：`flutter analyze` 一律带 `--no-plugins`，8 条自定义规则由 `dart run style_lints` 执行；CI 保持默认带插件的完整 `flutter analyze`。2026-12-27 补充：ByteStore 磁盘缓存实测（§2.4）、社区方法（§4.1），CLI 已接入 `EvictingFileByteStore`。

## 1. 结论

- `flutter analyze` 慢的主因不是依赖包数量，而是 `app/analysis_options.yaml` 挂载的 `style_lints` analyzer 插件：每次运行都要起独立插件进程、重建一份分析上下文，并跨进程回传诊断。关掉插件后 `flutter analyze --no-pub --no-plugins` 只要 12.8~15.3s。
- 本地 `flutter analyze` 一律带 `--no-plugins`；`style_lints` 的 8 条规则本地改由同规则、不启插件进程的 CLI `cd app && dart run style_lints` 执行。`app/analysis_options.yaml` 的 `plugins.style_lints.diagnostics` 保留为规则开关与严重度配置（CLI 读取），CI 与 IDE 仍按默认配置加载插件。
- 常驻分析服务器方案（`dart_analysis_daemon`，简称 dana）热态 1.5~2s，但实测**未加载 `style_lints` 插件**，且常驻 1.5~2GB，16GB 机器上暂不采用。
- 磁盘缓存：`dart analyze` 内部有 `ByteStore` 解析缓存（`~/.dartServer/.analysis-driver`），公开的 `AnalysisContextCollection` 默认用内存版；CLI 改用 `AnalysisContextCollectionImpl(byteStore: EvictingFileByteStore)` 并已接入（缓存目录 `.dart_tool/style_lints/analysis_driver`，上限 512MB）。实测热单查 9.5~9.8s、热全量 23.8s、冷首次 53.1s（建 106.6MB 缓存），见 §2.4。**需要自定义命令 `dart run style_lints`，`flutter analyze` 用不上这个入口**。
- 诊断结果级缓存（按文件 hash 跳过）收益有限：只要有 1 个业务文件改动，仍需 20~30s 解析其依赖闭包。暂不实现。
- 16GB 机器上真正吃内存的是 IDE 自带的 analyzer（调研时 3 个 Zed 窗口 + 1 个 VS Code 共 8GB+），批量跑检查前先关掉不用的窗口。

## 2. 实测基线

环境：Windows，Flutter 3.50.1 / Dart 3.14.0，16GB 内存；隔离 worktree `feat/style-lints-cli`，基线 `origin/solana` @ `68af86e`。

### 2.1 `flutter analyze`

| 场景 | 耗时 |
|---|---|
| 主树 `flutter analyze --no-pub`（带插件，冷 / 热） | 125.7s / 109.7s |
| 主树带插件再次测量（波动） | 109.7s / 51.3s |
| worktree 带插件 `flutter analyze --no-pub` | 108.0s |
| worktree 带插件 `flutter analyze --no-pub --no-fatal-infos`（升级 analyzer 14.7.0 后） | 78.5s，0 issues |
| `flutter analyze --no-pub --no-plugins` 全量 | 主树 12.8s；worktree 15.3s |
| `flutter analyze --no-pub --no-plugins lib/main.dart` | 12.5s（analyzer 内部 8.9s） |
| `flutter analyze --no-pub --no-plugins lib/store` | 7.4s（analyzer 内部 3.9s） |
| `flutter analyze --no-pub --no-fatal-infos lib/_dana_probe.dart`（探针含中文） | 63.9s，报出 `no_hardcoded_chinese` |

51.3s 那次的协议时间线（`--protocol-traffic-log`）：

| 时间段 | 内容 |
|---|---|
| 0–0.3s | analysis_server 启动 |
| 0.3–4.06s | 插件目录 `pub upgrade`，3.75s |
| 4.18–11.69s | 复用已有 `plugin.aot` 并启动插件进程，7.5s |
| 11.69–14.18s | server 侧核心分析结束，约 12.8s 对应 `--no-plugins` |
| 14.18–37.43s | 插件独立执行 `analysis.setContextRoots`，23.3s |
| 37.58–51.27s | 374 个文件诊断跨进程回传，13.7s |

`flutter analyze --watch`（worktree）：常驻后首次 3.26s（仅 9 个脏文件），新增文件秒级增量响应；但每个 worktree 一套进程树约占 635MB（flutter_tools 163 + analysis_server 403 + 插件 pub upgrade 69），多套并发会互抢 CPU，实测两套叠加时首次分析卡到 3 分钟未完成。

### 2.2 自写 CLI `dart run style_lints`（无缓存）

全量 403 个文件（`lib` + `test`）：

| 轮次 | 内部 analyze | 进程总耗时 |
|---|---|---|
| 1 | 35.4s | 38.4s |
| 2 | 42.0s | 45.3s |
| 3 | 37.0s | 39.2s |
| 4 | 48.0s | 51.3s |

逐文件 resolve 分布（bench 脚本，403 文件合计 44.6s）：

| 文件 | resolve 耗时 |
|---|---|
| `lib/app.dart` | 32.4s（触发路由/依赖全量解析） |
| `test/arch/feedback_boundary_test.dart` | 5.0s |
| `lib/store/blob_store/blob_store_web.dart` | 1.1s |
| 其余 400 个文件合计 | 约 6.1s |
| 建 context | 0.4s |

模拟“缓存全命中、只剩指定文件要 analyze”（直接传路径）：

| 场景 | 进程总耗时 | 内部 analyze |
|---|---|---|
| `--help`（启动基线） | 2.0s | — |
| 1 个 `lib/main.dart` | 29.9s | 27.7s |
| 1 个 `lib/ui/skeleton/skeleton.dart` | 31.4s | 29.1s |
| 1 个 `lib/store/store.dart` | 21.4s | 19.3s |
| 1 个 `lib/app.dart` | 32.4s | 30.4s |
| 3 个（main + skeleton + store） | 26.8s | 24.6s |
| 2 个探针文件（仅 import `flutter_test`） | 14s | 约 9s |

内存峰值（403 文件那轮）：WorkingSet 1950MB / Private 1943MB，跑完即释放。

### 2.3 `dart_analysis_daemon`（dana 0.2.0）

| 场景 | 总耗时 | session 内 elapsedMs |
|---|---|---|
| 冷 session `--files lib/main.dart` | 13.5~20.3s | 261 |
| 热 `--files lib/main.dart` | 1.91s | 17 |
| 热 `--files lib/app.dart` | 2.03s | 152 |
| 热 `--files lib/ui/skeleton/skeleton.dart` | 1.66s | 98 |
| 首次 `--mode full`（414 文件） | 28.4s | 26716 |
| 二次 `--mode full` | 1.5s | 4 |

内存（单 root 常驻）：analyzer 进程 WorkingSet 1.39~1.98GB / Private 1.40~1.98GB，dana serve 约 76MB。多根池 `DANA_MULTI_ROOT=1` 下第二个 root 被拒绝（exit 75，`pool-admission-denied` / `memory-pressure`），未另起 analyzer。

关键问题：探针 `lib/_dana_probe.dart`（含中文字符串）在 dana 下只报原生 `prefer_const_declarations`，等待 60s、`--mode full` 后仍无 `no_hardcoded_chinese`，进程树中也没有 `plugin.aot`；同一文件用 `flutter analyze` 能正常报出插件诊断。因此 dana 当前只能替代 `flutter analyze --no-plugins` 的原生 lint 层，不能替代 `style_lints` 守卫。

### 2.4 ByteStore 磁盘缓存实测

用 `AnalysisContextCollectionImpl(byteStore: FileByteStore(dir))` 跑 bench（`lib/main.dart` 单文件与全量 403 文件）：

| 场景 | 无缓存 resolve | 有 ByteStore 热缓存 resolve | 进程总耗时（bench 脚本） |
|---|---|---|---|
| 单查 `lib/main.dart` | 29.2s | 6.5~7.0s（5919 次读全命中） | 15.5s（含脚本启动约 7.5s） |
| 全量 403 文件 | 44.6s | 15.8s（7454 次读全命中；`app.dart` 6.9s、`feedback_boundary_test.dart` 1.0s） | 24.3s（含脚本启动约 7.8s） |

缓存大小（实测）：单文件闭包 5,921 个文件 / 86MB；全量 7,858 个文件 / 107MB（平均 14KB/文件，最大 6.9MB）。对照现有 `%LOCALAPPDATA%\.dartServer\.analysis-driver`：342,175 个文件 / 3.4GB（多项目长期积累）。首次冷跑会把缓存写盘（约 8s）；热跑只写 1~2 个条目。

实现要点：cache 目录必须先创建（否则 `FileByteStore` 静默不写）；Windows 上 `flush()` 是 no-op，退出前轮询 `pendingWriteCount` 归零；实测偶发 7~8 个 `failedWriteCount`，读仍全命中；可用 `EvictingFileByteStore(dir, maxSizeBytes)` 限制大小。

接入 CLI 后实测（`EvictingFileByteStore`，上限 512MB，缓存目录 `.dart_tool/style_lints/analysis_driver`）：

| 场景 | 内部 analyze | 进程总耗时 | 缓存 |
|---|---|---|---|
| 首次冷全量（建缓存） | 50.9s | 53.1s | 7,857 文件 / 106.6MB |
| 热全量 403 文件 | 21.5s | 23.8s | — |
| 热单查 `lib/main.dart` | 7.4s | 9.5s | — |
| 热单查 `lib/ui/skeleton/skeleton.dart` | 7.7s | 9.8s | — |

探针验证（接入后）：`no_hardcoded_chinese`、`test_file_naming`、`avoid_long_pump` 仍正确触发，退出码 1，5.3s。

## 3. 根因

1. **插件冷启动固定成本**：`flutter analyze` 每次 `server.start()` → `waitForAnalysis()` → `server.dispose()`，不跨进程复用；插件目录每次 `pub upgrade`，插件独立进程再建一次完整 `AnalysisContextCollection`，诊断逐条回传。
2. **类型解析成本**：analyzer 解析 Flutter SDK、约 224 个依赖包和 403 个文件本身就需要时间；`lib/app.dart` 通过 `app_router` 拖入全部页面，首个 resolve 它的请求承担 32.4s 全量解析；单个真实业务文件的 import 闭包已接近全量，所以单查 `skeleton.dart` 仍要 29s。
3. **默认没有跨进程解析缓存**：`AnalysisDriver` 的内存缓存（`AnalysisCache`）只在进程内有效，`ResolvedUnitResult` 绑定 `AnalysisSession`，没有公开的序列化 API；公开的 `AnalysisContextCollection` 默认用 `MemoryByteStore`。但 `dart analyze` 内部走 `ByteStore` 磁盘缓存（`~/.dartServer/.analysis-driver`），用 `AnalysisContextCollectionImpl(byteStore:)` 可以启用（见 §2.4）。
4. **官方建议**：Dart 文档建议内存小于 16GB、或 monorepo 超过 10 个 `pubspec.yaml` / `analysis_options.yaml` 时不要使用 analyzer 插件。一天十几个 worktree 正好落在该建议范围内。

## 4. 方案对比

| 方案 | 速度 | 内存 | 含 8 条规则 | 结论 |
|---|---|---|---|---|
| `flutter analyze`（插件） | 78.5~125.7s（波动） | 峰值数 GB，跑完释放 | 是 | CI 保留默认完整检查；本地不采用（本地统一带 `--no-plugins`） |
| `flutter analyze --no-plugins` | 12.8~15.3s | 峰值数 GB，跑完释放 | 否 | 本地原生 lint 入口 |
| 自写 CLI `dart run style_lints`（无缓存） | 全量 35~48s；单查真实文件 20~31s | 峰值 1.9GB，跑完释放 | 是 | 已落地；现默认启用 ByteStore（见下一行） |
| 自写 CLI + ByteStore 磁盘缓存 | 热全量 23.8s；热单查 9.5~9.8s；冷首次 53.1s（建 106.6MB 缓存） | 峰值 1.9GB，跑完释放；磁盘 107MB/项目 | 是 | **已落地**：默认启用 `EvictingFileByteStore`（上限 512MB）；本地 8 条规则入口 |
| `flutter analyze --watch` | 首次 3.26s，增量秒级 | 单 worktree 约 635MB，常驻 | 是 | 仅适合单 worktree 常驻；多 worktree 内存叠加，AI 每次调用都是新进程，不适用 |
| dana（常驻 analysis server） | 冷 13.5~20.3s；热 1.5~2s | 常驻 1.5~2GB | **实测未加载插件** | 暂不采用；等插件加载问题解决后再评估 |
| 诊断结果级缓存（按文件 hash） | 全命中 2~4s（推算）；有改动仍 20~30s | 峰值同 CLI | 是 | 暂不实现 |
| `fast_linter 0.2.0` | AST-only，无类型解析 | — | 仅纯 AST 规则 | 无类型感知、无缓存，不适合 |
| `saropa_lints` | 固定规则集 + custom_lint / 插件 | — | 否（规则固定，自定义规则为付费服务） | 只能借鉴其 `IncrementalAnalysisTracker` 文件 hash 缓存思路 |
| `falcon`（Rust） | 4.4~5.5× 快于 `dart analyze` | — | 否（固定 546 条规则） | 不支持自定义规则 |

没有找到同时满足「自定义规则 + 类型感知 + 本地结果缓存 + 非 analyzer 插件 CLI」的现成库。

### 4.1 社区方法与适用性

| 方法 | 做法 | 效果 | 适用性 |
|---|---|---|---|
| ByteStore 磁盘缓存 | `AnalysisContextCollectionImpl(byteStore: FileByteStore/EvictingFileByteStore)`；`dart analyze` 默认写 `~/.dartServer/.analysis-driver` | 实测单文件 resolve 29s→6.5~7s，全量 44.6s→15.8s；接入 CLI 后热单查 9.5~9.8s、热全量 23.8s；不常驻内存 | **已落地到 CLI**（需自定义命令） |
| 升级 Dart SDK 吃 analyzer 修复 | Dart 3.12+ 修 search index 5.9%、prefix import 9% 与 500MB、缓存恢复 O(n²)；3.11.1 修 workspace 回归 | 已是 Dart 3.14，已具备 | 已具备 |
| Windows Defender 排除 | 排除 `.dartServer`、`Pub\Cache`、项目目录 | 官方 troubleshoot 建议；本机实时保护已关，无收益 | 不适用 |
| `analysis_options.yaml` 排除生成物 | 加 `**/*.g.dart` 等 exclude | 生成物仅 4 个、约 75KB（最大 `pet_unicode_data.g.dart` 35KB），收益接近 0 | 不适用 |
| pub workspace | 多包 monorepo 合并成一个 analysis context | 只有 `app` 一个包，不适用 | 不适用 |
| `dart analyze --cache=<dir>`（隐藏） | 指定缓存目录做冷热基准 | 测量工具，不是提速本身 | 测试用 |
| 常驻（dana / `--watch` / IDE bridge） | 保持 analysis server 常驻 | 热态 1.5~2s，但常驻 1.5~2GB，dana 未加载插件 | 暂缓 |
| CFE（`dart compile kernel`） | 编译器前端替代 analyzer 做类型检查 | 快，但拿不到 `staticType`/element，跑不了 8 条规则 | 不适用 |

缓存存储大小：单文件闭包 86MB（5,921 文件）；全量 107MB（7,858 文件，平均 14KB，最大 6.9MB）；CLI 实测缓存 106.6MB（7,857 文件，目录 `.dart_tool/style_lints/analysis_driver`）；现有 `.dartServer/.analysis-driver` 3.4GB（342,175 文件，多项目积累）。每个 worktree 独立一份 15 个约 1.6GB；CLI 用 `EvictingFileByteStore` 限 512MB，后续可评估全局共享目录（ByteStore key 以内容 hash 为主，跨 worktree 是否命中需实测）。

## 5. 已落地的 CLI 实现

分支 `feat/style-lints-cli`，worktree `D:/Project/OASX-worktrees/feat/style-lints-cli`。决策：本地 `flutter analyze` 一律带 `--no-plugins`，8 条规则本地走 CLI；CI 保持默认的 `flutter analyze --no-fatal-infos`（带插件）。插件入口 `packages/style_lints/lib/main.dart` 与 `app/analysis_options.yaml` 的 `plugins:` 段保留（后者作为 CLI 读取的规则开关与严重度配置，CI 与 IDE 仍加载插件）。

### 5.1 文件结构

```text
app/
├─ pubspec.yaml                         # analyzer 14.7.0；dev 依赖加 style_lints path
└─ .dart_tool/style_lints/analysis_driver/   # 运行期生成的解析缓存（不提交）
packages/style_lints/
├─ pubspec.yaml                         # executables: style_lints；加 path、yaml 依赖
├─ bin/
│  └─ style_lints.dart                  # CLI 入口
├─ lib/
│  ├─ main.dart                         # 插件入口（未改）
│  └─ src/cli/
│     ├─ runner.dart                    # 参数、配置、ByteStore 缓存、建 context、遍历、输出
│     ├─ rule_context.dart              # CliRuleContext
│     ├─ diagnostic_collector.dart      # StyleLintDiagnostic、DiagnosticCollector
│     └─ ignore_info.dart               # IgnoreInfo
└─ test/
   └─ cli_ignore_info_test.dart         # ignore 解析单测
```

### 5.2 重要类与职责

| 文件 | 类/函数 | 一句话职责 |
|---|---|---|
| `bin/style_lints.dart` | `main` | 调 `runStyleLintsCli(args)` 并把返回值设为退出码。 |
| `lib/src/cli/runner.dart` | `runStyleLintsCli` | 解析参数、读 `analysis_options.yaml`、建带 `ByteStore` 的 `AnalysisContextCollectionImpl`、逐文件取 `ResolvedUnitResult` 并跑 8 条规则，输出诊断与退出码。 |
| `runner.dart` | `_openAnalysisCache` | 在 `.dart_tool/style_lints/analysis_driver` 建缓存目录并返回上限 512MB 的 `EvictingFileByteStore`。 |
| `runner.dart` | `_waitForCacheWrites` | 退出前轮询 `pendingWriteCount` 归零（上限 30s），确保 Windows 下缓存写完。 |
| `runner.dart` | `_Args` / `_RuleConfig` | CLI 参数结果；`plugins.style_lints.diagnostics` 的启用与 severity 覆盖。 |
| `runner.dart` | `_analyzeFile` | 对单个文件创建 registry、context、collector，注册所有规则并遍历一次 AST。 |
| `runner.dart` | `_createRules` | 构造 8 条 `AnalysisRule` 实例：`CommentDocPointerRule`、`PreferExuiChainRule`、`NoHardcodedChineseRule`、`NoHardcodedSubmenuColorsRule`、`NoCachedTranslationRule`、`PreferSliderDraftRule`、`AvoidLongPumpRule`、`TestFileNamingRule`。 |
| `lib/src/cli/rule_context.dart` | `CliRuleContext implements RuleContext` | 用 `ResolvedUnitResult` 提供真实 `libraryElement`、`typeProvider`、`typeSystem`，以及 `RuleContextUnit`（`MemoryResourceProvider` 造 `File`）。 |
| `lib/src/cli/diagnostic_collector.dart` | `StyleLintDiagnostic` | 保存一条违规的 path、line、column、severity、code、message，并格式化为 `path:line:col - severity - code - message`。 |
| `diagnostic_collector.dart` | `DiagnosticCollector implements DiagnosticListener` | 接住规则的 `reportAtNode` 回调，按行号套用 ignore，生成 `StyleLintDiagnostic`。 |
| `lib/src/cli/ignore_info.dart` | `IgnoreInfo` | 解析 `// ignore:`、`// ignore_for_file:`（含行尾与逗号分隔），按规则名和行号判断是否豁免。 |
| `test/cli_ignore_info_test.dart` | 4 个单测 | 覆盖下一行 ignore、整文件 ignore、行内 ignore、`style_lints/` 前缀。 |

### 5.3 耦合接口

- `runStyleLintsCli` → `_resolveTargets` 得到默认 `lib`、`test` 或传入路径 → `AnalysisContextCollectionImpl(includedPaths: [app 根], byteStore: _openAnalysisCache(rootPath))` → 对目标文件调 `context.currentSession.getResolvedUnit(path)` → `_analyzeFile`；`finally` 中 `collection.dispose()` 后 `await _waitForCacheWrites(store)`。
- `_analyzeFile` → `CliRuleContext(result: result, reporter: DiagnosticReporter(DiagnosticListener.nullListener, source))`；每条规则设置 `rule.reporter = DiagnosticReporter(collector, source)` 后调 `rule.registerNodeProcessors(registry, context)`；最后 `AnalysisRuleVisitor(registry)` + `result.unit.accept(visitor)` + `visitor.afterLibrary()`。
- `DiagnosticCollector.onDiagnostic` → `lineInfo.getLocation(diagnostic.offset)` → `IgnoreInfo.isIgnored(code, line)` → `severityOverride ?? _severityName(diagnostic.severity)`。
- `runStyleLintsCli` 返回 0（无违规或 `--help`）、1（有违规）、2（路径不存在）。

### 5.4 文件依赖

| 文件 | import / 依赖 |
|---|---|
| `bin/style_lints.dart` | `dart:io`；`package:style_lints/src/cli/runner.dart` |
| `runner.dart` | `dart:io`；`package:analyzer/analysis_rule/analysis_rule.dart`；`package:analyzer/dart/analysis/results.dart`；`package:analyzer/error/listener.dart`；`package:analyzer/src/dart/analysis/analysis_context_collection.dart`；`package:analyzer/src/dart/analysis/file_byte_store.dart`；`package:analyzer/src/lint/linter_visitor.dart`；`package:analyzer/src/string_source.dart`；`package:path/path.dart`；`package:yaml/yaml.dart`；8 个规则文件；同目录 `diagnostic_collector.dart`、`ignore_info.dart`、`rule_context.dart` |
| `rule_context.dart` | `package:analyzer/analysis_rule/rule_context.dart`；`analyzer/dart/analysis/features.dart`；`analyzer/dart/analysis/results.dart`；`analyzer/dart/element/{element,type_provider,type_system}.dart`；`analyzer/error/listener.dart`；`analyzer/file_system/memory_file_system.dart`；`analyzer/workspace/workspace.dart` |
| `diagnostic_collector.dart` | `package:analyzer/diagnostic/diagnostic.dart`；`package:analyzer/error/listener.dart`；`package:analyzer/source/line_info.dart`；`ignore_info.dart` |
| `ignore_info.dart` | 无（纯 Dart） |
| `test/cli_ignore_info_test.dart` | `package:style_lints/src/cli/ignore_info.dart`；`package:test/test.dart` |

### 5.5 用法与输出

```bash
cd app
dart run style_lints                 # 默认扫 lib 和 test
dart run style_lints lib/ui/skeleton/skeleton.dart   # 指定文件或目录
dart run style_lints --verbose       # 额外打印文件数、规则数、内部耗时
dart run style_lints --help
```

- 无违规输出 `No issues found. (403 file(s) in 47998ms)`，退出码 0；
- 有违规逐行打印 `path:line:col - severity - code - message`，最后 `N issue(s) found.`，退出码 1。
- 首次运行会在 `app/.dart_tool/style_lints/analysis_driver` 建解析缓存（7,857 文件 / 106.6MB，上限 512MB，不提交）；之后同一 worktree 复用：热全量约 24s、热单查真实文件约 9.5s。删除缓存或首次运行回到约 53s。

### 5.6 验证记录

| 检查 | 结果 |
|---|---|
| `dart run style_lints --verbose`（worktree app） | 403 文件、8 条规则、35.0~48.0s、0 issues、退出码 0 |
| 接入 ByteStore 后冷全量（首次建缓存） | 内部 50.9s / 总 53.1s；缓存 7,857 文件 / 106.6MB |
| 接入 ByteStore 后热全量 | 内部 21.5s / 总 23.8s，0 issues |
| 接入 ByteStore 后热单查 `lib/main.dart` / `lib/ui/skeleton/skeleton.dart` | 9.5s / 9.8s |
| 接入 ByteStore 后探针 | `no_hardcoded_chinese`、`test_file_naming`、`avoid_long_pump` 触发，退出码 1，5.3s |
| 探针文件 | `no_hardcoded_chinese`、`test_file_naming`、`avoid_long_pump` 均触发；`// ignore:` 生效；退出码 1 |
| `flutter analyze --no-pub --no-fatal-infos`（带插件，升级 analyzer 后） | 78.5s，0 issues |
| `flutter test test/arch` | 51 passed |
| `dart run tool/check_store_boundary.dart` | 退出码 0 |
| `packages/style_lints` 的 `dart analyze` | 0 issues |
| `dart test test/cli_ignore_info_test.dart` | 4 passed |
| `packages/style_lints` 全量 `dart test` | 因 `mount_test` 跑真实工程耗时过长，9 分钟未跑完即停止（未验证） |

注：以上验证在 #37 收紧本地检查规则之前执行；正式流程中本地不跑 `flutter analyze` / `dart analyze`，由 CI 执行，测试走 `dart run testrun`。

## 6. 后续建议

1. **日常本地检查**：`cd app && dart run style_lints <改动文件>`；已默认启用 ByteStore 缓存，热单查约 9.5s、热全量约 24s（首次/删缓存后约 53s）。本地不跑 `flutter analyze` / `dart analyze`；确需运行时 `flutter analyze` 必须带 `--no-plugins`。CI 仍跑默认的 `flutter analyze --no-fatal-infos`（带插件全量检查）。
2. **16GB 机器**：关掉不用的 Zed / VS Code 窗口（调研时 3 个 Zed 窗口 + 1 个 VS Code 的 analyzer 合计 Private 8GB+），再跑批量检查。
3. **dana**：先解决 `style_lints` 插件未加载的问题（查 `server.pluginError` / `plugin.error` 或提 issue）；常驻 1.5~2GB，多根池在内存紧张时会直接拒绝加入（exit 75）。
4. **ByteStore 磁盘缓存**：已接入 `runner.dart`（`EvictingFileByteStore`，上限 512MB，目录 `.dart_tool/style_lints/analysis_driver`，退出前轮询 `pendingWriteCount` 归零）。可选后续：全局共享缓存（跨 worktree 命中需实测）。`flutter analyze` 不暴露这个入口，用不上此缓存；诊断结果级缓存（按文件 hash 跳过）仍不做。
5. **已同步**：CONTRIBUTING「常用检查」已加入 `dart run style_lints` 并规定本地 `flutter analyze` 必须带 `--no-plugins`；本地守卫（`.agents/hooks/rules.json`）拦截不带 `--no-plugins` 的 `flutter analyze`；CI 保持默认的 `flutter analyze --no-fatal-infos`（带插件）。`packages/style_lints` 的 `mount_test` 全量测试本地未跑完，由 CI 执行。

## 7. 参考资料

- `dart_analysis_daemon` 0.2.0：<https://pub.dev/packages/dart_analysis_daemon>、<https://github.com/fluttercandies/dart_analysis_daemon>
- `fast_linter` 0.2.0：<https://pub.dev/packages/fast_linter>、<https://github.com/ryota0624/fast_linter>
- `saropa_lints`：<https://pub.dev/packages/saropa_lints>、<https://github.com/saropa/saropa_lints>
- `custom_lint`：<https://pub.dev/packages/custom_lint>
- `falcon`：<https://dart-falcon.jacobdevelops.com/>
- Dart 自定义静态分析（含 analyzer plugin 内存建议）：<https://dart.dev/tools/analysis>
- Dart SDK issue #46914（AnalysisContextCollection 与 ByteStore 磁盘缓存）：<https://github.com/dart-lang/sdk/issues/46914>
- Troubleshoot analyzer performance：<https://dart.dev/tools/analyzer-performance>
