# Windows · 子菜单域与交互修正

- 日期：2026-12-26
- 版本 / 提交：基于 `origin/solana` `5441c8f` 的 `style/submenu` 工作树，未提交；Flutter 3.50.1、Dart 3.14.0
- 设备与环境：Windows 11 Pro 10.0.26300，Windows 桌面 debug，1600×900 窗口；窄屏额外检查 420×850

## 做了什么

1. 将 `style/submenu` 拉平到最新 `origin/solana`（`5441c8f`），处理 `ui/common/navigator/menu_data.dart` 与 `docs/openspec/changes/theme/polish-guide.md` 的冲突；按上游 l10n 缓存守卫调整子菜单路由元数据，并将上游默认主题 `dusk` 对齐到子菜单测试。
2. 二级菜单尾部信息改为标签左对齐、尾部在可用宽度内右对齐；标签本身超出时隐藏尾部，尾部过长时先截断。
3. 在 `app/` 运行 `dart format --output=none --set-exit-if-changed lib test`、`flutter analyze`、子菜单与页面骨架测试、`flutter test test/arch`、外观状态测试和完整 `flutter test`。
4. 运行 `flutter run -d windows --no-pub --dart-define=OASX_LAYOUT_ENTRY=main` 进入主页；在左侧二级菜单展开「组件」分组，检查分支行整行切换、子级缩进和行内展开指示；进入「子菜单」样式展示页。
5. 检查展示页五档图标样式各一行、每行五个场景：基础与选中、分支展开与收起、长标签与长尾部、窄屏进入、启用与停用。确认可见尾部右对齐、超长标签隐藏尾部；样例只使用本地状态，点击行为由自动化测试覆盖。
6. 进入设置 → 外观，确认「子菜单图标样式」区域并截图；五张预览卡的选择与持久化由自动化测试覆盖，窄屏下卡片自动换行。
7. 实现 navigator 第 3 节：每个 OAS 实例的二级菜单改为任务定义卡片，顶部固定设备抬头（设备图、设备名、ADB 和在线状态点），随后固定「总览」，树来自当前显示方案的分组与实例，底部是搜索和唯一的齿轮「任务配置」入口；同一模板的多个实例使用不同稳定 ID，`default` 显示名省略 `@default`，停用行使用主题较浅前景色。
8. 实现 tasks-instances 第 1–7 节：根级 `state/tasks/` 数据与 fixture、`TaskConfigView` 页面（`/instances/:instanceId/taskconfigview`）、显示方案栏、分组树、分组与实例管理、页面级返回总览和完整测试；配置页验收记录见 [windows-task-config.md](windows-task-config.md)。
9. 图标资源：展示页设备抬头覆盖 MuMu 模拟器、阴阳师桌面版、雷电模拟器和未设置四种基础图像，图像按 28×28 显示。OAS 实际任务卡片当前使用雷电模拟器样例。OAS 一级菜单保持 Material `Icons.play_circle`。

## 图标资源

| 用途 | 文件 | 尺寸 | 来源 | 显示 |
| --- | --- | --- | --- | --- |
| 设备抬头（MuMu） | `app/assets/icons/mumu-32.png` | 32×32 RGBA | 仓库资源 | 28×28，圆角裁切；在线时右上角叠加 Figma 绿点，离线时保留原图并隐藏绿点 |
| 设备抬头（阴阳师桌面版） | `app/assets/icons/onmyoji-32.png` | 32×32 RGBA | 仓库资源 | 28×28，圆角裁切；在线时右上角叠加 Figma 绿点，离线时保留原图并隐藏绿点 |
| 设备抬头（雷电） | `app/assets/icons/ldplayer.png` | 32×32 RGBA | 仓库资源 | 28×28，圆角裁切；在线时右上角叠加 Figma 绿点，离线时保留原图并隐藏绿点 |
| 设备抬头（未设置） | 主题设备占位图 | — | 主题资源 | 28×28，占位图在线时叠加绿点，离线时隐藏绿点 |

- 四种设备图统一按 28×28 显示，在线状态只通过右上角绿点表示。绿点尺寸和位置以 Figma 对照为准。
- 设备 fixture 为 `LDPlayer` / `127.0.0.1:5555`；在线状态在设备图右上角显示绿色圆点，离线保留同一设备图并隐藏绿点。当前能力同时覆盖 MuMu、阴阳师桌面版、雷电和未设置四种设备基础图。
- 未设置状态使用主题 `taskDeviceIcon` 占位图，不套用任何模拟器图标。一级菜单当前全部使用 Material 图标，OAS 实例为 `Icons.play_circle`。
- `onmyoji.png`（256×256）保留为高分辨率备用资源，展示页使用 `onmyoji-32.png`。设备图通过设备类型映射选择，不在视图中硬编码单一品牌。
- 设备图标只用于本机设备识别，不替换应用图标，也不进入发布图标流程。

## 任务定义卡片（navigator 3）

