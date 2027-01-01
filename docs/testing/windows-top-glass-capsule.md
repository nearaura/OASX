# Windows · 宽屏顶部玻璃胶囊

- 日期：2027-01-01
- 版本：`feat/ui-style-top-capsule` 的未提交改动；基线 `814cf0b`；`liquid_glass_widgets 1.31.0`。
- 环境：Windows x64 `10.0.26300.10251`，Flutter 3.50.1，Visual Studio Build Tools 18。`flutter devices` 检测到 Windows；对比窗口日志确认使用 `Impeller rendering backend (OpenGLESSDF)`。

## 做了什么

1. 在仓库外的临时 Flutter 对比工程里放入同一份 `TopGlassTabStrip` 和未经修改的 `GlassTabBar.bottom`，复用相同的四项数据和渐变背景。运行 `flutter run -d windows --no-pub`，在同一个原生窗口内对比。
2. 分别点击并拖动两个控件，观察镜头移动、反馈和停留后的外观。将顶部视口缩到 250 dp，再用横向滚轮和鼠标拖动非选中项。

## 结果

- 原版底栏保持等宽，带整条玻璃底，静止时动态镜头退为选中底色；顶部主页、设置更窄，选中实例时停留的玻璃镜头有亮边并完整包住图标和名称，没有整条玻璃底。切换中两者都可以看到胶囊移动及触点发光。
- 两个控件的点击和拖动都改变了选中项。顶部视口溢出时，横向滚轮和从非选中项起拖能显示原本被裁出的项，选中索引不变。

## 未覆盖

没有在完整 OASX Windows 应用中做端到端人工验证；AppBar 尺寸、点击转发、首次选中项可见、拖动分流和窗口尺寸变化由 widget 测试覆盖。没有逐帧量化两者的折射或回弹；没有验证其他平台的渲染表现。
