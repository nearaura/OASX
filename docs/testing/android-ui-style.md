# Android · exui 链式样式

在 feat/ui-style-extensions 工作树，以 Flutter 3.50.1、Dart 3.14.0 验证，代码尚未提交。

flutter devices 最初无 Android 设备。执行 flutter emulators --launch Medium_Phone 后，emulator-5554 正常出现，为 Android 17、API 37、x86_64 模拟器。Android SDK 37、Java 21 与许可证检查通过。

执行 flutter run -d emulator-5554 --no-pub，构建失败于 dynamic_color 2.1.0 的 compileDebugKotlin。DynamicColorPlugin.kt 第 11 行无法解析 google，第 32 行无法解析 DynamicColors。

应用未安装运行，页面视觉与交互未验收。此问题位于当前锁定的第三方 Android 插件，样式变更未调整该依赖或 Android 构建配置。平台任务保持未完成。
