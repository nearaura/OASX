---
name: liquid-glass-widgets
description: "`liquid_glass_widgets` 的掌握指南与架构规则。只要生成、重构或审查使用液态玻璃、iOS 26/27 美学、`GlassScaffold`、`GlassTabBar`、`GlassModalSheet` 或任何 `Glass*` 组件的 Flutter UI 代码，就应触发本技能。"
---

# Liquid Glass Widgets — AI Agent 指南

本技能规定了使用 `liquid_glass_widgets` 构建 Flutter 应用时的架构、设计原则、API 字典和严格的实现规则。

生成、重构或审查 UI 代码时，请严格遵循本指南，以确保高度还原的视觉效果、60/120 fps 的 GPU 性能，以及零臆造内容。

---

## 1. 核心架构规则（强制）

### 规则 1：玻璃是托盘，而不是包装器

iOS 26 设计系统中的玻璃仅用于**导航层和控件层**，也就是位于内容上方的悬浮界面元素。
- **应将玻璃用于：**导航栏（`GlassAppBar`）、标签栏（`GlassTabBar`）、悬浮按钮（`GlassButton`、`GlassIconButton`）、工具栏、模态表单（`GlassModalSheet`）、对话框（`GlassDialog`）以及独立的悬浮卡片（`GlassContainer.card`）。
- **不要将玻璃用于：**全屏背景、密集列表项、视频播放器、图片画廊或文章正文。背景应使用有层次的壁纸或渐变；内容卡片应保持干净且易读。滚动列表中的卡片和输入控件应使用 `surfaceStyle: GlassSurfaceStyle.solid`（适用于 `GlassContainer.card`、`GlassGroupedSection`、`GlassReorderableList.grouped`、`GlassDisclosureGroup.standalone`、`GlassDatePicker`、`GlassMultiDatePicker`、`GlassTextField`、`GlassSearchBar`、`GlassTextArea`、`GlassPasswordField` 或 `GlassPicker`）：这是与原生 iOS 插入分组列表相匹配的扁平不透明卡片或半透明输入区域。放在 solid 卡片/分组中的输入框和选择器，会通过 `InheritedGlassSurfaceStyle` 自动继承 `solid`。`glass` 是 1.x 的默认值；在 2.0.0 中，默认值会改为 `solid`。

### 规则 2：绝不要在折射玻璃中嵌套折射玻璃

将折射玻璃 Widget 放在另一个折射玻璃容器中，是光学效果和性能方面都不理想的做法。
- **关键反模式：**将 `GlassButton`、`GlassIconButton` 或 `GlassChip` 放入 `GlassContainer.card`、`GlassGroupedSection` 或 `GlassContainer` 中。
- **为什么？**这些控件自身带有持久的折射表面。嵌套会造成严重的双重折射失真、裁剪弹簧果冻动画，并浪费 GPU 填充率。
- **例外——`GlassSwitch`、`GlassSlider`、`GlassSegmentedControl`：**它们的玻璃效果是暂时的（只有拇指或胶囊在触摸或移动时才会变成玻璃；静止时呈扁平样式），因此可以安全地放在 `surfaceStyle: GlassSurfaceStyle.solid` 的 `GlassContainer.card` / `GlassGroupedSection` 中，因为其中根本没有玻璃层。这正是原生 iOS“设置”页面采用的模式。在默认的 `glass` 卡片中，建议将它们放在卡片外部。
- **正确模式：**
  - 在 `solid` 卡片或 `GlassGroupedSection` 中：标准文本和图标、`GlassListTile`、`GlassTextField` / `GlassSearchBar` / `GlassTextArea` / `GlassPasswordField` / `GlassPicker`（自动继承 `solid` 的输入区域样式）、`GlassSwitch`、`GlassSlider` 和 `GlassSegmentedControl`。
  - 在 `glass` 卡片中：标准文本、图标以及非折射控件（或 `GlassListTile`，它没有内部玻璃层）。
  - 在卡片外部或页面托盘上：`GlassSegmentedControl`、`GlassButton`、`GlassSlider`，或独立的 `GlassSwitch(useOwnLayer: true)`。

