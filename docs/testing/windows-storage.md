# Windows 端 本地存储

- 日期：2026-12-12。
- 环境：Windows 11 26H2，Visual Studio Build Tools 18.9（未安装 ATL 组件），Flutter 3.50.1。

`flutter build windows` 通过。`flutter_secure_storage_windows` 4.2.2 的 C++ 仍然 `#include <atlstr.h>` 并用 `CA2W` / `CW2A`，没有 ATL 就编译不过；`app/windows/cmake/atl_shim/atlstr.h` 补了这两个转换宏的最小语义，`app/windows/CMakeLists.txt` 只在系统找不到 `atlstr.h` 时把这目录加给该插件目标，装了 ATL 的机器不受影响。

启动 Release 后：

- 数据库在 `%APPDATA%\com.oas\oasx\db\oasx.sqlite`（32 KB），表 `kv` / `hosts` / `installed_packages`、`user_version=1`，`kv` 里有 `ui.theme_mode` 与 `ui.appearance`。
  - 注：这是当时版本的表清单。同日稍后删除了两张无消费者的业务表，当前版本只剩 `kv`；本次验证记录不改写历史观测。
- `sqlite3.dll` 由 `windows/CMakeLists.txt` 里的 `NATIVE_ASSETS_DIR` 安装规则随包落地，运行期不再报找不到动态库。

凭据用 `flutter run -d windows -t tool/credential_probe.dart` 跑，输出 `CREDPROBE first=secret-value updated=updated-value afterDelete=null`，走的是 Windows Credential Manager（经上面的 ATL 替身编译的插件）。

未覆盖：MSIX 安装包、安装到干净机器后的首次启动。

## 门面验收

Flutter 3.50.1 下 `flutter build windows --debug --no-pub` 通过。临时验收入口通过 `store.dart` 打开独立的 SQLite 和 Blob 临时目录，验证了旧主题目录迁移、KV 读写、Blob 目录写读以及 Credential Manager 凭据写入、读取、删除。输出 `STORE_FACADE_NATIVE_SMOKE=PASS windows`。
