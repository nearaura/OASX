# Tasks

## 1. 数据与存储

- [x] 1.1 `CustomWallpaper`：JSON、取景窗口、提亮 / 压暗、旧字段兼容。
- [x] 1.2 `importWallpaper`：文件长度、文件头、多帧、边缘色，写 BlobStore。
- [x] 1.3 `CustomWallpaperController`：加载、换图、开关、取景、滑杆，失败回滚。
- [x] 1.4 旧 `ui.wallpaper` 记录继续可用；文件丢失时按没有壁纸处理。

## 2. 渲染与背景

- [x] 2.1 `WallpaperLook` / `WallpaperFrame` / `WallpaperBake` 数字与缓存。
- [x] 2.2 `WallpaperRenderer` 串行烘焙、解码缓存、密度上限、释放。
- [x] 2.3 `WallpaperBackdrop` 在三个主布局的 `ThemeBackdrop` 与 `IndependentLayout` 的
  `Scaffold` 外层挂载。
- [x] 2.4 `root_gate` 与存储错误页保持不透明；高对比度让回渐变。

## 3. 设置与编辑

- [x] 3.1 `SettingsSection` / `SettingsTile` / `SettingsSliderTile` 按 dsh-Go 几何。
- [x] 3.2 两部手机、颜色描边、聊天草图、小烘焙图；首次自定义先装入随包默认图。
- [x] 3.3 取景编辑器：拖动、双指缩放、复原、完成。
- [x] 3.4 预览页：示例对话、点按关闭。
- [x] 3.5 外观页装配壁纸分组，更新测试的滚动定位。

## 4. 验证

- [x] 4.1 `dart format lib test`。
- [x] 4.2 `flutter analyze`：新增文件无 error / warning / info。
- [x] 4.3 `flutter test test/arch`。
- [x] 4.4 `flutter test test/wallpaper`。
- [x] 4.5 `flutter test`。
- [ ] 4.6 在 Windows 桌面实际打开设置 › 外观，换图、拖滑杆、取景、预览各走一遍。已启动到登录页，
  当前没有登录凭据，未进入外观页。
- [ ] 4.7 Android / iOS / macOS / Linux / Web 实机或模拟器验证。

## 5. 文档

- [x] 5.1 提案、设计、任务三份文档；设计文档含「代码质量管理体系」。
- [ ] 5.2 截图或录屏附到 PR。
