---
name: testrun
description: Run and write tests for nearaura/OASX with the repo's testrun tool (incremental cache + hottest warm workers). Use when verifying code changes, running focused or full Flutter tests, diagnosing a slow test run, or writing/restructuring tests so testrun can skip and parallelize them.
---

# testrun

`testrun` 是仓库自己的增量测试运行器（`packages/testrun`）：用 hash 缓存跳过上次已通过的文件，剩下的交给 hottest 的常驻 worker 跑。**本地测试默认用它，不要用 `flutter test`**——本地逐文件 `flutter test` 每次冷启动 30 秒左右，拆/写测试后也一样，一律 `cd app && dart run testrun`（全量加 `--no-cache`）；CI 仍用 `flutter test`（命令见 `CONTRIBUTING.md`「常用检查」）。

命令唯一真源仍是 `CONTRIBUTING.md`「常用检查」；本 skill 只补 testrun 的用法和写测试的注意事项。

## 运行

在 `app/` 下：

| 目的 | 命令 |
|---|---|
| 增量：只跑改动的、缓存没绿过的文件 | `dart run testrun` |
| 全量（仍用 hottest，附时间线） | `dart run testrun --no-cache --timeline` |
| 只看会跑哪些文件 | `dart run testrun --dry-run` |
| 指定 worker 数 | `dart run testrun --workers 4` |
| 限制内存时放开 worker | `dart run testrun --no-memory-guard --workers 4` |
| 阶段耗时 | `dart run testrun --no-cache --verbose` |
| 只跑某组用例 | `dart run testrun -- --name <子串>`（`--` 前的参数给 hottest，`--` 后的给测试；`--` 后参数会关缓存） |
| 跑单个测试文件 | 改/删该文件后跑到它：`dart run testrun --dry-run` 看它是否被选中 |

不要 `cd app && flutter test` 当日常命令（见「什么时候不用 testrun」）；不要每改一行就跑一次（见「写测试”）。

## 输出怎么读

- `N/M test files to run (rest unchanged since last green run)`：缓存跳过 M−N 个。
- `✓ 772 passed in 18.8s on 3 workers`：hottest 实际跑的。
- `⚠ test/xxx_test.dart (49 tests) took 28.2s ...`：慢文件提示（见「优化测试」）。
- `Timeline: build/hottest/timeline.html`：每个测试/worker 的起止时间、CPU/RAM。
- `cached X/Y green test files`：本次写入的绿色标记。
- `0/91`：全部命中缓存（改动了无关文件或什么都没改）。

### 记录文件

- `.dart_tool/testrun/green/`：绿色标记（文件名是 hash；有 = 该 hash 已通过）。
- `.dart_tool/testrun/results.json`：最后一次 run 的 JSON 结果（`flutter test` 事件流，带时间）。
- `build/hottest/timings.json`：每个测试文件里每个用例的耗时（毫秒数组，给调度用）。
- `build/hottest/timeline.html`：时间线（需 `--timeline`）。
- `build/hottest/entry.dill`、`entry.dart`：增量编译产物。

## 写测试：让 testrun 能跳、能并行、快

testrun 按**文件**选：只要 import 闭包里有文件变了，整个测试文件重跑。改一个 lib 文件可能带出十几个测试文件，所以写测试时注意：

1. **一个文件别塞太多用例**。一个 49 用例的 `page_skeleton_test.dart` 改一行就跑 30 秒。按域/主题拆成小文件；hottest 会把不同文件分给不同 worker 并行。
2. **用例之间不共享全局状态**（单例、temp 目录、`Directory.current`、静态变量），否则 hottest 的 `--isolation=file`（默认一个文件一个轻量 engine）会让打包跑的用例互相污染，表现为“单跑过、一起跑失败”。写测试时每个用例自建自清（`setUp`/`tearDown`，用 `Directory.systemTemp.createTempSync` 并在 `tearDown` 删除）。
3. **不要用 `Directory.current` 做状态**：引擎在文件之间会重置它，写测试时用绝对路径或注入的 root。
4. **慢的用例**（真实 IO、起完整 app、等定时器）尽量少；用 fake/注入的时钟而不是 `Future.delayed`。
5. **不要写“真实耗时小于 X”这类断言**（flaky，且 CI/缓存会变）。
6. 新测试文件要被 `_test.dart` 命名，放在 `test/` 下；testrun 按 `test/**/*_test.dart` 发现，CI 的 `flutter test` 同样。
7. 用 `--dry-run` 确认：改某文件后会选中哪些测试文件（`9/91` 这种），如果选出一堆无关的，说明有共享大文件——考虑拆分。
8. 写完测试先跑增量（`dart run testrun`），通过后它会把绿色标记记下来；再改代码时只有相关文件会重跑。

