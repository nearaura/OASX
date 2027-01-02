# Windows · 参数分组操作

- 日期：2027-01-02
- 版本：`feat/args-components`，基线 `e7bd61f` 加本地改动
- 环境：Windows 11，Flutter Windows Debug；在用 `flutter run -d windows --no-pub --dart-define=OASX_LAYOUT_ENTRY=main` 启动的会话中热重启

## 做了什么与结果

1. 打开「主页 → 组件 → 参数夹具」。组头右侧从左到右是重置、导入、导出、折叠；点击原右侧大纲仍能定位分组。
2. 点击「输入」分组的导入图标。模态窗口显示「导入『输入』分组」、可输入的多行 JSON 文本框及取消和确认按钮；空白时确认禁用，输入框取得键盘焦点。

## 没覆盖

- Windows 实测只覆盖布局、打开弹窗与焦点；确认导入、失败留在弹窗、取消、重置和剪贴板写入由自动化测试覆盖，本轮未在系统剪贴板上实测。
- Android 和 Web 未运行应用，本轮仅进行 Windows Debug 检查。iOS、macOS、Linux 未运行。
- 分组写入使用夹具假数据接口，未接真实 OAS 服务。

本轮 `flutter devices` 输出（省略设备地址）：

```text
Found 4 connected devices:
  SM G9900 (mobile)   • android-x64    • Android 15 (API 35)
  Windows (desktop)  • windows-x64    • Microsoft Windows [Version 10.0.26300.10251]
  Chrome (web)       • web-javascript • Google Chrome 159.0.8154.113
  Edge (web)         • web-javascript • Microsoft Edge 159.0.4402.78
```