### 规则 3：只使用一个公共导入入口
- **始终使用：**`import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';`
- **绝不要导入：**`package:liquid_glass_widgets/src/...`。
- **绝不要直接实例化：**`LiquidGlass(...)`，它是仅供 Impeller 使用的内部渲染器。始终使用 `AdaptiveGlass` 或高层级的 `Glass*` Widget。

### 规则 4：禁止使用 1.0 之前的过时 API
- `GlassBottomBar` 和 `GlassSearchableBottomBar` 已在 v1.0.0 中**删除**。
- **始终使用：**`GlassTabBar.bottom(...)` 或 `GlassTabBar.searchable(...)`。

### 规则 5：遵守质量等级
- **`GlassQuality.standard`：**95% 的控件、卡片和输入框的默认等级。使用高度优化的单遍片段着色器。
- **`GlassQuality.premium`：**采用多遍 Impeller 着色器，提供色散、逼真的折射和动态高光。仅用于持久的导航栏（`GlassAppBar`、`GlassTabBar`）和主视觉表面。`GlassScaffold` 会自动将其导航栏提升到 premium。
- **`GlassQuality.minimal`：**轻量、无着色器的后备方案（仅使用 `BackdropFilter`）。用于超密集滚动列表或低功耗模式。

---

## 2. 应用生命周期与初始化

在 `main.dart` 中，始终在 `runApp()` 之前初始化着色器管线，并使用 `LiquidGlassWidgets.wrap()` 包裹应用。

```dart
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // 并行预热片段着色器，避免首帧白屏或着色器卡顿
  await LiquidGlassWidgets.initialize();

  runApp(
    LiquidGlassWidgets.wrap(
      adaptiveQuality: true, // 动态评估设备的光栅预算并调整质量
      respectSystemAccessibility: true, // 在“减弱动态效果”/“降低透明度”开启时自动降低效果

      // 对 Material 应用至关重要：在不让引擎导入 flutter/material 的情况下桥接 Material 的 ThemeMode
      brightnessResolver: Theme.maybeBrightnessOf,

      // 推荐使用 GlassThemeData.simple 构造函数——将相同设置应用于明暗模式，
      // 并叠加到库内置的各模式默认值之上。
      // 只有需要精细控制各模式时，才使用 GlassThemeData(light: ..., dark: ...)。
      theme: GlassThemeData.simple(
        blur: 12,
        thickness: 25,
        quality: GlassQuality.standard,
      ),
      child: const MyApp(),
    ),
  );
}
```

---

## 3. 屏幕架构：`GlassScaffold`

对于包含液态玻璃导航栏或悬浮表面的任何屏幕，**始终使用 `GlassScaffold`，不要使用 Flutter 内置的 `Scaffold`**。

`GlassScaffold` 会自动解决复杂的合成问题：
1. **保证 Z 顺序：**应用栏和底部栏绘制在滚动主体内容之上，避免主体卡片覆盖导航按钮。
2. **边缘渐隐：**内容滚动到栏下方时平滑淡出（`.scrollEdgeEffectStyle(.soft)`，与 iOS 26 一致）。
3. **感知内容亮度：**根据下方滚动内容的亮度，动态在浅色和深色之间切换应用栏图标与文字。
4. **自动内边距：**自动处理安全区域和栏高度。

