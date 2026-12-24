# Android · OASX 前端更新

- Date: 2026-12-23
- App: `0.4.1+2026122302` → `0.4.2+2026122303`
- Device and environment: Android `17`（API `37`）模拟器，型号 `sdk_gphone16k_x86_64`，ABI `x86_64`，`emulator`，分辨率 `1080x2400`；Flutter `3.50.1` stable
- 相关变更：`docs/openspec/changes/release-and-update/`
- 签名：本地 QA release keystore `app/android/upload-keystore.jks`，alias `oasx-local`；不是生产签名
- 更新源：本地临时 HTTP/1.1 文件服务 `http://10.0.2.2:8000/release.json`，清单和 APK 由本地测试 Ed25519 密钥签名

## What ran

1. 构建 `0.4.1+2026122302` universal APK 与 `0.4.2+2026122303` universal + 分 ABI APK。最终分 ABI 构建使用：

   ```powershell
   flutter build apk --release --split-per-abi `
     --build-name=0.4.2 --build-number=2026122303 `
     --android-project-arg=force-version-code-ignoring-abi=true `
     --dart-define=OASX_UPDATE_FEED_URL=http://10.0.2.2:8000/release.json `
     --dart-define=OASX_STAR_PROMPT=true
   ```

   四个 APK 的 `versionCode` 均为 `2026122303`，`versionName` 均为 `0.4.2`。用 build-tools 37.0.0 的 `aapt dump badging` 实际输出：

   ```text
   app-release.apk: package: name='com.oas.oasx' versionCode='2026122303' versionName='0.4.2' platformBuildVersionName='17' platformBuildVersionCode='37' compileSdkVersion='37' compileSdkVersionCodename='17'
   app-armeabi-v7a-release.apk: package: name='com.oas.oasx' versionCode='2026122303' versionName='0.4.2' platformBuildVersionName='17' platformBuildVersionCode='37' compileSdkVersion='37' compileSdkVersionCodename='17'
   app-arm64-v8a-release.apk: package: name='com.oas.oasx' versionCode='2026122303' versionName='0.4.2' platformBuildVersionName='17' platformBuildVersionCode='37' compileSdkVersion='37' compileSdkVersionCodename='17'
   app-x86_64-release.apk: package: name='com.oas.oasx' versionCode='2026122303' versionName='0.4.2' platformBuildVersionName='17' platformBuildVersionCode='37' compileSdkVersion='37' compileSdkVersionCodename='17'
   ```

2. 安装基础包 `oasx_v0.4.1_universal.apk`，清空应用数据后启动，完成 `Open demo`。启动自动检查发现 `0.4.2+2026122303`，打开更新面板，同时出现 `New version found` 应用内横幅；该版本也在通知中心生成更新记录。

3. 更新面板显示当前 `0.4.1+2026122302`、目标 `0.4.2+2026122303`、大小 `28.8 MB`、来源 `github`。点击 `Update now` 后下载并校验 `oasx_v0.4.2_x86_64.apk`，完成后显示 `Downloaded. Tap "Update" to install.` 和 `Update`。

4. 点击 `Update`：

   - 权限门禁：系统打开 OASX 的“安装未知应用”设置页，打开 `Allow from this source`，返回应用。
   - 签名/版本预检：在第一次使用未关闭 ABI 偏移的构建时，应用提示 `Install failed: The APK version code does not match the update manifest.`。原因是 Flutter `--split-per-abi` 给 x86_64 APK 加上了 `+4000` 的 `versionCode` 偏移（`2026122303` 变成 `2026126303`）。改用 `force-version-code-ignoring-abi=true` 重建后，四个 APK 的 `versionCode` 都等于构建号，预检通过。`release-android.yml` 也已加入同样的构建参数和 `aapt` 对账。
   - 再次点击 `Update` 后系统显示 `Update this app?`，点击 `Update`。系统安装完成，应用进程被替换；重新启动后 `dumpsys package com.oas.oasx` 为 `versionName=0.4.2`、`versionCode=2026122303`。

5. 重新启动后经过登录门禁，再 `Initial setup` → `Open demo` 到 About，显示 `0.4.2+2026122303`，更新行显示 `Up to date`。

6. 在通知中心看到 `1 unread` 和一条更新记录：

   ```text
   Update
   OASX frontend update available
   0.4.2 · #2026122303 · android/x64/stable
   OASX · android / stable
   ```

   记录有 `Open` 动作，没有删除入口。点击卡片正文没有跳转，点击 `Open` 后进入 About；没有触发安装。OAS 本体更新通知的真实入口仍因缺少 OAS 传输层而未产生。

7. 过程中定位到本地下载失败不是 APK 或校验问题：用临时 Android 集成测试分别请求同一个 `oasx_v0.4.2_x86_64.apk`，HTTP/1.0 的 `python -m http.server` 在约 0.6 MB 处返回 `HttpException: Connection closed while receiving data`，同一 APK 在 HTTP/1.1 测试服务上完整下载并验签通过。临时测试已删除、未提交；最终验收改用 HTTP/1.1 本地文件服务。正式 GitHub Release 产物走 HTTP/1.1/2。

## Result

Android 模拟器上的自动检查发现更新、整包下载、Ed25519/哈希校验、下载完成后的二次确认、安装未知应用权限、包名/签名/版本预检、系统覆盖安装、重启后版本确认（`0.4.2+2026122303`）和更新通知回跳到 About 均通过。

本地截图（`app/build/local_update_test/`，构建产物目录被忽略，不提交）：`android_about_0.4.2.png`（更新后关于页）、`android_notifications.png`（通知中心更新记录）。本次按要求不做新的 UI 截图对比。

自动测试覆盖 U1–U3、U5–U6、N1–N8、R1–R3，命令与矩阵见 `docs/openspec/changes/release-and-update/design.md` §11–§12，实际结果见 §11.1；本次 Android 实跑覆盖 U4 的 Android 适配/权限/预检/安装/重启和 N8 的 Android 通知回跳。

## Not covered

- **物理 Android 真机**：本次只在 x86_64 模拟器上运行，不是物理设备；Android 真机、OEM 安装器差异和各厂商的“安装未知应用”页面未验。arm64-v8a 与 armeabi-v7a APK 已构建并核对 `versionCode`，但没有在对应设备上安装。
- **Android 取消安装**：没有在系统 `Update this app?` 弹窗点击 `Cancel` 验证回到可重试状态；安装权限页与覆盖安装成功路径已跑。
- **下载进度恢复**：没有在设备上关闭更新面板再重开观察进度；由更新控制器和面板测试覆盖。
- **通知保留到期**：没有改系统时钟做 6 个自然月实跑；到期整条删除、无删除路径由通知保留测试覆盖。
- **系统通知栏**：观察到了应用内横幅和通知中心，没有单独检查 Android 系统通知栏的展示与点击。
- **OAS 本体更新**：当前 `app/lib` 没有 OAS 传输层和 `Update` 主题，真实 OAS 检查/更新/重启/推送未运行；只有投影契约、页面不可用态和类型化路由测试。页面、状态和路由不按实例或主机接收参数。
- **生产发布**：本地使用测试 Ed25519 密钥、HTTP 测试服务和 QA release keystore；真实标签、GitHub Secrets、Gitee/GitCode 镜像、正式 Android 签名未跑。
- **其它平台**：Windows 见同目录 Windows 记录；macOS、Linux、Web、iOS 不在本次验收范围。
- **UI 截图对比**：本次按要求不做新的 UI 截图对比；实跑截图仅保存在本地 `app/build/local_update_test/`，不提交。
