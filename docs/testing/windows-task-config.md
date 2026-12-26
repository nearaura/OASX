# Windows · 任务实例与显示方案配置

- 日期：2026-12-26
- 版本 / 提交：基于 `origin/solana` `5441c8f` 的 `style/submenu` 工作树，未提交；Flutter 3.50.1、Dart 3.14.0
- 设备与环境：Windows 11 Pro 10.0.26300，Windows 桌面 debug，1600×900；窄屏 420×850

## 依据

- [submenu 设计与规范](../openspec/changes/submenu/design.md)：任务定义卡片、设备抬头、固定总览、底部搜索与唯一任务配置入口。navigator 仅提供入口装配和路由骨架。
- [tasks-instances](../openspec/changes/tasks-instances/tasks.md)：根级任务实例 / 显示方案 / 分组状态、任务配置页、方案栏、分组与实例管理、验证记录。
- 右侧「总览展示编排栏」、一级菜单样式和点击行为不在本轮改动范围内。

## 做了什么

1. 在 `app/` 运行 `dart format --output=none --set-exit-if-changed lib test`、`flutter analyze`、`flutter test test/arch`、相关状态和页面测试，以及完整 `flutter test`。
2. 运行 `flutter build windows --debug --dart-define=OASX_LAYOUT_ENTRY=main`，启动 `build\windows\x64\runner\Debug\oasx.exe` 进入 `homeview`。
3. 点击一级菜单 `oas1`，打开左侧任务定义卡片，点击「总览」；展开「日常 / 御魂 / 未分组」分组，保存卡片截图。
4. 点击底部搜索框右侧的齿轮「任务配置」进入 `/instances/oas1/taskconfigview`，确认左侧卡片仍保留、没有弹窗或遮罩；保存方案栏、分组树和分组操作截图。
5. 打开实例「更多」菜单，确认「编辑调度与参数」继续打开现有参数页；确认实例菜单包含重命名、复制、移动到分组、未分组和删除；保存实例菜单截图。
6. 在方案栏打开「更多」，对 `default` 显示方案执行删除并确认；后端响应「默认显示方案不能删除」，方案仍在。保存反馈截图。
7. 在方案选择器切换到「团本方案」，确认树只显示该方案的分组；再切回「默认方案」。
8. 将窗口缩到 420×850，确认方案栏、任务树和操作入口使用单列且未横向溢出；保存窄屏截图后恢复 1600×900。
9. 点击「返回总览」，确认路径回到 `/instances/oas1/overview`，调度器、运行队列和日志恢复，左侧任务卡片保留并保持展开；保存返回截图。

## 结果

- 左侧任务定义卡片顶部显示设备图、设备名、ADB 和在线状态点；设备图支持 MuMu 模拟器、阴阳师桌面版、雷电模拟器和未设置四种基础图像。在线时显示 Figma 绿点，离线时保留同一设备图并隐藏绿点，状态点只表示设备在线。底部只有搜索框和齿轮「任务配置」入口；设备抬头和底部工具区不在任务树内。图标来源、尺寸和限制见 [windows-submenu.md](windows-submenu.md) 的「图标资源」。
- 配置页顶部为紧凑方案栏：当前方案、短类型标签、复制 / 重命名 / 删除入口和添加方案按钮；下方只渲染当前方案的「任务分组 → 任务实例」两级树，没有模板层，方案也不作为树结点。
- 分组卡提供拖动把手、始终可见的上移 / 下移、更多菜单（重命名 / 复制 / 删除）；实例行提供拖动把手、开关、编辑标签和更多菜单（编辑调度与参数 / 重命名 / 复制 / 移动到分组 / 未分组 / 删除）。
- 新建方案初始没有用户分组，实例进入「未分组」；复制方案复制分组、顺序和归属但不复制实例；删除方案不删除实例。方案和分组名称允许重名，任务实例名按同一 OAS 实例 + 模板唯一。
- 新建和复制实例默认停用并进入当前方案「未分组」；行内重命名在输入时提示「同一模板下已存在该实例名」，不覆盖已有实例；删除运行中实例前显示运行风险，取消后实例不变。
- `default` 显示方案和 `default` 任务实例都不在前端预先禁止删除，确认后交给后端；后端拒绝时显示原因并保留方案 / 实例及全部方案引用。
- 当前显示方案按 OAS 实例记忆；方案删除或不可用时回退到剩余方案列表第一个，没有剩余方案时显示创建空态。
- 窄屏下配置页使用单列，方案栏和树没有横向滚动；`task-config-return`、`task-scheme-selector` 和任务树仍可用。
- 返回总览后恢复调度器、运行队列和日志；左侧卡片保留以及展开状态保持。
- 范围边界：未实现右侧总览展示编排栏，未增加总览 / 设置页的任务实例入口，未新增 scheduler / params 编辑器，一级菜单沿用原有图标、颜色和点击行为。