```dart
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      // 1. 壁纸背景（图片、渐变或纯色）
      background: Image.asset('assets/wallpaper.jpg', fit: BoxFit.cover),
      contentAwareBrightness: true,

      // 2. 导航栏
      // GlassAppBar 使用 `actions`（List<Widget>），而不是 `trailing`。
      appBar: GlassAppBar(
        title: const Text('Dashboard'),
        actions: [
          GlassIconButton(
            icon: const Icon(CupertinoIcons.bell_fill),
            onPressed: () => _openNotifications(),
          ),
        ],
      ),

      // 3. 统一的底部标签栏
      bottomBar: GlassTabBar.bottom(
        selectedIndex: _selectedTab,
        onTabSelected: (index) => setState(() => _selectedTab = index),
        tabs: const [
          GlassTab(icon: Icon(CupertinoIcons.house_fill), label: 'Home'),
          GlassTab(icon: Icon(CupertinoIcons.chart_bar_fill), label: 'Stats'),
          GlassTab(icon: Icon(CupertinoIcons.gear_alt_fill), label: 'Settings'),
        ],
      ),

      // 4. 可滚动的主体内容
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        children: [
          // 内容卡片保持不透明，也可以使用 GlassContainer.card 进行分组
          GlassGroupedSection(
            header: const Text('ACCOUNT'),
            children: [
              GlassListTile(
                leading: const Icon(CupertinoIcons.person_fill),
                title: const Text('Profile'),
                trailing: GlassListTile.chevron,
                onTap: () {},
              ),
              GlassListTile(
                leading: const Icon(CupertinoIcons.lock_shield_fill),
                title: const Text('Privacy & Security'),
                trailing: GlassListTile.chevron,
                onTap: () {},
              ),
            ],
          ),
        ],
      ),
    );
  }
}
```

---

## 4. 组件字典与替换表

生成 Flutter UI 时，请用原生液态玻璃对应组件替换标准 Flutter Widget：

| Flutter 标准 Widget | 液态玻璃替代组件 | 主要使用说明 |
| :--- | :--- | :--- |
| `Scaffold` | `GlassScaffold` | 处理 Z 顺序、边缘渐隐和感知内容亮度。 |
| `AppBar` / `CupertinoNavigationBar` | `GlassAppBar` | 默认采用透明的 iOS 26 样式。支持用于凝胶变形的 `.pinned`。 |
| `BottomNavigationBar` / `CupertinoTabBar` | `GlassTabBar.bottom` | 统一的玻璃导航胶囊。`GlassBottomBar` 已删除。 |
| 滚动时折叠为所选标签的底部导航 | `GlassTabBar.minimizable` | 滚动时缩小为单个胶囊；支持可选的尾部操作按钮。 |
| `ElevatedButton` / `CupertinoButton` | `GlassButton` | 带挤压与拉伸物理效果以及触摸光晕的折射按钮。 |
| `IconButton` | `GlassIconButton` | 带 `onPressed` 的折射圆形/圆角方形按钮。 |
| `PopupMenuButton` / 下拉菜单 | `GlassPullDownButton` | 组合触发按钮与 `GlassMenu`。 |
| `CupertinoSegmentedControl` | `GlassSegmentedControl<T>` | 带果冻物理效果的流体动画玻璃指示器。在 `solid` 卡片内使用没问题；在 `glass` 卡片中应放在卡片外部。 |
| `Switch` / `CupertinoSwitch` | `GlassSwitch` | 流畅的弹簧跳动动画。独立使用时设置 `useOwnLayer: true`。 |
| `Slider` / `CupertinoSlider` | `GlassSlider` | 带可拖动果冻拇指和触觉吸附的玻璃轨道。 |
| `Card` | `GlassContainer.card` | 用于组织内容的容器（扁平列表卡片使用 `surfaceStyle: GlassSurfaceStyle.solid`）。其中的内容保持不透明。 |
| 分组 `ListView` | `GlassGroupedSection` | 插入式分组列表容器，会自动在 `GlassListTile` 之间添加分隔线。 |
| `ListTile` | `GlassListTile` | 分组行项目。在 `GlassGroupedSection` 内共享父级玻璃层。 |
| `Divider` | `GlassDivider` | 细微的折射分隔线。 |
| `Dismissible` / SwiftUI `.swipeActions` | `GlassSwipeActions`（或 `GlassListTile.trailingSwipeActions` / `leadingSwipeActions`） | 带全滑动操作的前置/尾部圆形操作按钮。使用 `GlassSwipeActionScope` 包裹列表，使同时只打开一行。参见第 6 节。 |
| `ExpansionTile` / SwiftUI `DisclosureGroup` | `GlassDisclosureGroup` | 带旋转箭头的手风琴。可在 `GlassGroupedSection` 内使用，或使用 `GlassDisclosureGroup.standalone(surfaceStyle: ...)` 创建独立卡片。 |
| `ReorderableListView` + 编辑开关 | `GlassEditScope` + `GlassEditButton` + `GlassReorderableList.grouped` | 支持删除徽章、重排拖柄和选择的编辑模式。参见第 6 节。 |
| 长按上下文菜单 / SwiftUI `.contextMenu` | `GlassContextMenu`（或 `.glassContextMenu()`、`GlassListTile.contextMenuActions`） | 抬起行项目的菜单，可选 `previewBuilder`。点击触发的菜单使用 `GlassPullDownButton`。 |
| 全屏 `showDialog` / `.fullScreenCover` | `showGlassFullScreenCover` + `GlassFullScreenCover` | 边到边上滑盖层，支持向下滑动关闭。 |
| `showDatePicker` / `CupertinoDatePicker` | `GlassDatePicker`（`.compact`、`.graphical`、`.wheel`）、`GlassMultiDatePicker` | `showGlassDatePicker(...)` 返回 `DateTime?`。 |
| `Navigator.push` 行项目 / SwiftUI `NavigationStack` | `GlassNavigationStack` + `GlassNavigationLink` | 通过 `destinations` 使用类型化的 `value` 路由，或使用 `destination` 构建器。 |
| `TextField` / `CupertinoTextField` | `GlassTextField` / `GlassSearchBar` / `GlassTextArea` / `GlassPasswordField` / `GlassPicker` | 带按压光晕/缩放效果的折射玻璃输入框（`glass`），或无着色器的 iOS `tertiarySystemFill` 输入区域（使用 `surfaceStyle: GlassSurfaceStyle.solid`，或在 solid 卡片内自动继承）。 |
| `showModalBottomSheet` | `GlassModalSheet.show` | 支持窥视、半屏和全屏多档位的流体表单，带弹簧物理效果。 |
| `showDialog` / `CupertinoAlertDialog` | `GlassDialog.show` | 液态玻璃模态提示框，带 `GlassDialogAction` 按钮。 |
| `SnackBar` / 横幅 | `GlassToast` | 悬浮的玻璃 HUD 横幅。 |

