# 更新应用 Logo

## 两张母图

| 用途 | 路径 |
| --- | --- |
| 统一品牌图和菜单展开态 | [`app/assets/images/Icon-app.png`](../app/assets/images/Icon-app.png) |
| 菜单折叠态 | [`app/assets/images/menu_ali/collapsed.webp`](../app/assets/images/menu_ali/collapsed.webp) |

两张母图均为 1024 × 1024，保留透明通道。展开态用 PNG，折叠态用无损 WebP。更新折叠母图时将文件控制在 512 KiB 以内。应用内的静态品牌图、桌面托盘和 MSIX 读取展开图。Linux GTK 窗口读取 Flutter 资源包里的同一张展开图。左上角菜单使用双态动画，展开和收起后的静止画面分别对应两张母图。

## 更换流程

1. 替换展开母图。折叠姿势有变化时，替换折叠母图。
2. 从仓库根目录运行生成脚本。它按各平台的资源规格导出 Windows 多尺寸 ICO、Android 五种密度、iOS 和 macOS 图标、Web favicon 和 PWA 图标。iOS 使用不透明底色，Web maskable 图标带安全区。

   ```sh
   uv run app/tool/update_app_icons.py
   ```

3. 如任一母图有变化，按 [动态 Logo 设计](openspec/changes/animated-logo/design.md) 更新 `app/assets/images/menu_ali/closeup_moon_fan.webp`。图集为 24 格，每格 128 × 128，前 12 格为展开，后 12 格为收起。两端按 Lanczos 缩小，展开母图对应第 12、13 格，折叠母图对应第 1、24 格。动画中间帧依据新的端点重新制作。
4. 校验平台产物和动画端点，从各平台重建应用检查图标。托盘资源在应用启动时重新写出。

   ```sh
   uv run app/tool/update_app_icons.py --check
   ```

把母图、更新后的动画图集和平台资源一并纳入版本控制。启动页的角色插画独立于这套品牌资源。