## 优化测试的步骤

1. `dart run testrun --no-cache --timeline`：看总耗时与 `Timeline: build/hottest/timeline.html`。
2. 打开时间线或读 `build/hottest/timings.json`：找最慢的**文件**（hottest 也会直接 ⚠ 提示）。
3. 慢文件通常是一个大文件里有几十个 widget 用例 → 按主题拆分到多个 `_test.dart`，让 hottest 并行。
4. 若单文件内用例彼此独立（不共享状态）可试 `--isolation=test`（每个测试独立 engine，能并行但更慢，适合定位 flaky/顺序依赖）。
5. 再跑 `dart run testrun --no-cache --timeline` 对比；记录实际数字（不要编）。

## 行为与坑

- **缓存是文件级**：import 闭包变 → 整文件重跑；非 Dart 文件（fixture/asset）变动也会失效。
- **`CI` 环境变量存在会关缓存**（除非 `--cache`）。
- **`--` 之后传参数（flutter test 风格）会关缓存**；hottest 自己的选项（`--workers`、`--name`、`--tags`、`--isolation`、`--no-memory-guard`、`--timeline`、`--verbose`）放 `--` 之前。
- **worker 数受内存自动缩放**：32 核但内存紧（如 15GB 剩 1GB）时可能只剩 1 个 worker；不是 bug。看 `--verbose` 里的 `peak worker ram` / free RAM。
- **不要 `--no-cache` 当默认**：日常用增量；`--no-cache` 只用于“确认全量”或“看时间线”。
- **不要在测试里依赖执行顺序**：顺序由文件内声明和调度决定（长文件先、失败先）。
- **`page_skeleton_test.dart` 那类大文件**是已知慢点（49 用例，30 秒）；按上面的拆分建议处理，不要指望 testrun 让它变快。

- **widget 测试文件命名**：含 `testWidgets(...)` 调用的文件必须以 `_widget_test.dart` 结尾；只含 `test(...)` 的单元测试文件以 `_test.dart` 结尾且不能用 `_widget_test.dart`；混合文件把 `test()` 拆到独立的 `*_test.dart`。`test_file_naming` lint（WARNING）在 `dart run style_lints`、CI 与 IDE 中检查，见 `docs/architecture.md` §2.6。

## 什么时候不用 testrun

- 需要 `flutter test` 原生行为：`-p chrome` 平台、golden 更新等——这些走 `CONTRIBUTING.md`「常用检查」或 CI 命令；本地其余测试一律 `dart run testrun`，不要用 `flutter test`（本地 `flutter test` 被开发机 profile 拦截，且慢）。
- `--dart-define` 可以使用：`cd app && dart run testrun --no-cache --dart-define=OASX_STAR_PROMPT=true`。**必须配 `--no-cache`**——testrun 的绿色缓存 hash 不含 dart-define，带 define 跑绿的文件会被当成普通绿色标记，下次不带 define 时被误跳过（hottest 自己的编译缓存已按 define 区分，问题只在 testrun 的文件级绿色标记）。`--dart-define` 放 `--` 之前（hottest 选项）。
- 守卫测试（`app/test/arch`）：没有按路径过滤的参数，改动 `lib/` 后 testrun 会按 import 闭包自动选中相关守卫。
- 需要 `flutter analyze` / `dart format`：testrun 不提供；**本地不跑 `flutter analyze` / `dart analyze`**，由 CI 跑；格式按 CONTRIBUTING 在提交前跑 `dart format`。
- 包自身的测试：`cd packages/testrun && dart run bin/testrun.dart`（`packages/testrun` 的 dev 依赖里没有自己；其它包走 `cd packages/<pkg> && dart run ../testrun/bin/testrun.dart`）。

## 许可与来源

- 缓存/选择层改自 [Erengun/elek](https://github.com/Erengun/elek) 0.1.1（MIT）。
- 运行层是 vendored 的 [passsy/hottest](https://github.com/passsy/hottest) 0.4.0（Apache-2.0）。
- 详见 `packages/testrun/README.md`；改动 testrun 后跑 `cd packages/testrun && dart run bin/testrun.dart`。