---

## 5. 覆盖层：模态表单、对话框与过渡

### GlassModalSheet

使用不同档位呈现 iOS 26 流体模态表单：

```dart
GlassModalSheet.show(
  context: context,
  initialState: GlassSheetState.half,
  halfSize: 0.5,
  peekSize: 90.0,
  builder: (sheetContext) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: const [
        Text(
          'Modal Sheet Content',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ],
    );
  },
);
```

### GlassDialog

呈现原生风格的警告对话框：

```dart
GlassDialog.show(
  context: context,
  title: 'Discard Draft?',
  message: 'This action cannot be reversed.',
  actions: [
    GlassDialogAction(
      label: 'Cancel',
      onPressed: () => Navigator.of(context).pop(),
    ),
    GlassDialogAction(
      label: 'Discard',
      isDestructive: true,
      onPressed: () {
        Navigator.of(context).pop();
        _discardDraft();
      },
    ),
  ],
);
```

### GlassMenu 子菜单

给 `GlassMenuItem` 设置 `submenu` 列表，即可在父级上方打开原生 iOS 风格卡片（父级会后退并变暗；点击卡片标题或露出的父级区域会收起一层）。子菜单可以嵌套。`GlassMenu` 和 `GlassPullDownButton` 均支持此功能：

```dart
GlassPullDownButton(
  icon: const Icon(CupertinoIcons.ellipsis_circle),
  items: [
    GlassMenuItem(
      title: 'Share…',
      icon: const Icon(CupertinoIcons.share),
      // 必须提供 onTap，但子菜单行不会调用它：
      // 激活该行会打开卡片。
      onTap: () {},
      submenu: [
        GlassMenuItem(title: 'Messages', icon: const Icon(CupertinoIcons.chat_bubble_fill), onTap: _sendMessage),
        GlassMenuItem(title: 'Mail', icon: const Icon(CupertinoIcons.mail_solid), onTap: _sendMail),
      ],
    ),
    const GlassMenuDivider(),
    GlassMenuItem(title: 'Delete', icon: const Icon(CupertinoIcons.trash), isDestructive: true, onTap: _delete),
  ],
)
```

