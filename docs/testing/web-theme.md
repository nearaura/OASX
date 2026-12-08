# Web · 主题

- 日期：2026-12-06
- 环境：Windows 上的 Chrome，Flutter 3.50.1 debug Web Server；宽屏 1200 × 800、中屏 800 × 900、窄屏 390 × 844，deviceScaleFactor 1。
- 使用独立浏览器会话验证首次启动，未清除用户浏览器数据。

## 结果

默认显示雾蓝和跟随系统。总览的普通白色半透明卡片保留旧版紧凑排布；桌面菜单不再使用写死的紫色或灰色 Card。外观页可以切换浅色、深色和跟随系统；系统明暗模拟变化后页面与底栏更新。

配色菜单和中屏抽屉可见玻璃边缘及透出的页面内容；窄屏底栏使用相同配色。浏览器日志确认 `Created web shader for LiquidRoundedSuperellipse`，验证会话无 pageerror。模式切换曾出现底栏采样残留浅色背景，已通过随主题重建轻量采样实例修正，重新截图核对深色底栏。

截图在仓库忽略的 `outputs/theme-browser-check/`：`default-mist-wide.png`、`default-mist-narrow.png`、`mist-menu-wide.png`、`mist-dark-wide.png`、`mist-dark-narrow.png`、`mist-dark-menu.png`、`mist-drawer-medium.png`。

## 没覆盖

底部弹层尚无现有页面入口，未做浏览器交互验证。动图与滚动内容的持续折射采样、字体包及主题包导出仍未完成验证；不能据此认定整个主题变更完成。

## 2026-12-08 复制迁移复测

`flutter build web --no-pub --base-href=/OASX/` 构建成功。`flutter run -d chrome --no-pub` 启动并热重载成功。在独立 Chrome 会话打开窄屏外观页，确认默认雾蓝、明暗选项弹层、深色切换和琥珀咖啡馆主题应用到底栏。

调试启动日志报告字体清单及部分缺字回退。独立会话中实际字体清单与应用字体请求返回 200。三个根路径着色器请求返回 404，对应的依赖包资源均返回 200。此次未复测旧版截图差异、滚动采样和主题文件导入导出。
