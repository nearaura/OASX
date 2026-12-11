# Android 端 本地存储

- 日期：2026-12-12。
- 环境：Flutter 3.50.1，SM G9900 模拟器（Android 15 / API 35，x86-64），构建模式 debug 与 release。

`flutter build apk --release` 通过（63.3 MB）。`flutter run -d emulator-5554` 启动后：

- `adb shell run-as com.oas.oasx ls -la files/db` 里有 `oasx.sqlite`（32 KB），位置与 `docs/openspec/changes/storage-architecture/design.md` 的「应用支持目录/db」一致。
- 把文件 pull 出来用 drift 打开：表 `kv` / `hosts` / `installed_packages`，`user_version=1`，`kv` 里有 `ui.theme_mode` 与 `ui.appearance`，说明门闩建表、Riverpod 持久化都跑到了真实数据库。
  - 注：这是当时版本的表清单。同日稍后删除了两张无消费者的业务表，当前版本只剩 `kv`；本次验证记录不改写历史观测。
- `shared_prefs/FlutterSharedPreferences.xml` 只剩 `flutter.appearance.notify_color`，旧的 `theme_mode` / `appearance.*` 键已经不在原处。

凭据用临时入口 `app/tool/credential_probe.dart` 跑：

```bash
flutter run -d emulator-5554 -t tool/credential_probe.dart
```

logcat 输出 `CREDPROBE first=secret-value updated=updated-value afterDelete=null`，Keystore 路径可用。

未覆盖：真机、深浅色切换、主题包导入/导出的系统文件选择弹窗（`file_picker` 已升到 13.x，只验证了编译与启动）。

## 门面验收

在 Android 15 模拟器运行临时验收入口，使用 `store.dart` 完成 SQLite 打开、旧主题目录迁移、KV 读写、Blob 目录写读和安全存储凭据写入、读取、删除。验收数据使用新建的临时目录，输出 `STORE_FACADE_NATIVE_SMOKE=PASS android`。未运行 Android 真机。