- 子菜单行会自动显示箭头，除非你传入 `trailing`。
- **不要**在条目的 `onTap` 中打开第二个 `GlassMenu` 来构建嵌套菜单；请使用 `submenu`。

### GlassMaterialize

对于动态出现或消失的 Widget，请使用 `GlassMaterialize`，以匹配 iOS 26 的渐进式除雾过渡效果：

```dart
GlassMaterialize(
  visible: _showFilterPill,
  // GlassChip.label 是 String，而不是 Widget
  child: GlassChip(
    label: 'Active Filters',
    onDeleted: () => setState(() => _showFilterPill = false),
  ),
)
```

---

## 6. 列表、选择器与声明式导航

在列表卡片（`GlassGroupedSection`、`GlassReorderableList.grouped`、`GlassDisclosureGroup.standalone`、日期选择器）和独立的滚动输入框（`GlassTextField`、`GlassSearchBar`、`GlassTextArea`、`GlassPasswordField`、`GlassPicker`）上使用 `surfaceStyle: GlassSurfaceStyle.solid`。放在 solid 卡片或 `GlassGroupedSection` 内的输入框，会通过 `InheritedGlassSurfaceStyle` 自动继承 `GlassSurfaceStyle.solid`。如果要为整个应用采用 iOS 27 材质，请将 `theme: const GlassThemeData.ios27()` 传给 `LiquidGlassWidgets.wrap()`（或将子树包裹在 `GlassTheme(data: const GlassThemeData.ios27(), ...)` 中）。

### 滑动操作、上下文菜单与折叠组
```dart
GlassSwipeActionScope(               // 同时只打开一行；包裹整个列表
  child: ListView(children: [
    GlassGroupedSection(
      surfaceStyle: GlassSurfaceStyle.solid,
      children: [
        GlassListTile(
          title: const Text('Alex Rivera'),
          trailingSwipeActions: [
            GlassSwipeAction(
              icon: const Icon(CupertinoIcons.trash),
              label: const Text('Delete'),
              isDestructive: true,
              onTap: _delete,        // GlassSwipeAction 使用 onTap
            ),
          ],
          onDismissed: _delete,      // 完整滑动后收起
          contextMenuActions: [
            GlassContextMenuAction(
              icon: const Icon(CupertinoIcons.star),
              child: const Text('Favorite'),   // 标签参数是 `child`，处理器是 `onPressed`
              onPressed: _favorite,
            ),
          ],
        ),
        GlassDisclosureGroup(
          title: const Text('Privacy'),
          children: [
            GlassListTile(
              title: const Text('AirDrop'),
              trailing: GlassSwitch(value: _airDrop, onChanged: (v) => setState(() => _airDrop = v)),
            ),
          ],
        ),
      ],
    ),
  ]),
)
```

### 编辑模式与重新排序

`GlassEditScope` 提供环境编辑状态；`GlassEditButton` 用于切换该状态。`GlassListTile` 会通过 `canDelete`/`onDelete`、`canReorder`/`reorderIndex`、`canSelect`/`isSelected`/`onSelectedChanged` 作出响应：
```dart
GlassEditScope(
  child: Column(children: [
    const GlassEditButton(),
    GlassReorderableList.grouped(
      surfaceStyle: GlassSurfaceStyle.solid,
      itemCount: items.length,
      onReorderItem: (oldIndex, newIndex) =>
          setState(() => items.insert(newIndex, items.removeAt(oldIndex))),
      itemBuilder: (context, i) => GlassListTile(
        key: ValueKey(items[i]),      // 必须提供 key
        title: Text(items[i]),
        canReorder: true,
        reorderIndex: i,
        canDelete: true,
        onDelete: () => setState(() => items.removeAt(i)),
      ),
    ),
  ]),
)
```

