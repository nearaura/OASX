# Windows · 主题

- 日期：2026-12-06
- 环境：Flutter 3.50.1 debug，Windows 原生运行器，Impeller OpenGLESSDF；检查的是 `D:/Project/OASX/app/build/windows/x64/runner/Debug/oasx.exe`，未操作另一个已安装版本。

## 结果

`flutter run -d windows` 构建成功，液态玻璃库初始化成功；热重载执行成功。使用 computer-use 查看总览、外观页和配色菜单，确认原生菜单有半透明填充、模糊及亮边，普通总览卡片未使用折射玻璃。

本地此前保存的是琥珀预设，修改默认值不会覆盖保存的选择。通过外观页切回雾蓝，窗口即时显示雾蓝背景与蓝色控件。

## 待处理与没覆盖

冷启动后的路由交互仍出现 Flutter 原生无障碍桥日志：`Failed to update ui::AXTree`（节点 74 不在树中）。窗口可以通过坐标继续操作，但部分 UI Automation 元素索引失效，尚未确定原因；Windows 验证不标记为全部通过。

未验证 Windows 窄屏底栏、主题包文件选择与字体包；macOS、Linux、Android、iOS 本轮未运行，当前没有对应执行环境或设备。

## 2026-12-08 复制迁移复测

在 Flutter 3.50.1 debug 下重新执行 `flutter run -d windows --no-pub`。原生窗口启动成功，渲染后端为 Impeller OpenGLESSDF。普通卡片材质、外观切换和主题字体接入后的代码均执行了热重载。此次记录覆盖启动及热重载，旧版截图对照、实际主题文件导入和系统壁纸变化仍待验证。