- 顶部显示设备品牌图标、设备名、ADB 地址和在线状态点；不提供设备列表或切换，离线设备仍保留卡片且隐藏绿点。状态点只表示设备在线，不表示 OASX 或 ADB 连接结果。
- 「总览」是独立固定行，位于任务分组之前；通用「任务」父分支已移除，不增加显示方案或模板层级。
- 任务分组是树的第一层、实例是第二层，分组可以混合模板；未分配实例进入「未分组」。任务行保持 32 行高、左侧图标、行内分支指示、右侧右对齐尾部和既有展开状态。
- 任务显示名为 `模板@实例名`，`default` 省略 `@default`；同模板多个实例共用模板图标，图标跟随五档 `SubmenuIconStyle`。停用只通过主题较浅前景色表达，不增加开关、状态文字、状态点、状态胶囊或行内设置按钮。
- 搜索支持分组名和实例显示名，输入为空恢复完整树；搜索不改变当前选择和已保存的展开状态，也不改变当前路由。
- 底部是搜索框和唯一的齿轮图标按钮，没有文字「任务配置」按钮；搜索占位为「搜索实例 / 分组」，齿轮 tooltip 为「任务配置」。齿轮进入页面级任务配置页；左侧卡片保留，不使用弹窗或遮罩。返回总览后恢复调度器、运行队列和日志，左侧任务选择与展开状态保持。

## 结果

- 二级菜单「组件」分组展开后显示「基础组件、列表与卡片、反馈与空态、布局与滚动、动效与图形、风险与系统、子菜单」；点击组件的整行只切换展开，没有进入首个叶结点。
- 展示页同时显示五档图标样式和五类场景。基础、分支和长文本场景中的可见尾部行出现右对齐的「同步中」；长文本卡片的超长标签行按标签优先隐藏尾部。窄屏样例只有叶结点行显示 `>`，分支行不显示；「启用与停用」卡片成对显示启用和停用两行。停用行的图标和标签使用主题 `textDisabled` 浅色，由 `tree_view_test` 断言。
- 外观页的「子菜单图标样式」区域显示五张预览卡，默认半饱满，窄屏下自动换行。
- 任务定义卡片显示 `LDPlayer` 设备抬头、独立总览、当前显示方案的「日常 / 御魂 / 结界与探索 / 未分组」分组、`日常任务@extra` 等额外实例、停用实例的浅色行，底部搜索框和齿轮「任务配置」入口；OAS 一级菜单为 Material `Icons.play_circle`。点击同模板的 `御魂整理@xx1` 与 `御魂整理@xx2` 分别进入 `/instances/oas1/argsview/patrol_xx1` 和 `/instances/oas1/argsview/patrol_xx2`。
- 任务配置页是真实主视图；左侧卡片保留，无弹窗遮罩。配置页截图、实例菜单、默认方案删除被后端拒绝、420×850 窄屏和返回总览见 [windows-task-config.md](windows-task-config.md)。
- 自动检查结果：

| 命令（`app/` 下） | 结果 |
| --- | --- |
| `dart format --output=none --set-exit-if-changed lib test` | 358 个文件，0 个改动，通过 |
| `flutter analyze` | No issues found |
| `flutter test test/ui/submenu/tree_view_test.dart test/ui/submenu/component_submenu_view_test.dart` | 16 项通过 |
| `flutter test test/state/tasks_state_test.dart` | 14 项通过 |
| `flutter test test/page_skeleton_test.dart` | 44 项通过 |
| `flutter test test/arch` | 43 项通过 |
| `flutter test test/l10n` | 24 项通过 |
| `flutter test` | 733 项通过 |
| `dart run tool/check_store_boundary.dart` | 本轮未运行；未改动 `store/` |

截图（Windows debug、1600×900，除非注明）：

- [二级子菜单：组件分组展开](windows-submenu.png)
- [外观：图标样式预览卡](windows-appearance-icon-style.png)
- [子菜单样式展示页：五档图标样式与五类场景，含右对齐尾部与启用/停用](windows-submenu-showcase.png)
- [任务定义卡片：雷电设备抬头、独立总览、分组与实例、底部搜索与配置齿轮](windows-submenu-task-card.png)
- [任务定义卡片：420×850 窄屏顺序](windows-submenu-task-card-narrow.png)
- [任务配置页](windows-task-config.png)
- [任务配置页：实例更多操作](windows-task-config-instance-menu.png)
- [任务配置页：默认显示方案删除被后端拒绝](windows-task-config-default-rejected.png)
- [任务配置页：420×850 窄屏](windows-task-config-narrow.png)
- [任务配置页返回总览](windows-task-overview-return.png)

## 没覆盖

- 本轮重新验证只做 Windows debug 实际运行。Web 和 Android 未实际启动验证；设备探测命令和输出、以及本轮缺口记录在 [windows-task-config.md](windows-task-config.md)。
- 未逐一检查所有主题包、明暗模式和更窄窗口下的停用态对比度；更窄窗口下展示页依赖横向滚动。
