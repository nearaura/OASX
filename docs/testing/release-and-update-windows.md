# Windows · OASX 前端更新

- Date: 2026-12-23
- App: `0.4.1+2026122302` → `0.4.2+2026122303`
- Device and environment: Windows 11 Pro `10.0.26300`，Flutter `3.50.1` stable，Dart `3.14.0`；Release 构建，桌面会话
- 相关变更：`docs/openspec/changes/release-and-update/`
- 更新源：本地临时 HTTP/1.1 文件服务 `http://127.0.0.1:8000/appcast.xml`，清单和包由本地测试 Ed25519 密钥签名

## What ran

1. 构建基础包 `0.4.1+2026122302` 和更新包 `0.4.2+2026122303`：

   ```powershell
   flutter build windows --release --build-name=0.4.1 --build-number=2026122302 `
     --dart-define=OASX_UPDATE_FEED_URL=http://127.0.0.1:8000/appcast.xml `
     --dart-define=OASX_STAR_PROMPT=true

   flutter build windows --release --build-name=0.4.2 --build-number=2026122303 `
     --dart-define=OASX_UPDATE_FEED_URL=http://127.0.0.1:8000/appcast.xml `
     --dart-define=OASX_STAR_PROMPT=true
   ```

   基础包复制到 `app/build/local_update_test/base-0.4.1/windows/`；更新包经本地测试脚本打为 `oasx_v0.4.2_windows.zip`（19,812,342 bytes），并生成 `appcast.xml` / `appcast.xml.sig`。落盘清单用测试公钥验签通过。

2. 启动基础包（从测试副本运行），登录门禁按当前实现点 `Initial setup` → `Open demo` 进入主界面。

3. 在 About 页手动触发检查，更新面板打开，显示 `New version 0.4.2`；点击 `Update now`，下载完成并校验后显示 `Ready to install` / `Update`。

4. 点击 `Update`，基础进程退出，安装 helper 等待进程结束后替换目录。最终日志：

   ```text
   2026-12-23T04:17:38.9659772+08:00 Installed C:\Users\neptine\AppData\Roaming\com.oas\oasx\updates\staging-0.4.2_2026122303 to D:\Project\OASX-worktrees\feat\app-release-update\app\build\local_update_test\base-0.4.1\windows
   ```

   新进程从基础测试副本的 `oasx.exe` 启动，文件版本为 `0.4.2+2026122303`。运行中的系统已安装 OASX `0.3.2`（`C:\Program Files\WindowsApps\...`，PID 23916）没有被结束或替换。

5. 在更新后进程再次进入登录门禁后，重新 `Initial setup` → `Open demo`，打开 About：

   - `Version` 显示 `0.4.2+2026122303`。
   - 手动检查后更新行显示 `Up to date`。

6. 打开通知中心：存在一条 `OASX frontend update` 更新记录（`OASX windows / stable`），只有 `Open` 动作，没有删除入口。点击 `Open` 后进入 About；没有直接安装。通知测试条目与更新记录并存。

7. 过程中修复了一个真实问题：helper 最初用 `Process.start` 的 detached 模式启动，App 退出后 helper 没有执行，也没有写 `%TEMP%\oasx-update.log`，staging 和 zip 残留。改为普通子进程启动（helper 自己等待 `-AppPid` 退出）后，重跑第 2–4 步，helper 正常安装并写日志。普通模式在基线 Windows 上也验证了子进程可在父进程退出后继续执行。

## Result

Windows 的检查、整包下载、Ed25519/哈希校验、下载完成后的二次点击确认、PowerShell helper 替换目录、重启到 `0.4.2+2026122303`、About 版本确认和更新通知回跳到 About 全部通过。更新后 About 检查返回 `Up to date`。

本地截图（`app/build/local_update_test/`，构建产物目录被忽略，不提交）：`windows_25.png`（更新面板发现新版本）、`windows_26.png`（`Ready to install`）、`windows_30.png`（About 显示 `Up to date`）、`windows_34.png`（通知中心更新记录）、`windows_35.png`（通知 `Open` 回到 About）。本次按要求不做新的 UI 截图对比。

自动测试覆盖 U1–U3、U5–U6、N1–N8、R1–R3，命令与矩阵见 `docs/openspec/changes/release-and-update/design.md` §11–§12，实际结果见 §11.1；本次 Windows 实跑覆盖 U4 的 Windows 适配/安装/重启和 N8 的 Windows 通知回跳。

## Not covered

- **Windows 自动检查的弹面板**：本次桌面实跑使用了 About 页手动检查；启动自动检查的空闲门禁、2 秒延迟和只入库不弹面板的行为由 `app/test/ui/update/app_update_host_test.dart` 覆盖，没有在 Windows 桌面单独观察一次启动自动弹面板。
- **Windows 通知保留到期**：未改系统时钟做 6 个自然月实跑；保留边界、启动/接收/打开通知中心时的清理和无删除路径由 `app/test/notices/pinned_notice_retention_test.dart` 与通知测试覆盖。
- **下载进度恢复**：未在桌面实际关闭面板后重开观察进度；由 `app/test/state/update/app_update_controller_test.dart` 和 `app_update_sheet_test.dart` 覆盖。
- **安装失败回滚**：未在真实文件锁/复制失败场景下触发 helper 的回滚分支；代码有失败回滚路径，但没有用真实锁文件实跑。本次只验证了成功安装路径。
- **生产发布**：使用本地测试 Ed25519 密钥和本地 HTTP 服务，不代表 GitHub Release、真实标签、正式签名密钥或镜像同步已实跑。
- **其它平台**：macOS、Linux、Web、iOS 和 Android 的结果不由此记录背书；Android 见同目录的 Android 记录。
- **UI 截图对比**：本次按要求不做新的 UI 截图对比；实跑截图仅保存在本地 `app/build/local_update_test/`，不提交。
