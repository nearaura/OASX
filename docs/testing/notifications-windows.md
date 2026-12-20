# Windows · notifications and tray

- Date: 2026-12-13
- Device and environment: Windows 11, 2560×1440 桌面会话, Visual Studio Build Tools 18, MSVC 14.52.37025, `flutter run -d windows`（debug）

## What ran

1. 用 `flutter run -d windows` 启动本轮代码的调试实例。
2. 读取 `%APPDATA%\com.oas\oasx\app-logs\2026-12-13.txt`，确认启动后没有托盘的 `platformError`（上一版这里会报 `ICO and CUR support only sizes until 256`）。
3. 用 `Shell_NotifyIconGetRect` 查询主窗口（uID=1）的托盘图标位置，确认图标已注册到外壳。
4. 隐藏窗口后向主窗口发送托盘菜单命令 `show_window`（等价于点击托盘菜单项），窗口恢复可见。
5. 隐藏窗口后发送托盘菜单命令 `open_notifications`，窗口恢复可见并进入通知入口。
6. 发送托盘菜单命令 `exit_app`，应用退出、调试会话正常结束、托盘清理完成。

## Result

托盘初始化、图标注册、恢复窗口、打开通知入口和退出清理均通过实际运行验证。托盘图标由 64×64 ICO 生成，启动日志无 ICO 尺寸错误。人工确认托盘菜单弹层与菜单项点击、关闭按钮隐藏到托盘两项均正常。

未读提示从「图标加红点」改为整枚图标闪烁：生成一张 64×64 全透明图标，未读时每 700 ms 在图标与透明帧之间切换，效果是先显示图标、再变空白、再显示，读取类操作停止闪烁时总回写常态图标。空白的 `oasx-tray-blank.ico` 解码后为 64×64 全透明。闪烁期间用左键或右键点击托盘图标即停止本轮闪烁并恢复常态图标，未读记录保留；之后来新提醒会重新闪烁。

## 退出耗时（2026-12-14）

关闭按钮在未开启「关闭到托盘」时走统一退出入口。用 `PostMessage(hwnd, WM_CLOSE)` 触发关闭，同时轮询 Flutter 顶层窗口的 `IsWindow` 和进程存活时间：

| 构建 | 窗口消失 | 进程结束 |
|---|---|---|
| 空 Flutter 应用（模板） | 193 ms | 233 ms |
| 最小应用 + `window_manager`，`destroy()` | 2909 ms | 3001 ms |
| 最小应用 + `window_manager`，`setPreventClose(false)` + `close()` | 204 ms | 289 ms |
| 本应用，`destroy()`（修改前） | 3296 ms | 3429 ms |
| 本应用，`close()`（修改后） | 264 ms | 307 ms |
| 本应用，收进 `desktop_shell.dart` 后复测 | 311 ms | 392 ms |

`destroy()` 在 Windows 上只是 `PostQuitMessage(0)`：消息循环退出后窗口还留在屏幕上，等引擎和 COM 收尾（`CoUninitialize`）才销毁，这段时间界面不重绘也不响应输入。跳过通知初始化（3296 ms）或跳过托盘初始化（3483 ms）都不改变结论，问题只跟 `window_manager` 的 `destroy()` 路径有关。改为 `setPreventClose(false)` + `windowManager.close()` 后，窗口走系统关闭流程，整条链路 300 ms 内结束。同一次回归里把「关闭到托盘」打开，点击关闭后窗口隐藏、进程存活，托盘行为不变。

窗口、托盘和退出收进 `app/lib/platform/desktop/desktop_shell.dart` 之后复测：`Shell_NotifyIconGetRect` 仍能查到 uID=1 的托盘图标（2239,1392–2271,1440），关闭耗时 311 ms / 392 ms，关闭到托盘仍是窗口隐藏、进程存活；`app/test/arch/import_direction_test.dart` 新增规则，插件 import 离开 `lib/platform/` 时测试失败（用临时 import 验证过会红）。

## 关闭耗时预算检查（2026-12-15）

上表的数字是手工测的。为了让「超过 1 秒」能自动报错，加了 `app/tool/close_latency.py`：启动构建产物，等应用就绪（托盘图标注册成功）后发 `WM_CLOSE`，采样多次取中位数，任一指标超过 `--budget-ms`（默认 1000）就以非 0 退出。

```bash
cd app
flutter build windows --debug
python tool/close_latency.py --exe build/windows/x64/runner/Debug/oasx.exe --samples 3
```

就绪判定等待托盘图标是必要的：启动流程没跑完就关窗，teardown 要把初始化收尾一起算进去，同一个构建会测出 1.1–2.0 s 的假慢；等图标出现后再发关闭，稳定在 200–300 ms。

| 构建 | 中位数（窗口 / 进程） | 结果 |
|---|---|---|
| 当前 `close()` 实现 | 188 / 266 ms | 通过 |
| 临时退回 `windowManager.destroy()` 重新构建 | 3406 / 3500 ms | 退出码 1，报 `exceed budget 1000 ms` |

`destroy()` 版本是临时改动后重新构建验证的，跑完已还原，没有留在工作区。这个检查依赖桌面会话（托盘图标要 `explorer.exe`），不在无图形会话的 CI 里跑；它也不进 `flutter test`，因为单测用的是假宿主，测不出原生耗时。`app/test/platform/desktop_exit_test.dart` 另有一条源码守卫，桌面层出现 `.destroy(` 就失败，防止代码退回旧路径。

## 通知中心改版与常驻通知落盘（2026-12-20）

用临时预览入口（`flutter run -d windows`，1280×860）逐项目视检查列表形态，三张截图取自该实例：

| 形态 | 截图 |
|---|---|
| 深色 · 折叠 | [notifications-center-dark.png](notifications-center-dark.png) |
| 浅色 · 折叠 | [notifications-center-light.png](notifications-center-light.png) |
| 浅色 · 展开 | [notifications-center-light-expanded.png](notifications-center-light-expanded.png) |

- 卡片左侧图标改成主题色：截取图标所在列，饱和像素全部落在同一蓝色系（`75,103,180` 及其抗锯齿过渡色），没有再出现按类型区分的绿/红/黄。
- 折叠时正文两行省略，点卡片展开全文并标已读；同一行右侧依次是 `打开` 和 `删除`（扫描同一行 y 上蓝色「打开」在 x≈884–906、红色「删除」在 x≈923–944）。
- 顶部筛选条含 `全部 / 待处理 / 结果 / 公告 / 更新`，`更新` 只筛出更新通知。

常驻通知落盘：`flutter build windows` 的 Release 副本复制到桌面目录后双击启动，正常写入 `%APPDATA%\com.oas\oasx\db\oasx.sqlite`（本地存储可用，不是存储异常页）。

## Not covered

- Windows 系统通知的显示、点击和撤回。调试实例没有包身份，撤回系统通知会记录 `UnsupportedError`（当前 Windows 程序无包身份，不支持撤回系统通知），需要带包身份的构建另行验证撤回。
- Release 产物启动（本次只跑 debug 实例）。
- 常驻通知的人工回环：Release 副本停在登录页，没有账号进不去通知中心，「收到更新 → 重启仍在 → 删除后消失」这一轮人工没有走完；跨启动恢复、已读保留和删除后不再出现由 `app/test/notices/notice_state_test.dart` 的内存存储用例覆盖。