### 全屏盖层与日期选择器
```dart
showGlassFullScreenCover<void>(
  context: context,
  builder: (ctx) => GlassFullScreenCover(
    title: const Text('New Contact'),
    closeButtonLabel: 'Done',
    child: const ContactForm(),
  ),
);

GlassDatePicker.compact(
  initialDateTime: DateTime.now(),
  mode: GlassDatePickerMode.dateAndTime,
  surfaceStyle: GlassSurfaceStyle.solid,
  onDateTimeChanged: (d) => setState(() => _date = d),
)
```
`GlassDatePicker.graphical` 和 `.wheel` 共享这些参数；`GlassMultiDatePicker(selectedDates: Set<DateTime>, onDatesChanged: ...)` 用于选择多个日期。

### 导航栈
```dart
GlassNavigationStack(
  path: _path,                                     // 可选的 GlassNavigationPath；_path.append(value) 会推入页面
  destinations: {String: (context, value) => DetailPage(value as String)},
  root: const HomePage(),
)

// 在根页面的 GlassGroupedSection 内：
GlassNavigationLink<String>(value: 'Optics', title: const Text('Optics'))
// 或：GlassNavigationLink(destination: (ctx) => const DetailPage(), title: ...)

// 在页面内部，`.navigationTitle('Detail')` 会为 `title: null` 的 GlassAppBar / GlassAppBar.pinned 提供标题。
```

---

## 7. 高级导航：使用 `GlassNavigationShell` 实现凝胶变形

要实现标志性的 iOS 26 导航栏过渡——胶囊膨胀、弹跳，并在路由之间交叉淡化图标：

1. **将 Navigator 包裹在 `GlassNavigationShell` 中**（通常放在 `CupertinoApp.builder` 中）：

```dart
CupertinoApp(
  builder: (context, child) => GlassNavigationShell(
    swipeCommitTransition: GlassSwipeCommitTransition.crossFade, // 可选：返回滑动时使用普通交叉淡化
    verticalBarBehavior: GlassVerticalBarBehavior.automatic,     // 可选：iPhone Duo 垂直条
    child: child!,
  ),
  home: const HomeScreen(),
)
```

2. 在目标页面使用 `GlassAppBar.pinned`。项目以 `GlassBarItem` 数据（而不是任意 Widget）的形式声明，这样 shell 就能将其提升到 `Navigator` 之上，并让它们在路由之间变形：

```dart
GlassAppBar.pinned(
  title: const Text('Detail'),
  actions: [
    // GlassBarItem.icon 使用 `onTap`（而不是 `onPressed`）
    GlassBarItem.icon(
      icon: const Icon(CupertinoIcons.square_and_arrow_up),
      onTap: () => _share(),
    ),
    // 着色胶囊（iOS 26 突出操作）：设置 tintColor 和独立背景。
    // 胶囊会填充颜色；前景图标会自动翻转为白色/黑色。
    GlassBarItem.icon(
      icon: const Icon(CupertinoIcons.checkmark),
      onTap: _save,
      background: GlassBarItemBackground.separate,
      tintColor: CupertinoColors.activeBlue,
    ),
  ],
)
```

> **注意：**如果没有 `GlassNavigationShell`，`GlassAppBar.pinned` 会平滑降级——项目会在当前路由的栏内渲染，因此所有屏幕都能正常工作。

