# Windows · 应用 Logo 资源

- 日期为 2027-01-01。
- 分支为 `feat/animated-logo`。Windows 10.0.26300.10251，Windows x64，Flutter 3.50.1，Profile 模式。

## 实测

- `flutter pub get --offline` 成功，解析结果移除旧的图标生成器依赖。
- `flutter run -d windows --no-pub` 触发 `LNK1168`。本工作树已有 Debug 进程占用输出文件。
- `flutter run -d windows --profile --no-pub` 成功构建 `build/windows/x64/runner/Profile/oasx.exe`。应用日志确认 `windowReady`、`firstFrame`，启动到登录页。
- `uv run app/tool/update_app_icons.py --check` 核对了 39 个平台资源及两种状态的动画端点。

## 未覆盖

- Windows 托盘和任务栏的肉眼对照，以及登录后的宽屏布局验收，未运行。
- 该主机的 `flutter devices` 仅列出 Windows、Chrome 和 Edge。Android、iOS、macOS、Linux 实机未运行。Web 浏览器展示及 MSIX 安装未运行。
