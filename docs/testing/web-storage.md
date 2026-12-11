# Web 端 本地存储

- 日期：2026-12-12。
- 环境：Chrome 159（headless，`--remote-debugging-port`），`python -m http.server` 静态服务，`flutter build web --base-href="/OASX/"`。

构建产物里有 `sqlite3.wasm`（`application/wasm`，758836 字节）和 `drift_worker.dart.js`（请求 200）。浏览器里的结果：

- drift 选择 IndexedDB 后端（本机 headless 没有 COOP/COEP，OPFS 共享实现用不了，属预期降级）：IndexedDB 里有 `oasx` 库，version 1，object store `blocks` / `files`，`blocks` 16 条 4096 字节记录。
- 刷新页面后同一份数据还在；两个标签同时重载后都还能读到这 16 条，控制台没有异常。drift 的 IndexedDB 后端本来就不做跨标签写协调，这个限制不是本实现引入的。
- `app/tool/blob_probe.dart` 用 `dart compile js` 编到页面里执行，输出：`folderCommit=false|pick=ok|read=[1, 2, 3, 4]|list=themes/a/x.bin:4,themes/a/y.bin:1|missing=BlobMissing|badpath=ArgumentError|folderRead=[1, 1]|folderList=packages/user-a/assets/logo.png:3,packages/user-a/theme.json:2|replacedList=packages/user-a/theme.json|staleAsset=BlobMissing|folderAfterDelete=0|usage=6989/10737425229|afterDelete=0`。
  其中 `folderCommit=false` 是因为 Chrome 159 的 `FileSystemDirectoryHandle` 原型上没有 `move()`，`writeFolder` 因此整块走 IndexedDB 事务（目录替换后旧资产读不到、删目录为空）。
- 主题：Web 主题库改成 BlobStore 的 `themes/<id>/`（`writeFolder` 安装、`read/list/delete` 读取和删除），不再把整包 base64 写进 `SharedPreferences`；旧 `oasx.theme.web.*` 键在首次 `list()` 时搬进 BlobStore。同一份 `theme_library_web.dart` 在 VM 上用临时目录跑过安装/列出/读取/导出/删除、重复安装拒绝与 `replaceExisting` 替换、旧 prefs 迁移（`test/themes/theme_library_web_test.dart`）。
- 凭据：`flutter build web -t tool/credential_probe.dart` 后在同一浏览器打开，控制台 `CREDPROBE first=secret-value updated=updated-value afterDelete=null`。

未覆盖：可以设 COOP/COEP 的部署（那时 drift 会走 OPFS 共享实现，本仓库发布目标是 GitHub Pages，设不了这些头）、Safari / Firefox、原生平台文件选择器。BlobStore 的 OPFS 目录提交分支（需要 `FileSystemHandle.move()`）在当前 Chrome 上无法执行，只验证了 IndexedDB 事务分支；以后遇到提供 `move()` 的浏览器要重跑 `blob_probe`。

## 门面验收

在 `app/` 执行 `dart run tool/prepare_web_storage.dart` 后，`flutter build web --no-pub --base-href /OASX/` 构建通过。在独立 Chrome 站点存储环境运行 release 产物，`drift_worker.js` 和 `sqlite3.wasm` 返回 200，Wasm MIME 是 `application/wasm`。初始化创建 `oasx` IndexedDB 数据库，旧外观偏好迁移后从本地存储移除。在外观页面选择深色后刷新，页面仍显示深色。Chrome debug 热重载通过。

以 `flutter build web --no-pub -t tool/blob_probe.dart` 构建门面 Blob 探针，在另一独立 Chrome 实例执行 `oasxProbe()`。写读、列举、目录整体替换、删除与错误分支均符合预期。浏览器采用 IndexedDB 分支。Flutter 应用的 Wasm 构建未验收，构建预检报告该分支已有 JS interop 类型检查限制。