## 自动检查

| 命令（`app/` 下） | 结果 |
| --- | --- |
| `dart format --output=none --set-exit-if-changed lib test` | 358 个文件，0 个改动，通过 |
| `flutter analyze` | No issues found |
| `flutter test test/state/tasks_state_test.dart` | 14 项通过 |
| `flutter test test/page_skeleton_test.dart` | 44 项通过 |
| `flutter test test/arch` | 43 项通过 |
| `flutter test test/ui/submenu/tree_view_test.dart test/ui/submenu/component_submenu_view_test.dart` | 16 项通过 |
| `flutter test test/l10n` | 24 项通过 |
| `flutter test` | 733 项通过 |
| `dart run tool/check_store_boundary.dart` | 本轮未运行；未改动 `store/` |

覆盖点对应：

- 1.x 数据模型与 fixture：`tasks_state_test.dart` 的 fixture、稳定 ID、默认名、未分组、多方案复用和当前方案回退测试。
- 2.x 显示方案：新建 / 复制 / 重命名 / 切换、默认删除由后端决定、拒绝时保留、回退、空态以及方案 / 分组重名允许的测试。
- 3.x 配置页与路由：`page_skeleton_test.dart` 的入口进入、深链直达、页面层级、返回总览、左侧卡片保留、无弹窗遮罩和路由元数据测试。
- 4.x 分组管理：状态测试覆盖创建 / 复制 / 重命名 / 删除、删除后实例进入未分组、上移 / 下移与拖拽落点语义等价；页面测试覆盖上移、分组创建、方案删除确认和未分组卡。
- 5.x 任务实例：页面测试覆盖创建、重命名即时重名校验、启停、移动归组、删除风险、默认实例后端拒绝、已有设置页入口；状态测试覆盖复制默认停用、唯一归属和删除清理全部方案引用。
- 6.x 边界：`import_direction_test.dart` 新增子菜单不导入任务配置域、任务配置不反向依赖其他业务 UI 域的守卫；窄屏和弹层边界由页面测试覆盖。
- 7.x 验证：本条记录即 Windows debug 验收和跨平台缺口说明。

## 截图（Windows debug）

- [任务配置页：方案栏、分组树和实例行](windows-task-config.png)
- [任务配置页：实例更多操作](windows-task-config-instance-menu.png)
- [任务配置页：默认显示方案删除被后端拒绝](windows-task-config-default-rejected.png)
- [任务配置页：420×850 窄屏](windows-task-config-narrow.png)
- [任务配置页返回总览](windows-task-overview-return.png)
- [任务定义卡片：雷电设备抬头、独立总览、分组与实例、底部搜索与配置齿轮](windows-submenu-task-card.png)
- [任务定义卡片：420×850 窄屏顺序](windows-submenu-task-card-narrow.png)

## 平台缺口

本轮没有在 Web 或 Android 上实际启动应用。设备探测命令和当轮输出如下：

```text
$ flutter devices
Found 4 connected devices:
  SM G9900 (mobile) • 127.0.0.1:16384 • android-x64    • Android 15 (API 35)
  Windows (desktop) • windows         • windows-x64    • Microsoft Windows [Version 10.0.26300.10251]
  Chrome (web)      • chrome          • web-javascript • Google Chrome 159.0.8154.113
  Edge (web)        • edge            • web-javascript • Microsoft Edge 159.0.4402.78

$ flutter emulators
1 available emulator:
Id           • Name          • Manufacturer • Platform
Medium_Phone • Medium Phone  • Generic      • android

$ adb devices
List of devices attached
127.0.0.1:16384	device
```

设备可见，但本轮未对 Web / Android 执行实际运行和截图验证；缺口是这两个平台的真实窗口 / 设备验收，以及平台字体、滚动和窗口约束下的分支树表现。已有自动化测试只证明布局与交互逻辑，不替代这两个平台上的实际运行。
