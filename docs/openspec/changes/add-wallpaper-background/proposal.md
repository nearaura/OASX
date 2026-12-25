# Proposal

## Why

OASX 目前只有配色与主题包，页面背景始终是程序画的渐变。用户想把自己的一张照片铺在界面后面，
并且能调模糊、在浅色下提亮、在深色下压暗。dsh-Go 已经有成熟的壁纸设置与烘焙管线，OASX 直接
沿用它的交互与观感，不再另造一套。

## What Changes

- 新增「用户壁纸」：`BlobStore` 的 `wallpaper/` 存原图，`ui.wallpaper` 存取景与观感。
- 设置 › 外观 › 壁纸：默认 / 自定义两部小手机；首次点选自定义先用随包默认图，之后可调整位置、
  模糊、提亮（浅色）/ 压暗（深色）、更换图片、预览。默认手机仍是主题渐变，自定义手机显示
  真实的小烘焙图。
- 调整位置页支持拖动与双指缩放，始终盖住屏幕；完成保存取景。
- 预览页用聊天自己的顶栏、气泡、工具卡与输入条，在整屏壁纸上画一段示例对话。
- 壁纸铺在除 `root_gate` 外的所有页面：主壳、设置、onboarding 与登录页；启动门与存储错误页
  保持不透明。
- 只收静态 PNG / JPEG / WebP，单张 15 MB 以内；GIF 与多帧图片在选择后明确拒绝。
- 渲染只做一次：解码 → 取景裁切 → 模糊 → 提亮 / 压暗，得到一张静态位图交给背景层；不做实时
  滤镜、不做动画、不做淡入淡出。
- 移除旧壁纸模型里的可读性守卫与播放字段；本轮不做可读性遮罩，范围为用户壁纸本身。

## Capabilities

### New Capabilities

- `wallpaper`: 用户壁纸的数据模型、BlobStore 导入与校验、静态烘焙、设置 UI、取景编辑器与预览。

### Modified Capabilities

- `settings`: 外观页新增壁纸分组。
- `themes`: `ThemeBackdrop`（三个主布局的 `Scaffold` 外层）与 `IndependentLayout` 接受用户壁纸作为背景。

## Impact

代码位于 `app/lib/wallpaper/`（模型与导入）、`app/lib/state/wallpaper/`（状态）、
`app/lib/ui/themes/wallpaper/`（烘焙与观感）、`app/lib/ui/common/wallpaper/`（背景、编辑器、
预览）、`app/lib/ui/settings/wallpaper_section.dart`（设置 UI）与设置页装配点。

依赖只使用已有能力：`file_picker`、`BlobStore`、`dart:ui` 解码与绘制。不改存储门面，不改发布
链路。平台影响为 Windows / macOS / Linux / Android / iOS；Web 使用同一套 BlobStore 字节接口，
但本轮不验证 Web。
