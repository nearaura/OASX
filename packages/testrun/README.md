# testrun

OASX 的增量测试运行器：先用 hash 缓存跳过上次已通过的测试文件，再把剩下的交给
hottest 的常驻 worker 跑。缓存来自 elek 0.1.1（MIT，见 LICENSE）；运行层的内嵌源码
是 hottest 0.4.0（Apache-2.0，见 LICENSE-hottest），vendored 在 `lib/src/hottest/`。

## 用法

在 `app/` 下：

```bash
dart run testrun                 # 只跑改动影响的、缓存里没有绿过的测试文件
dart run testrun --no-cache      # 忽略缓存，跑全部（仍经 hottest）
dart run testrun --dry-run       # 只列出会跑哪些文件
dart run testrun --workers 4     # 透传给 hottest 的选项
```

- 缓存目录：`.dart_tool/testrun`（绿色文件的 hash + 每条测试文件的耗时）。
- 缓存关闭条件：`CI` 环境变量存在（除非 `--cache`）；或传给 test args 的参数（`--` 之后）。
- 文件级选择：只要 import 闭包里有文件变了，整份测试文件重跑；非 Dart 的 fixture/asset
  变化也会让相关测试失效。

## 选项

`--no-cache`、`--cache`、`--dry-run`、`--store DIR` 是 testrun 自己的；其他 `--` 之前的
参数原样传给 hottest，例如 `--workers N`、`--isolation=test`、`--name`、`--exclude`、
`--file-reporter json:<path>`。

## 来源与许可

- `lib/src/{hash,options,parity,pubspec,results,run_lock,test_dir,bundle}.dart`、`bin/`：
  改自 [Erengun/elek](https://github.com/Erengun/elek) 0.1.1（MIT）。
- `lib/src/hottest/**`：vendored [passsy/hottest](https://github.com/passsy/hottest) 0.4.0
  （Apache-2.0），包名 URI 已改为 `package:testrun/src/hottest/...`。
