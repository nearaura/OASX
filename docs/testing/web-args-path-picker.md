# Web · 参数页文件与目录路径入口

- 日期：2027-01-02
- 版本：`feat/args-components`（`e7bd61f` 加本地改动）
- 环境：Windows 上的 Chrome 159，Flutter Web Debug，1366 × 900，浏览器后台标签页

## 做了什么与结果

1. 在 `app/` 准备 Web 存储资源（`dart run tool/prepare_web_storage.dart`），用 `flutter run -d web-server --no-pub --web-hostname 127.0.0.1 --web-port 8736 --dart-define=OASX_LAYOUT_ENTRY=main` 启动。打开「参数夹具 → 输入」，文件与目录以无下划线文字出现，和其它控件列左对齐。鼠标移入文件路径文字后高亮、放大，不改变行布局；其他文本输入仍有下划线。
2. 点击文件路径文字，在应用模态里确认 `samples/notes.txt`，参数行回显新值。打开目录模态输入 `samples` 后取消，参数行仍为 `config`；重新打开并确认后，参数行显示 `samples`。夹具使用假数据接口，本轮没有修改源夹具文件、读取文件或连接真实 OAS。

## 没覆盖

- 本轮未打开 Windows / Android 等平台的原生选择框，以免打断前台。文件与目录的分发、取消、回填、不可用时的手输和只读状态用注入的假选择器验证；原生 Windows 的旧入口实测另见 [Windows 参数夹具文件与目录选择](windows-args-picker.md)，不代替这轮实测。
