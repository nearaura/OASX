# OASX 主题迁移文件与依赖报告

范围包括本次迁移中的主题模型、状态、存储、渲染代码，以及这些代码在应用内的主要入口。路径以 `app/lib/` 为起点。表中列出文件对外声明的类、枚举、类型别名、扩展，以及部分关键函数；只含内部实现的文件会列出其内部类型。直接依赖按源码的 `import` 与 `export` 提取，条件导出的两个目标均列出。外部依赖按 Dart 或 Flutter 包名汇总。

`ui/themes/page_transitions.dart` 是 OASX 自研的无、翻转、淡入淡出与共享轴转场；dsh-go 的横向推入、边缘跟手与卡片展开不复制。规则见 [骨架的页面切换转场](../skeleton/design.md#5-动效与反馈)。

## 与 dsh-go 的目录对照

| 原目录 | 归位后 | 原因 |
| --- | --- | --- |
| `themes/transfer/` | `workshop/` | 这里是上游 `workshop/` 的三个依赖文件，负责模型与许可标识、导出及安装收据。上一次迁移把它们集中进主题库存储并改了目录名，归位后沿用上游目录。 |
| `themes/visual/semantic_colors.dart` | `ui/themes/semantic_colors.dart` | 语义色扩展由 UI 消费，已移回对应的上游主题目录。 |
| `themes/visual/{accent,palette,oklch,surfaces}.dart` | `themes/` 下同名实现，`ui/themes/` 下同名文件保留导出 | 上游从 `state/appearance_state.dart` 引用 `ui/theme/accent.dart`。OASX 的依赖测试禁止 `ui/` 外引用 `ui/`。强调色依赖配色和 OKLCH，配色的 `NeutralTones` 还通过 `OasxSurfaces` 读取当前主题的强调色，这四个实现一起留在 `themes/`。按「禁止只有 export 的转发文件」约束，`ui/themes/` 下的四个同名导出文件已删除，调用方直接 import `themes/`。 |
| `themes/archive/` | `pets/` | 上游从 `pets/` 复用压缩包、PNG、JSON 与文件名校验；OASX 按 dsh-go 目录归位。 |
| `themes/theme_l10n.dart` | `l10n/l10n.dart` | 主题文案按 dsh-go 的 l10n 目录归位。 |
| `ui/themes/wallpaper/custom_wallpaper.dart` | `wallpaper/custom_wallpaper.dart` | 壁纸模型与 `ui.wallpaper` 存取只依赖存储门面，和导入一起放在 `wallpaper/`；`ui/themes/wallpaper/` 只保留纯渲染实现（`wallpaper_look.dart`、`wallpaper_render.dart`、`wallpaper_frames.dart`）。 |
| `ui/themes/interaction/`、`ui/themes/wallpaper/` | 维持当前目录 | 上游的对应文件分布在 `ui/common/` 和 `wallpaper/`。OASX 的主题层会直接使用这些部件，当前是迁移留下的目录差异。 |

## 主要调用链

- 应用入口读取外观状态、当前主题包与字体，构建明暗 ThemeData。状态从 `theme_library.dart` 读取主题包，并通过 `accent.dart` 计算当前强调色。
- 外观页发起选择、导入、导出和删除。主题库经条件导出选择原生文件存储或 Web 存储。ZIP 验证通过 `theme_pack_validator.dart` 读取模型、归档规则和许可标识。底层介质与后续更新入口见 `docs/architecture.md`「主题存储的底层机制与后续更新入口」。
- `app_theme.dart` 把配色、语义色、表面、字体和组件样式装配为 ThemeData。总览卡片经过 `theme_surface.dart` 使用普通材质。弹层和窄屏底栏经过 `liquid_surface.dart` 接到液态玻璃库。
- 外观页的壁纸卡片由 `wallpaper_section.dart` 调用 `customWallpaperProvider` 换图、开关、改模糊 / 提亮；图片字节写到 BlobStore 的 `wallpaper/`，取景与观感写到 `ui.wallpaper`。页面背景 `wallpaper_backdrop.dart` 订阅同一状态，通过 `wallpaperRendererProvider` 的 `WallpaperRenderer` 烘成一张屏幕大小的位图交给 `AppBackdrop`。

这里的箭头表示直接导入。强调色、配色和表面扩展之间的相互引用来自上游，是四个实现一起留在 `themes/` 的原因。

```mermaid
flowchart LR
  State["state/appearance_state.dart"] --> Accent["themes/accent.dart"]
  Accent --> Palette["themes/palette.dart"]
  Accent --> Oklch["themes/oklch.dart"]
  Palette --> Accent
  Palette --> Oklch
  Palette --> Surfaces["themes/surfaces.dart"]
  Surfaces --> Palette
  Surfaces --> Accent
```

## 应用入口、状态与业务页面

| 文件 | 主要类型或入口 | 直接仓库依赖 | 外部库 |
| --- | --- | --- | --- |
| `main.dart` | 初始化并运行应用 | `app.dart` | `flutter`、`flutter_riverpod`、`liquid_glass_widgets` |
| `app.dart` | `OasxApp` | `logs/app_log.dart`、`platform/desktop/desktop_shell.dart`、`platform/desktop/window_chrome.dart`、`state/appearance_state.dart`、`state/common/modal_overlay_state.dart`、`state/community/star_prompt_state.dart`、`state/navigation_state.dart`、`state/notifications/notifications_state.dart`、`state/settings_state.dart`、`state/tray/tray_blink.dart`、`state/tray/tray_state.dart`、`store/store.dart`、`ui/common/layout/window_layout.dart`、`ui/common/surfaces/theme_background.dart`、`ui/notifications/notice_host.dart`、`ui/skeleton/gate/gate.dart`、`ui/skeleton/gate/gate_page.dart`、`ui/skeleton/router/app_router.dart`、`ui/themes/app_theme.dart`、`ui/themes/legacy_theme.dart`、`ui/themes/motion.dart`、`ui/themes/page_transition_direction.dart`、`ui/themes/page_transitions.dart`、`ui/themes/theme_reveal.dart` | `dart:async`、`flutter`、`flutter_riverpod`、`oas_platform` |
| `state/appearance_state.dart` | `AccentSource`、`AppearanceSettings`、`AppearanceController`、`DynamicColorChannel`；含 accentProvider、activeThemePackProvider、wallpaperAccentProvider | `state/settings_state.dart`（导出）、`l10n/l10n.dart`、`themes/theme_library.dart`、`themes/theme_pack.dart`、`themes/accent.dart` | `dart:async`、`dynamic_color`、`flutter`、`flutter_riverpod`、`shared_preferences` |
| `state/settings_state.dart` | `GlassRenderMode`、`AppSettings`、`SettingsController` | `store/store.dart`、`themes/appearance_preferences.dart`、`themes/page_transition_style.dart` | `flutter`、`flutter_riverpod`、`riverpod` |
| `ui/settings/appearance_page.dart` | `AppearancePage` | `ui/common/app_overlay.dart`、`ui/common/navigator/menu_destination.dart`、`state/appearance_state.dart`、`themes/page_transition_style.dart`、`themes/theme_pack.dart`、`themes/theme_library.dart`、`themes/accent.dart`、`ui/themes/theme_reveal.dart`、`state/settings_state.dart`、`ui/settings/settings_widgets.dart`、`ui/settings/wallpaper_section.dart`、`ui/themes/app_icons.dart` | `auto_route`、`exui`、`flutter`、`flutter_riverpod`、`dart:convert`、`dart:typed_data`、`archive`、`file_picker` |
| `ui/settings/settings_widgets.dart` | `SettingsMetrics`、`SettingsSection`、`SettingsTile`、`SettingsSwitchTile`、`SettingsSliderTile`；含 settingsTitleStyle、groupTitleStyle | `themes/surfaces.dart`、`ui/themes/app_icons.dart`、`ui/themes/glass.dart`、`ui/themes/motion.dart`、`ui/themes/semantic_colors.dart`、`ui/themes/shapes.dart` | `exui`、`flutter` |
| `ui/settings/settings_view.dart` | `SettingsView` | `l10n/l10n.dart`、`logs/app_log.dart`、`notices/notice_preferences.dart`、`state/locale_mode_state.dart`、`state/notifications/notifications_state.dart`、`state/tray/tray_state.dart`、`ui/common/app_overlay.dart`、`ui/common/navigator/menu_destination.dart`、`ui/common/star_project_link.dart`、`ui/settings/autostart_state.dart`、`ui/settings/settings_widgets.dart` | `auto_route`、`flutter`、`flutter_riverpod`、`oas_platform` |
| `ui/settings/connection_settings_page.dart` | `ConnectionSettingsPage` | `ui/common/navigator/menu_destination.dart`、`ui/settings/settings_widgets.dart`、`ui/skeleton/router/app_router.gr.dart` | `auto_route`、`flutter` |
| `ui/settings/wallpaper_section.dart` | `WallpaperSection`、`WallpaperPicker`、`WallpaperPhone` | `state/wallpaper/wallpaper_state.dart`、`themes/surfaces.dart`、`ui/common/component/expand_reveal.dart`、`ui/common/feedback.dart`、`ui/common/wallpaper/wallpaper_backdrop.dart`、`ui/common/wallpaper/wallpaper_editor_page.dart`、`ui/common/wallpaper/wallpaper_providers.dart`、`ui/settings/settings_widgets.dart`、`ui/themes/app_icons.dart`、`ui/themes/backdrop.dart`、`ui/themes/interaction/pressable.dart`、`ui/themes/motion.dart`、`ui/themes/semantic_colors.dart`、`ui/themes/wallpaper/wallpaper_render.dart`、`wallpaper/custom_wallpaper.dart`、`wallpaper/wallpaper_import.dart` | `exui`、`flutter`、`flutter_riverpod` |
| `ui/common/layout/app_title_bar.dart` | `AppTitleBar` | `platform/desktop/desktop_host.dart`、`platform/desktop/window_chrome.dart` | `exui`、`flutter` |
| `ui/common/layout/independent_layout.dart` | `IndependentLayout` | `platform/desktop/desktop_host.dart`、`ui/common/layout/app_title_bar.dart`、`ui/common/wallpaper/wallpaper_backdrop.dart` | `exui`、`flutter` |
| `ui/common/navigator/page_navigation.dart` | `replacePathWithPageTransition` | `themes/page_transition_style.dart`、`ui/themes/motion.dart`、`ui/themes/page_transition_direction.dart`、`ui/themes/page_transitions.dart` | `dart:async`、`auto_route`、`flutter` |
| `ui/overview/overview_log_panel.dart` | `OverviewLogPanel` | `ui/themes/semantic_colors.dart`、`ui/common/surfaces/theme_surface.dart`、`state/instance_state.dart` | `flutter` |
| `ui/overview/overview_task_panel.dart` | `OverviewTaskPanel` | `ui/common/surfaces/theme_surface.dart`、`state/instance_state.dart`、`ui/common/navigator/page_navigation.dart` | `auto_route`、`flutter` |
| `ui/overview/overview_view.dart` | `OverviewView` | `ui/common/surfaces/theme_surface.dart`、`state/instance_state.dart`、`ui/common/layout/window_layout.dart`、`ui/common/navigator/menu_destination.dart`、`ui/overview/overview_log_panel.dart`、`ui/overview/overview_task_panel.dart` | `dart:math`、`auto_route`、`flutter`、`flutter_riverpod` |
| `ui/skeleton/layout/layout.dart` | `Layout` | `ui/common/layout/window_layout.dart`、`ui/common/surfaces/theme_background.dart`、`ui/skeleton/layout/medium.dart`、`ui/skeleton/layout/menu_columns.dart`、`ui/skeleton/layout/narrow.dart`、`ui/skeleton/layout/wide.dart` | `exui`、`flutter`、`liquid_glass_widgets` |
| `ui/skeleton/layout/narrow.dart` | `NarrowPage`、`NarrowLayout` | `ui/common/layout/app_title_bar.dart`、`ui/common/surfaces/liquid_surface.dart` | `exui`、`flutter` |
| `ui/skeleton/layout/medium.dart` | `MediumLayout` | `ui/common/layout/app_title_bar.dart`、`ui/skeleton/layout/menu_columns.dart`、`ui/common/surfaces/liquid_surface.dart` | `exui`、`flutter` |
| `ui/skeleton/layout/wide.dart` | `WideLayout` | `ui/common/layout/app_title_bar.dart`、`ui/skeleton/layout/menu_columns.dart` | `exui`、`flutter`、`dart:math` |

## 模型、存储、压缩包与发布包辅助

| 文件 | 主要类型或入口 | 直接仓库依赖 | 外部库 |
| --- | --- | --- | --- |
| `themes/accent.dart` | `AppAccent` | `l10n/l10n.dart`、`themes/theme_pack.dart`、`themes/oklch.dart`、`themes/palette.dart` | `dart:math`、`flutter` |
| `pets/pet_archive.dart` | `PetArchive` | — | — |
| `pets/pet_json.dart` | `_PetJsonReader`；decodePetJson | — | — |
| `pets/pet_name_alias.dart` | 顶层函数、常量或生成数据 | `pets/pet_unicode_data.g.dart` | `dart:convert`、`archive` |
| `pets/pet_pack_rules.g.dart` | 生成的压缩包约束常量 | — | — |
| `pets/pet_png.dart` | 顶层函数、常量或生成数据 | — | — |
| `pets/pet_unicode_data.g.dart` | 生成的 Unicode 校验数据 | — | — |
| `pets/theme_archive.dart` | `PetValidationException` | `pets/pet_name_alias.dart`、`pets/pet_pack_rules.g.dart`、`pets/pet_pack_rules.g.dart`（导出） | `dart:convert`、`dart:typed_data`、`archive`、`image` |
| `themes/oklch.dart` | `Oklch` | — | `dart:math`、`flutter` |
| `themes/palette.dart` | `OasxPalette`、`NeutralTones` | `themes/accent.dart`、`themes/oklch.dart`、`themes/surfaces.dart` | `flutter` |
| `themes/page_transition_style.dart` | `PageTransitionStyle`、`PageTransitionDirection` | — | — |
| `themes/surfaces.dart` | `GlassTier`、`GlassStyle`、`OasxSurfaces` | `themes/accent.dart`、`themes/palette.dart` | `dart:ui`、`flutter` |
| `themes/theme_assets.dart` | 条件导出素材读取方法 | `themes/theme_assets_native.dart`（导出）、`themes/theme_assets_web.dart`（导出） | — |
| `themes/theme_assets_native.dart` | 读取文件并检查文件是否存在 | — | `dart:io`、`dart:typed_data` |
| `themes/theme_assets_web.dart` | 从浏览器主题存储读取素材 | — | `dart:convert`、`dart:typed_data`、`shared_preferences` |
| `l10n/l10n.dart` | `AppLocale`、`ThemeL10n` | — | `flutter` |
| `themes/theme_library.dart` | 条件导出原生或 Web 主题库 | `themes/theme_library_native.dart`（导出）、`themes/theme_library_web.dart`（导出） | — |
| `themes/theme_library_native.dart` | `ThemeImportProblem`、`ThemeImportException`、`ThemeFonts`、`ThemeLibrary` | `pets/theme_archive.dart`、`workshop/workshop_export.dart`、`workshop/workshop_models.dart`、`workshop/workshop_receipt.dart`、`themes/theme_pack.dart`、`themes/theme_pack_validator.dart` | `dart:async`、`dart:convert`、`dart:io`、`dart:typed_data`、`archive`、`flutter`、`flutter_riverpod`、`path_provider` |
| `themes/theme_library_web.dart` | `ThemeFonts`、`ThemeLibrary` | `themes/theme_pack.dart`、`themes/theme_pack_validator.dart`、`themes/theme_assets.dart` | `dart:convert`、`dart:typed_data`、`archive`、`flutter`、`flutter_riverpod`、`shared_preferences` |
| `themes/theme_pack.dart` | `ThemeSurfacePreset`、`ThemeBackdropPattern`、`ThemeGlowLayout`、`ThemeBackdropAlign`、`ThemeCornerStyle`、`ThemeBubbleCorners`、`ThemeHeaderStyle`、`ThemeHeaderTitleFont`、`ThemeComposerStyle`、`ThemeSendButtonStyle`、`ThemeSendButtonShape`、`ThemeUserBubbleStyle`、`ThemeAssistantStyle`、`ThemeSuggestionCardStyle`、`ThemeCodeBlockStyle`、`ThemeCodeHeaderStyle`、`ThemeTurnDivider`、`ThemeHeadingStyle`、`ThemeBulletStyle`、`ThemeEmptyLayout`、`ThemeHeroStyle`、`ThemeSuggestionsDisplay`、`ThemeLocalizedText`、`ThemeColorOverrides`、`ThemePaletteSpec`、`ThemeSurfaceSpec`、`ThemeTypographySpec`、`ThemeShapeSpec`、`ThemeComponentSpec`、`ThemeEmptyStateSpec`、`ThemePack` | — | `flutter` |
| `themes/theme_pack_validator.dart` | `ThemeValidationException`、`ValidatedThemePack`、`ThemePackValidator` | `pets/pet_name_alias.dart`、`pets/theme_archive.dart`、`workshop/workshop_models.dart`、`themes/theme_pack.dart` | `dart:convert`、`dart:typed_data` |
| `workshop/workshop_export.dart` | 顶层函数、常量或生成数据 | `workshop/workshop_models.dart` | `dart:io`、`dart:math` |
| `workshop/workshop_models.dart` | `WorkshopException`、`WorkshopVersion`、`WorkshopFeatures`、`WorkshopMetadata`、`WorkshopPreview`、`WorkshopEntry`、`WorkshopWithdrawal`、`WorkshopCatalog`、`WorkshopPreviewCapabilities`、`WorkshopAccountCapabilities`、`WorkshopCapabilities`、`WorkshopSubmissionStatus`、`WorkshopSubmission`、`WorkshopSubmissionPage` | — | — |
| `workshop/workshop_receipt.dart` | `WorkshopReceipt` | `workshop/workshop_models.dart` | `dart:convert`、`dart:io` |

## 视觉主题和共享渲染

| 文件 | 主要类型或入口 | 直接仓库依赖 | 外部库 |
| --- | --- | --- | --- |
| `ui/themes/app_icons.dart` | `AppIcons` | `ui/themes/oasx_glyphs.dart` | — |
| `ui/themes/app_theme.dart` | `_SwitchAdaptation`；含 buildLightTheme、buildDarkTheme | `themes/accent.dart`、`ui/themes/app_icons.dart`、`ui/themes/ink_glow.dart`、`ui/themes/page_transitions.dart`、`themes/palette.dart`、`ui/themes/semantic_colors.dart`、`themes/theme_pack.dart`、`ui/themes/shapes.dart`、`ui/themes/squircle.dart`、`themes/surfaces.dart`、`ui/themes/theme_style.dart`、`ui/themes/typography.dart` | `flutter`、`dart:io` |
| `ui/themes/backdrop.dart` | `AppBackdrop`、`BackdropPicture`、`BackdropLive`、`BackdropVeil` | `themes/theme_pack.dart`、`ui/themes/wallpaper/wallpaper_frames.dart`、`ui/themes/wallpaper/wallpaper_render.dart`、`ui/themes/backdrop_frame.dart`、`themes/surfaces.dart`、`ui/themes/theme_style.dart` | `dart:async`、`dart:math`、`dart:ui`、`flutter`、`flutter_riverpod` |
| `ui/themes/backdrop_frame.dart` | `BackdropFrame` | — | `flutter` |
| `ui/themes/feather.dart` | `TopFade` | `ui/themes/backdrop.dart` | `flutter` |
| `ui/themes/frame_clock.dart` | `FrameClock`、`SteadyFrameBinding` | — | `flutter` |
| `ui/themes/glass.dart` | `GlassSurface`、`SlidingGlass`、`GlassOverNativeView` | `ui/themes/interaction/pressable.dart`、`ui/themes/interaction/ui_trace.dart`、`ui/themes/motion.dart`、`ui/themes/shapes.dart`、`themes/surfaces.dart` | `dart:math`、`flutter` |
| `ui/themes/highlight_theme.dart` | `ThemeSyntaxColors` | `themes/accent.dart`、`themes/palette.dart` | `flutter` |
| `ui/themes/ink_glow.dart` | `AppInkGlow` | `ui/themes/motion.dart` | `dart:math`、`dart:ui`、`flutter` |
| `ui/themes/interaction/pressable.dart` | `Pressable` | `ui/themes/motion.dart` | `dart:async`、`flutter` |
| `ui/themes/interaction/ui_trace.dart` | `UiTrace` | — | `dart:convert`、`flutter` |
| `ui/themes/legacy_theme.dart` | legacyPageTheme | `ui/themes/theme_style.dart` | `flutter` |
| `ui/themes/motion.dart` | `AppMotion`、`AppMotionScope`、`SpringCurve` | — | `dart:math`、`flutter` |
| `ui/themes/oasx_glyphs.dart` | `OasxGlyphs` | — | `flutter` |
| `ui/themes/page_transition_direction.dart` | `PageTransitionDirections`、`PageTransitionScope` | `themes/page_transition_style.dart` | `flutter` |
| `ui/themes/page_transitions.dart` | `AppPageTransitionsBuilder`、`AppPageTransitionsTheme` | `themes/page_transition_style.dart`、`ui/themes/motion.dart`、`ui/themes/page_transition_direction.dart`、`ui/themes/sheet_recede.dart` | `dart:math`、`flutter`、`material_ui` |
| `ui/themes/semantic_colors.dart` | `ToolTone`、`OasxColors` | `themes/accent.dart`、`themes/palette.dart` | `flutter` |
| `ui/themes/shapes.dart` | `AppShape`、`AppSpace` | `ui/themes/squircle.dart` | `flutter` |
| `ui/themes/sheet_recede.dart` | `SheetRecede`、`SheetRecedePage`、`SheetRecedeSheet` | `ui/themes/motion.dart`、`ui/themes/shapes.dart` | `dart:async`、`dart:math`、`flutter` |
| `ui/themes/squircle.dart` | `SquircleBorder`、`Squircle` | — | `flutter` |
| `ui/themes/theme.dart` | 统一导出主题 API | `themes/accent.dart`（导出）、`ui/themes/app_theme.dart`（导出）、`ui/themes/backdrop.dart`（导出）、`ui/themes/feather.dart`（导出）、`ui/themes/frame_clock.dart`（导出）、`ui/themes/glass.dart`（导出）、`ui/themes/highlight_theme.dart`（导出）、`ui/themes/ink_glow.dart`（导出）、`ui/themes/motion.dart`（导出）、`themes/oklch.dart`（导出）、`ui/themes/page_transitions.dart`（导出）、`themes/palette.dart`（导出）、`ui/themes/semantic_colors.dart`（导出）、`ui/themes/shapes.dart`（导出）、`ui/themes/squircle.dart`（导出）、`themes/theme_pack.dart`（导出）、`themes/surfaces.dart`（导出）、`ui/themes/theme_reveal.dart`（导出）、`ui/themes/theme_style.dart`（导出）、`ui/themes/typography.dart`（导出） | — |
| `ui/themes/theme_reveal.dart` | `ThemeRevealHost` | `ui/themes/motion.dart` | `dart:math`、`dart:ui`、`flutter` |
| `ui/themes/theme_style.dart` | `OasxThemeStyle` | `l10n/l10n.dart`、`themes/theme_pack.dart`、`themes/accent.dart`、`ui/themes/highlight_theme.dart`、`themes/palette.dart`、`ui/themes/semantic_colors.dart`、`ui/themes/shapes.dart`、`ui/themes/squircle.dart`、`themes/surfaces.dart`、`ui/themes/typography.dart` | `dart:io`、`flutter` |
| `ui/themes/typography.dart` | `AppType` | — | `flutter` |
| `ui/themes/wallpaper/wallpaper_frames.dart` | `FrameSource`、`FrameLoop` | `themes/theme_assets.dart` | `dart:async`、`dart:math`、`dart:ui`、`flutter`、`flutter_riverpod` |
| `ui/themes/wallpaper/wallpaper_look.dart` | `WallpaperLook` | `themes/accent.dart`、`themes/surfaces.dart` | `flutter` |
| `ui/themes/wallpaper/wallpaper_render.dart` | `WallpaperBytes`、`WallpaperFrame`、`WallpaperBake`、`WallpaperRenderer` | `ui/themes/wallpaper/wallpaper_look.dart`、`wallpaper/custom_wallpaper.dart` | `dart:async`、`dart:math`、`dart:ui`、`flutter` |
| `ui/common/app_overlay.dart` | showAppDialog、showAppSheet、showAppMenu | `ui/common/surfaces/liquid_surface.dart` | `flutter`、`liquid_glass_widgets` |
| `ui/common/themed_content.dart` | `ThemedMessage`、`ThemedCodeBlock`、`ThemedEmptyConversation` | `ui/themes/theme_style.dart`、`themes/surfaces.dart`、`ui/themes/semantic_colors.dart`、`themes/theme_pack.dart` | `flutter` |
| `ui/common/surfaces/liquid_surface.dart` | `LiquidSurface` | `themes/surfaces.dart` | `dart:ui`、`flutter`、`liquid_glass_widgets` |
| `ui/common/surfaces/theme_background.dart` | `ThemeBackdrop`、`ThemeBackground` | `ui/common/wallpaper/wallpaper_backdrop.dart`、`ui/themes/backdrop.dart` | `flutter`、`liquid_glass_widgets` |
| `ui/common/surfaces/theme_surface.dart` | `ThemeSurface` | `ui/themes/glass.dart` | `flutter` |

## 用户壁纸

用户壁纸分成数据与状态（`wallpaper/`、`state/wallpaper/`）和渲染与页面（`ui/themes/wallpaper/`、`ui/common/wallpaper/`）。数据层只走存储门面，不依赖 `ui/`；渲染层不依赖 Riverpod。下面箭头表示直接导入，烘图器的字节读取函数由 `wallpaper_providers.dart` 注入。

```mermaid
flowchart LR
  Model["wallpaper/custom_wallpaper.dart"] --> Prefs["themes/appearance_preferences.dart"]
  Model --> Store["store/store.dart"]
  Import["wallpaper/wallpaper_import.dart"] --> Store
  Import --> Model
  State["state/wallpaper/wallpaper_state.dart"] --> Model
  State --> Import
  State --> Store
  Providers["ui/common/wallpaper/wallpaper_providers.dart"] --> Store
  Providers --> Render["ui/themes/wallpaper/wallpaper_render.dart"]
  Render --> Model
  Render --> Look["ui/themes/wallpaper/wallpaper_look.dart"]
  Backdrop["ui/common/wallpaper/wallpaper_backdrop.dart"] --> State
  Backdrop --> Providers
  Backdrop --> Look
  Backdrop --> Render
  ThemeBg["ui/common/surfaces/theme_background.dart"] --> Backdrop
  Section["ui/settings/wallpaper_section.dart"] --> Backdrop
  Section --> Editor["ui/common/wallpaper/wallpaper_editor_page.dart"]
```

| 文件 | 主要类型或入口 | 直接仓库依赖 | 外部库 |
| --- | --- | --- | --- |
| `wallpaper/custom_wallpaper.dart` | `CustomWallpaper` | `store/store.dart`、`themes/appearance_preferences.dart` | `dart:convert`、`dart:ui` |
| `wallpaper/wallpaper_import.dart` | `WallpaperImportProblem`、`WallpaperImportResult`、`importWallpaper`、`deleteWallpaper` | `store/store.dart`、`wallpaper/custom_wallpaper.dart` | `dart:math`、`dart:ui`、`file_picker`、`flutter` |
| `state/wallpaper/wallpaper_state.dart` | `CustomWallpaperController`、`customWallpaperProvider` | `store/store.dart`、`wallpaper/custom_wallpaper.dart`、`wallpaper/wallpaper_import.dart` | `flutter_riverpod` |
| `ui/common/wallpaper/wallpaper_providers.dart` | `wallpaperRendererProvider` | `store/store.dart`、`ui/themes/wallpaper/wallpaper_render.dart` | `flutter_riverpod` |
| `ui/common/wallpaper/wallpaper_backdrop.dart` | `WallpaperBackdrop`；含 `WallpaperBackdrop.frameOf` | `state/wallpaper/wallpaper_state.dart`、`ui/common/wallpaper/wallpaper_providers.dart`、`ui/themes/backdrop.dart`、`ui/themes/wallpaper/wallpaper_look.dart`、`ui/themes/wallpaper/wallpaper_render.dart`、`wallpaper/custom_wallpaper.dart` | `dart:async`、`dart:ui`、`flutter`、`flutter_riverpod` |
| `ui/common/wallpaper/wallpaper_editor_page.dart` | `showWallpaperEditor`、`WallpaperEditorPage` | `state/wallpaper/wallpaper_state.dart`、`store/store.dart`、`themes/surfaces.dart`、`ui/themes/app_icons.dart`、`ui/themes/app_theme.dart`、`ui/themes/glass.dart`、`ui/themes/interaction/pressable.dart`、`ui/themes/motion.dart`、`wallpaper/custom_wallpaper.dart` | `dart:async`、`dart:math`、`dart:ui`、`exui`、`flutter`、`flutter_riverpod` |
| `ui/common/wallpaper/wallpaper_preview_page.dart` | `showWallpaperPreview`、`WallpaperPreviewPage`、`WallpaperSampleChat` | `themes/surfaces.dart`、`ui/common/wallpaper/wallpaper_backdrop.dart`、`ui/themes/app_icons.dart`、`ui/themes/app_theme.dart`、`ui/themes/glass.dart`、`ui/themes/motion.dart`、`ui/themes/semantic_colors.dart`、`ui/themes/shapes.dart` | `exui`、`flutter` |

`showWallpaperPreview` 当前没有调用方，预览页保留但未接入设置页；`ui/common/wallpaper/wallpaper_editor_page.dart` 的取景结果通过 `customWallpaperProvider.notifier.frame(zoom, alignX, alignY)` 回写。
