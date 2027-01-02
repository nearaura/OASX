# Windows · 参数夹具文件与目录选择

- 日期：2027-01-02
- 版本：`feat/args-components`，基线 `e7bd61f` 加本地改动
- 环境：Windows 11 Pro（10.0.26300.10251），Flutter Windows Debug

## 做了什么与结果

1. 在运行中的 Windows Debug 应用热重载，打开「主页 → 组件 → 参数夹具」。整数、单行文本、文件路径和目录路径的下划线左右对齐；通过大纲跳到多行输入，输入框两端也对齐，长说明默认显示两行并提供展开入口。
2. 点击文件路径尾部按钮。Windows 弹出 `Select File`；选择仓库的 `README.md` 后，路径回填到原输入框。
3. 点击目录路径尾部按钮。Windows 弹出 `Select Folder`；点取消后目录仍为 `config`。再次打开并确认仓库的 `docs`，路径回填并显示“已保存”。这两项只使用夹具假数据接口，测试值恢复后未修改夹具文件。

4. 用 `flutter run -d windows --no-pub --dart-define=OASX_LAYOUT_ENTRY=main` 重新构建启动，再打开夹具的开关和按钮分组。开关旁没有额外状态文字；按钮两次点击在选中（填充与对勾）和未选中间切换，并显示“已保存”。

## 没覆盖

- Android 和 Web：未运行本轮应用。已用 `flutter devices` 确认能发现下列目标；本轮原生交互实测仅在 Windows，未启动其他平台的构建。Web 不显示原生浏览入口，仍允许手输。
- iOS、macOS、Linux：未运行；本轮 Windows 主机的设备列表未包含这些目标。
- 未连接真实 OAS 后端，也未覆盖 Windows 输入法。

本轮 `flutter devices` 输出（省略设备地址）：

```text
Found 4 connected devices:
  SM G9900 (mobile)   • android-x64    • Android 15 (API 35)
  Windows (desktop)  • windows-x64    • Microsoft Windows [Version 10.0.26300.10251]
  Chrome (web)       • web-javascript • Google Chrome 159.0.8154.113
  Edge (web)         • web-javascript • Microsoft Edge 159.0.4402.78
```
