# Windows · 主题

- 日期：2026-12-06
- 环境：Flutter 3.50.1 debug，Windows 原生运行器，Impeller OpenGLESSDF；检查的是 `D:/Project/OASX/app/build/windows/x64/runner/Debug/oasx.exe`，未操作另一个已安装版本。

## 结果

`flutter run -d windows` 构建成功，液态玻璃库初始化成功；热重载执行成功。使用 computer-use 查看总览、外观页和配色菜单，确认原生菜单有半透明填充、模糊及亮边，普通总览卡片未使用折射玻璃。

本地此前保存的是琥珀预设，修改默认值不会覆盖保存的选择。通过外观页切回雾蓝，窗口即时显示雾蓝背景与蓝色控件。

## 待处理与没覆盖

冷启动后的路由交互仍出现 Flutter 原生无障碍桥日志：`Failed to update ui::AXTree`（节点 74 不在树中）。已定位为 Flutter 3.50.1 的上游问题 [flutter/flutter#190357](https://github.com/flutter/flutter/issues/190357)：pushed route 中的 Material Slider 会把 `OverlayPortal` 的语义节点作为孤儿提交，Windows 的 `ui::AXTree` 拒绝更新。修复是 [flutter/flutter#193372](https://github.com/flutter/flutter/pull/193372)，stable cherry-pick 为 [flutter/flutter#198077](https://github.com/flutter/flutter/pull/198077)，自 Flutter 3.50.3 起包含；当前固定 3.50.1，因此这条日志仍会出现。窗口可以通过坐标继续操作，但部分 UI Automation 元素索引可能失效；Windows 验证不标记为全部通过。

未验证 Windows 窄屏底栏、主题包文件选择与字体包；macOS、Linux、Android、iOS 本轮未运行，当前没有对应执行环境或设备。

## 2026-12-08 复制迁移复测

在 Flutter 3.50.1 debug 下重新执行 `flutter run -d windows --no-pub`。原生窗口启动成功，渲染后端为 Impeller OpenGLESSDF。普通卡片材质、外观切换和主题字体接入后的代码均执行了热重载。此次记录覆盖启动及热重载，旧版截图对照、实际主题文件导入和系统壁纸变化仍待验证。

## 2026-12-13 中文字重修复

环境同上，`flutter run -d windows`（Impeller OpenGLESSDF），分支 `fix/windows-chinese-font-weight`。

问题：旧页中文在 w500 上被渲染成粗体，和 w700 看不出差别。

定位：微软雅黑只有 Regular 与 Bold 两个 face。实测在显式回退到 `Microsoft YaHei` 时，w400/w500 同一档、w600/w700 同一档；`FontVariation('wght', …)` 加不加数值完全一致，不是原因。差异来自回退链：`legacy_theme.dart` 的基底没有中文回退，`wide.dart` 又把它锁成 `['sans-serif']`，中文落到 Skia 平台回退，w500 被当成粗体处理。旧版 `config/theme.dart` 用 `useSystemChineseFont` 带上了系统中文链，所以正常。

改动：`legacy_theme.dart` 的基底补 `SystemChineseFont.fontFamilyFallback`（Web 仍用 `sans-serif`）；`wide.dart` 去掉 `['sans-serif']` 覆盖和多余的 `useSystemChineseFont`。验证：probe 墨量对比，修复前 bodyLarge 9.90 / titleMedium 13.51，修复后 11.48 / 11.36，w500 与 w400 回到同一档，w700 单独变粗。

`flutter analyze`（两文件）无告警，`flutter test` 268 项通过。截图为最大化窗口下侧栏、调度器与日志页人工比对。未验证深色主题、窄屏与 Android / Web。

## 2026-12-13 字体实施（design.md 第 6–9 节）

环境同上。改动：`ThemeTypographySpec` 收窄到 4 个选字角色、旧包的 7 个数值键按退役键跳过；新增 `platform_fonts.dart` 声明六平台族名与回退链；`applyThemePackTypography` 直通不应用；字重统一吸附到 400/700；组件主题按最终 `textTheme` 重建字体；删除 `themed_content.dart` 与 `codeTextStyle`／`readingTextStyle`／`headingTextStyle`；`pubspec.yaml` 移除 `LatoLato` 声明（`assets/Lato-Regular.ttf` 文件保留，未打包）。

验证：`flutter analyze` 仅 9 条既有 info（改动文件无告警）；`flutter test` 271 项通过，其中新增 4 项：旧页字号基线、400/700 字重、退役键忽略与导出丢弃、`TextButton` 字体同源于 `textTheme`。`flutter run -d windows` 启动正常，界面为系统字体（Segoe UI + 微软雅黑）。

未验证：子菜单展开态的实际观感（本次启动时一级菜单收起，未用坐标点击展开）、深色主题、窄屏、Android／iOS／Linux／Web。字体族可用性只以注册表安装记录为准，未做渲染截图比对。

## 2026-12-20 液态玻璃渲染生效验证

`flutter test` 的测试引擎不提供 shader filter（`ImageFilter.isShaderFilterSupported == false`），只能覆盖 `LightweightLiquidGlass` 降级路径；Windows 真实引擎（Impeller）走的是 `AdaptiveGlass(quality: premium)` → `LiquidGlass.withOwnLayer`。新增集成测试 `app/integration_test/liquid_glass_windows_test.dart`，运行：

```powershell
cd app
flutter test integration_test/liquid_glass_windows_test.dart -d windows
```

断言链：`ImageFilter.isShaderFilterSupported` 为 true；`initializeLiquidGlass()` 预热完成；`LiquidSurface` 渲染出 `AdaptiveGlass(quality: premium)`、没有 `LightweightLiquidGlass`、`GlassPerformanceMonitor.activePremiumCount > 0`（premium 渲染路径挂载）；抓取 RepaintBoundary 像素，玻璃中心颜色与纯背景角不同（确实画出了玻璃）。本次运行通过（Debug 构建，Windows 11，Flutter 3.50.1）。

## 2026-12-20 升级 liquid_glass_widgets 1.31.0 与玻璃渲染档位

排查起因是 PR #11 在 Windows 打开 `always` 预热后，启动数秒无法交互；完整过程（帧耗时/事件循环/指针探针 → debug 首帧光栅化 9.6 s → 首次 premium `toImage` 12~14 s → 上游 `flutter/flutter#193048` → 库 1.17.4 / 1.30.0 着色器修复）记在 `docs/openspec/changes/app-start/design.md` §1.5。

- 依赖：`app/pubspec.yaml` 的 `liquid_glass_widgets` 由 `1.16.1` 升到 `^1.31.0`（锁定 1.31.0）。debug 首次 premium `toImage` 由 12~14 s 降到 4.3~4.9 s；冷进程启动点击集成测试通过（`startup→menu 1427 ms`，点击设置 → 外观立即跳到 `/settings/appearanceview`）。
- 预热：`liquidGlassWarmUpMode` 改为仅 Android/iOS/macOS 在支持 shader filter 时 `always`；Windows/Linux 用 `auto`，不预加载 premium。Windows 的 `initializeLiquidGlass()` 仍放首帧后。
- 档位：外观页新增「玻璃渲染」，`auto`（默认）/ `premium`（最高）/ `standard`（标准），存 `AppSettings.glassRenderMode`，由 `glassQualityProvider` 在存储恢复后给出。`auto` 在 Windows/Linux 解析为 standard，所以默认不再触发 premium 首次编译；选「最高」时接受首次进入玻璃页面的数秒编译（上游引擎缓存 PR #193419 未合并）。`LiquidSurface` 与主页展示页（`/homeview`）都跟随档位。
- 集成测试调整：`Windows 上 LiquidSurface 走 premium 液态玻璃渲染` 用例用 `ProviderScope` 覆盖 `glassQualityProvider` 为 premium（默认 auto 在 Windows 是 standard），其余断言不变；启动点击用例仍排第一，避免进程内已编译 premium 掩盖冷卡顿。
- 相关单测：`test/ui/common/surfaces/liquid_surface_test.dart`（档位换算 + 预热模式）、`test/themes/appearance_state_test.dart`（档位持久化与旧 `themeMode` 字符串兼容）全部通过；`test/page_skeleton_test.dart` 18 项通过。

## 2026-12-22 卡片填充滑杆

环境：Flutter 3.50.1 debug，Windows 11，Impeller OpenGLESSDF；Windows runner 启动时本机已有启用中的自定义壁纸。

- 用真实 Windows runner 启动并进入设置 → 外观，自动化断言「卡片填充程度」和默认说明可见，确认自定义壁纸开启时卡片填充滑杆会出现。
- 截图使用 widget test 的受控渲染（合成的壁纸记录与渐变缩略图，测试加载了 Lato 和中文回退字体），不包含本机壁纸：![卡片填充滑杆](card-fill-widget.png)。真实 Windows 截图会带本机自定义壁纸，不随 PR 上传。
- 写入节奏由 `test/ui/settings/wallpaper_section_test.dart` 覆盖：拖动中不写 `ui.appearance`，松手只写一次。
- 本轮未做人工视觉逐项核对；深色模式、手动拖动和其它平台未验证。