> **iPhone Duo：**在 shell 下，固定栏、`GlassTabBar.bottom` / `.searchable`、`GlassToolbar` 和 `GlassLargeTitle` 会自行移动到垂直栏区域；将大标题的控制器传给 `GlassAppBar.pinned`，由它在那里绘制标题。`GlassModalSheet` 内的 `GlassAppBar.pinned` 会跟随表单，其 `placement` 与 `presentationPlacement(_:)` 保持一致。对于应与它们一起移动的自定义内容，请使用 `GlassBarItem.custom(axisBehavior: GlassBarItemAxisBehavior.verticalPreferred)`，并读取 `GlassVerticalBar.maybeOf(context)`，以适配软件包没有绘制的栏。

---

## 8. 常见 Agent 陷阱（输出代码前的检查清单）

- [ ] **是否只导入了公共 API？**（`import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';`）。绝不要导入 `src/`。
- [ ] **是否在 `main()` 中调用了 `await LiquidGlassWidgets.initialize()`？**必须预热着色器。
- [ ] **是否用 `LiquidGlassWidgets.wrap()` 包裹了应用？**主题和无障碍缩放需要它。
- [ ] **是否使用了 `GlassScaffold` 而不是 `Scaffold`？**这可以防止玻璃导航栏出现 Z 轴顺序问题。
- [ ] **是否避免了玻璃嵌套玻璃？**绝不要将 `GlassButton`、`GlassIconButton` 或 `GlassChip` 直接放入 `GlassContainer.card` 或 `GlassGroupedSection`。`GlassSwitch`、`GlassSlider` 和 `GlassSegmentedControl` 可以放在 `solid` 卡片内（它们的玻璃效果是暂时的）；在 `glass` 卡片中，请将它们放在卡片外部。
- [ ] **是否使用了 `GlassTabBar.bottom` 而不是 `GlassBottomBar`？**`GlassBottomBar` 已删除。
- [ ] **`GlassButton` 使用 `onTap`，而不是 `onPressed`。**（`GlassButton(onTap: () {})`）——这与 `ElevatedButton` 相反。
- [ ] **`GlassIconButton` 使用 `onPressed`，而不是 `onTap`。**（`GlassIconButton(onPressed: () {})`）。
- [ ] **`GlassAppBar` 使用 `actions: [...]`（一个列表），而不是 `trailing:`。**它没有 `trailing` 参数。
- [ ] **`GlassChip.label` 是 `String`，而不是 `Widget`。**传入 `label: 'text'`，不要传入 `label: Text('text')`。
- [ ] **`GlassBarItem.icon` 使用 `onTap`（必填），而不是 `onPressed`。**
- [ ] **`GlassBarItem.custom` 接受可选的 `onTap`——当子项本身已经是按钮时应省略它。**省略 `onTap` 会让插槽保持被动；传入无操作的 `onTap: () {}` 会为屏幕阅读器再包一层没有标签的按钮。
- [ ] **嵌套菜单使用 `GlassMenuItem(submenu: [...])`。**父行仍然需要 `onTap: () {}`（必填，但永远不会调用）。不要从 `onTap` 打开第二个 `GlassMenu`。
- [ ] **`GlassBarItem` 上的 `tintColor` 要求设置 `background: GlassBarItemBackground.separate`。**共享背景的项目不能着色（调试模式下会触发断言）。前景图标颜色会自动翻转——不要再为子项手动设置 `Icon(color:)`。
- [ ] **`GlassSwipeAction` 使用 `onTap`；`GlassContextMenuAction` 使用 `child` + `onPressed`。**使用 `GlassSwipeActionScope` 包裹可滑动列表。
- [ ] **不要手写 `Dismissible`、`ExpansionTile`、`showDatePicker` 或 `ReorderableListView` 编辑模式**——请使用 `GlassSwipeActions`、`GlassDisclosureGroup`、`GlassDatePicker` 以及 `GlassEditScope` + `GlassReorderableList`。
- [ ] **`GlassReorderableList` 的项目需要稳定的 `key`**，并且必须提供 `onReorder` 或 `onReorderItem` 之一。
- [ ] **`GlassCard` 已弃用。**请使用 `GlassContainer.card`。
