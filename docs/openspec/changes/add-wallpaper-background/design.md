# Design

## 数据与存储

`CustomWallpaper` 是一条可序列化的记录：图片在 BlobStore 里的逻辑路径、原图像素尺寸、边缘平均
色、取景（`zoom` / `alignX` / `alignY`）、模糊、浅色提亮、深色压暗、是否在用。取景按相对值存，
换屏幕尺寸或横竖屏仍落在同一块画面上。

- 字节：`BlobStore`，目录 `wallpaper/`，文件名 `wallpaper-<micros>.<png|jpg|webp>`。
- 记录：`StructuredStore` 的 `ui.wallpaper`，由 `AppearancePreferences` 统一域与版本。
- 旧 `wallpaper_custom` 迁移写入的也是这条 JSON；`fromJson` 忽略已删除的 `guard` / `animated`
  / `play` 字段，缺失观感时用默认值。
- 加载时列一次 `wallpaper/`，文件不在就当作没有壁纸，避免背景层反复读失败。
- 卡片填充程度虽然在本组 UI 调整，但不属于壁纸记录：它是外观偏好，存在 `ui.appearance` 的 `cardFillLight` /
  `cardFillDark`，不随壁纸删除或更换消失；语义与默认值见 [theme/design.md](../theme/design.md)。它的写入节奏同样遵循
  下面的「拖动草稿、松手提交」规则。

## 导入

系统选择器只给 PNG / JPEG / WebP。读入前先看文件长度，读入后再看字节长度，超过 15 MB 拒绝。
格式按文件头判断，扩展名不作数；GIF 明确拒绝。解码到 64px 左右读取 `frameCount`，大于 1 即
动图；同时读外圈像素的平均色，供加载前铺底。原图宽高从 `instantiateImageCodecWithSize` 的
`getTargetSize` 回调取得；Web 上 `ImageDescriptor.width` / `height` 会抛 `UnsupportedError`，
不能拿来读尺寸。校验全部通过才写 BlobStore。

错误用 `WallpaperImportProblem` 表达：取消、选择器不可用、过大、格式不支持、读不出。界面给一句
中文提示，不静默失败。

## 渲染

`WallpaperRenderer` 串行处理烘焙请求，缓存上一张解码结果；同一张图在取景或尺寸变化时只重新
解码一次。步骤：

1. 按屏幕需要的宽度与 `decodeSide` 上限解码（`instantiateImageCodecWithSize`）。
2. 用 `CustomWallpaper.windowIn` 取屏幕对应的图片区域。
3. 按模糊值画 `ImageFilter.blur`，屏幕外多取三倍 σ 的图片像素，避免边缘发黑。
4. 先铺页面自己的渐变（半透明图能透出页面而不是黑色），再按提亮 / 压暗值盖一层页面色。
5. `Picture.toImage` 得到一张 `ui.Image`。

密度上限每 dp 两个像素；模糊越大烘得越小，最低 0.75。背景层只画这一张图，不挂
`BackdropFilter`，不播动画，不随时间重绘。窗口尺寸、明暗模式或壁纸参数变化才重烘。

## 自定义的默认图

「默认」仍是原来的主题渐变 / 主题包背景，不显示任何图片。首次点选「自定义」时，不直接弹系统
选择器，而是先把随包默认图 `app/assets/images/default-background.jpg`（650×365）按普通导入
写进 `BlobStore` 的 `wallpaper/`，生成一条常规 `CustomWallpaper`（不模糊、浅色不盖页面色、
深色压暗 0.2），并立即启用；此后它就是普通的自定义壁纸，可调整位置、模糊、明暗，也可点
「更换图片」再走系统选择器。换图后旧的 Blob 随记录替换一起删除。

`WallpaperBackdrop` 仍只在有启用中的自定义壁纸时铺图；没有自定义壁纸（或关闭、主题包生效、
高对比度）时交还给渐变 / 主题包背景，不再有随包图片作为回退。设置页的两部手机分别预览：
左边「默认」画渐变草图，右边「自定义」画当前自定义壁纸的小烘焙图。

