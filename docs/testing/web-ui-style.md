# Web · exui 链式样式

在 feat/ui-style-extensions 工作树，以 Flutter 3.50.1、Dart 3.14.0 和 Chrome 159 验证，代码尚未提交。

执行 dart run tool/prepare_web_storage.dart 与 flutter run -d chrome --no-pub --web-port=51379。应用编译并启动，日志出现 startupInitialized 与 appearanceLoaded，热重载通过。

页面日志记录当前浏览器不支持持久系统通知的 UnsupportedError。该日志来自平台通知能力。

未完成页面视觉及点击验收。Computer Use 无法确认当前浏览器 URL 是否允许，工具停止本轮界面操作。此后未继续通过该工具检查浏览器。应用启动与热重载结果不作为页面视觉验收结果。