## 显示范围

- `ThemeBackdrop`：三个主布局（宽 / 中 / 窄）的 `Scaffold` 外层，整屏铺在 AppBar、侧栏和
  正文后面；`Scaffold` 与 AppBar 透明，壁纸连续不出现顶部接缝。
- `IndependentLayout`：onboarding 与登录页，`WallpaperBackdrop` 同样在 `Scaffold` 外层。
- `root_gate` / 存储错误页：保持不透明，不铺壁纸。
- 高对比度模式下让回渐变，避免壁纸压过文字。

`WallpaperBackdrop` 持有烘好的图片并在替换 / 销毁时释放；渲染器在 provider 销毁时释放解码
缓存。

## 设置 UI

设置页统一用 `SettingsSection`（标题在卡片外）和 `SettingsTile`（行）组织成分组卡片。按 dsh-Go
的设置页几何：卡内 2dp 间隔、行高 52 / 64、左右 16、图标 32、行尾箭头右移 3；滑杆 1% 一档。
卡片使用 OASX 的 `GlassSurface(card)`，圆角读取主题 `cardRadius`（缺省 12），不套用 dsh-Go 的 28。
设置卡片内每个选项的悬停覆盖由 `OptionHoverSurface` 只覆盖该选项槽位；`SettingsTile` 在卡片内关闭行级 hover，仅保留按下高亮。每个选项分摊卡片上下 4dp 内边距与行间 2dp 空隙，悬停某选项时同卡其他选项仍保持底色，不能整卡高亮。设置页的操作反馈统一走 `showFeedback`（窄屏底部、中宽屏右上角），系统通知权限请求结果也不例外，不要直接使用 `ScaffoldMessenger` 的 `SnackBar`。壁纸分组包含：

- 默认 / 自定义两部手机，各占卡片内宽三分之一，间隔 12；在用的那部描主色边。
- 首次点选「自定义」（尚无记录）时先装入随包默认图，不直接打开系统选择器；有记录后再点自定义只切换启用状态。
- 自定义手机显示小烘焙图；拖动滑块时按草稿重烘，松手才写状态并重烘背景。
- 仅在自定义壁纸使用时展开调整位置、模糊、提亮 / 压暗、卡片填充程度、更换图片；每个调整项带一行说明。
- 卡片填充程度按浅 / 深分别保存，默认跟随主题；拖动时只更新滑杆草稿，松手才写外观设置；说明里写明浅色默认 62%、深色默认 5%，只覆盖卡片填充透明度。
- 所有滑杆统一写入节奏：`onChanged` 只更新本地草稿（自定义壁纸可同时重烘小图预览），`onChangeEnd` 才提交到控制器并持久化；不得在 `onChanged` 里调用 `state/` 控制器。该约定由 `prefer_slider_draft` 守卫。
- 预览始终可用。

字符串走 `base_messages.dart` 的中英词条：新增 `appearanceCardFill` / `appearanceCardFillSubtitle`
和四个 `wallpaper*Subtitle` 说明键，标题沿用既有键；不直接写中文，受 `no_hardcoded_chinese` 守卫。

## 取舍

- 不做主题包壁纸、不做每张图的可读性守卫、不做动态壁纸。玻璃库只适合在静态背景上做一次
  采样，动图会让它每帧重采样。
- 不把原图直接交给 `Image` 每帧绘制；只烘一张屏幕大小的图，控制显存与滚动开销。
- 设置卡片使用 OASX 已有的 `GlassSurface(card)`，非折射，避免在设置页叠一层实时玻璃。

## 代码质量管理体系

### 检查命令

从 `app/` 运行：

| 命令 | 覆盖 |
| --- | --- |
| `dart format lib test` | 格式 |
| `flutter analyze` | 静态分析；新增文件不得引入 error / warning / info |
| `flutter test test/arch` | 依赖方向、存储边界、l10n 边界、样式守卫 |
| `flutter test test/wallpaper` | 模型、取景、Blob 丢失、烘焙密度 |
| `flutter test` | 全量回归 |
| `dart run tool/check_store_boundary.dart` | 存储门面边界 |

### lint / 守卫

- `test/arch/import_direction_test.dart`：`ui/` 外不引用 `ui/`；`ui/` 按 skeleton → 业务域 →
  common → themes 引用。壁纸的共享 UI 放在 `ui/common/wallpaper/`，设置域只引用 common。
- `test/arch/style_boundary_test.dart` 与 `prefer_exui_chain`：新增布局用 exui 链式写法。
- `test/arch/store_direction_test.dart` 与存储门面：业务代码只从 `package:oasx/store/store.dart`
  导入，壁纸不碰 `store/` 内部实现。
- `test/arch/l10n_boundary_test.dart`：不新增对 l10n 内部实现的依赖；新增标题与说明通过
  `String.tr()` 读取词条。
- `prefer_slider_draft`（`packages/style_lints`）：`SettingsSliderTile` / `Slider` / `RangeSlider`
  的 `onChanged` 只能更新本地草稿，禁止直接调用 `state/` 下的控制器方法；状态写入放到 `onChangeEnd`。
  这是卡片填充曾每帧写库并重建主题的回归守卫。规则用 analyzer 解析后的元素所在库判断，放行
  `setState` 和 `onChangeEnd`；插件测试覆盖闭包调用、方法引用、Material Slider 与合法写法，
  widget 测试覆盖拖动不写、松手写一次。
- 架构文档 `docs/architecture.md` 的验证矩阵是提交说明的依据；UI 改动需要附截图或录屏。

### CI 挂载

与现有 Flutter 工作流一致：格式检查、`flutter analyze`、`flutter test` 作为必过门；`test/arch`
在全量测试内执行，不单独配置脚本。存储门面改动时额外跑 `check_store_boundary.dart`；本轮不改
`store/`，仍执行一次确认没有越界。

### 验证矩阵

| 改动面 | 必跑 |
| --- | --- |
| 模型 / JSON / 导入校验 | `flutter test test/wallpaper` |
| 渲染与背景挂载 | `flutter test test/page_skeleton_test.dart`、`flutter test test/arch` |
| 设置 UI | `flutter test test/page_skeleton_test.dart`；桌面实际打开外观页 |
| 存储路径 | `flutter test test/store`、`dart run tool/check_store_boundary.dart` |
| 全量 | `dart format lib test`、`flutter analyze`、`flutter test` |

平台验证：Windows debug runner 已通过自动化用例打开外观页并确认卡片填充滑杆存在；截图使用
widget test 的受控渲染，见 [Windows 主题验证记录](../../../testing/windows-theme.md)；未做人工视觉逐项核对，
Android、iOS、macOS、Linux 与 Web 未验证。提交说明与 PR 正文必须写明「未运行」及原因，不能把测试结果写成
设备结果。

### 已知上游限制（Flutter 3.50.1）

Windows debug 下，设置页等 pushed route 里的 Material Slider 会触发原生无障碍桥日志
`Failed to update ui::AXTree, error: ... will not be in the tree and is not the new root`。它对应
[flutter/flutter#190357](https://github.com/flutter/flutter/issues/190357)；修复见
[flutter/flutter#193372](https://github.com/flutter/flutter/pull/193372)，stable cherry-pick 为
[flutter/flutter#198077](https://github.com/flutter/flutter/pull/198077)，从 Flutter 3.50.3 开始包含。
当前 [app/.fvmrc](../../../../app/.fvmrc) 固定 3.50.1，因此这条日志仍可能出现，不能把它当作
卡片填充保存逻辑的回归；`ExcludeSemantics` 或隐藏 value indicator 都不能绕过。彻底消除需升级到
含 #198077 的 Flutter 版本，或在应用内替换 Material Slider；升级前继续遵守 `prefer_slider_draft`。
