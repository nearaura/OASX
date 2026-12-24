import 'dart:ui' show ImageFilter;

import 'package:exui/exui.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb, visibleForTesting;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/themes/surfaces.dart';
import 'package:oasx/ui/themes/theme_style.dart';

// 启动时液态玻璃着色器预热模式：Premium 多通道 shader 只在 Android、iOS 和 macOS 启用，Windows 与 Linux 限为 standard，启动时预热 premium 会拖延首帧。 见 docs/openspec/changes/theme/code-structure.md
@visibleForTesting
GlassWarmUpMode liquidGlassWarmUpMode({
  required bool isWeb,
  required TargetPlatform platform,
  required bool shaderFilterSupported,
}) =>
    !isWeb &&
        shaderFilterSupported &&
        (platform == TargetPlatform.android ||
            platform == TargetPlatform.iOS ||
            platform == TargetPlatform.macOS)
    ? GlassWarmUpMode.always
    : GlassWarmUpMode.auto;

Future<void> initializeLiquidGlass() {
  return LiquidGlassWidgets.initialize(
    warmUpMode: liquidGlassWarmUpMode(
      isWeb: kIsWeb,
      platform: defaultTargetPlatform,
      shaderFilterSupported: ImageFilter.isShaderFilterSupported,
    ),
  );
}

// 只加载着色器资源，不触发编译；真正编译发生在首次绘制。 见 docs/openspec/changes/root-gate/design.md$3.1
Future<void> warmUpPremiumLiquidGlass() {
  return LiquidGlassWidgets.initialize(warmUpMode: GlassWarmUpMode.always);
}

// 把渲染档位换算成库里的 [GlassQuality]：不支持 shader filter 的平台（Web / Skia）只能走 standard 轻量着色器，选「最高」也会落到这里。 见 docs/openspec/changes/theme/code-structure.md
@visibleForTesting
GlassQuality liquidGlassQuality({
  required GlassRenderMode mode,
  required bool isWeb,
  required TargetPlatform platform,
  required bool shaderFilterSupported,
}) {
  if (isWeb || !shaderFilterSupported) return GlassQuality.standard;
  return switch (mode) {
    GlassRenderMode.premium => GlassQuality.premium,
    GlassRenderMode.standard => GlassQuality.standard,
    GlassRenderMode.auto =>
      platform == TargetPlatform.android ||
              platform == TargetPlatform.iOS ||
              platform == TargetPlatform.macOS
          ? GlassQuality.premium
          : GlassQuality.standard,
  };
}

final glassShaderFilterSupportedProvider = Provider<bool>(
  (ref) => ImageFilter.isShaderFilterSupported,
);

// 当前玻璃渲染档位对应的质量。设置在存储恢复后由 `settingsProvider` 给出，所以这里读到的始终是持久化过的选择。 见 docs/openspec/changes/theme/code-structure.md
final glassQualityProvider = Provider<GlassQuality>((ref) {
  final mode = ref.watch(settingsProvider).glassRenderMode;
  return liquidGlassQuality(
    mode: mode,
    isWeb: kIsWeb,
    platform: defaultTargetPlatform,
    shaderFilterSupported: ref.watch(glassShaderFilterSupportedProvider),
  );
});

class LiquidSurface extends ConsumerWidget {
  const LiquidSurface.overlay({
    super.key,
    required this.child,
    this.radius,
    this.backgroundKey,
    this.quality,
  });
  const LiquidSurface.bottomBar({super.key, required this.child})
    : radius = null,
      backgroundKey = null,
      quality = null;
  final Widget child;

  // 缺省跟随主题 cardRadius（缺省 12）；显式值只给确实需要独立半径的浮层。 见 docs/openspec/changes/theme/design.md
  final double? radius;
  final GlobalKey? backgroundKey;

  // 覆盖 [glassQualityProvider]；根门预热时强制 premium，即使设置尚未恢复。 见 docs/openspec/changes/root-gate/design.md$3.1
  final GlassQuality? quality;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = OasxSurfaces.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final surfaceRadius = radius ?? OasxThemeStyle.of(context).cardRadius;
    final GlassQuality resolvedQuality =
        quality ?? ref.watch(glassQualityProvider);
    final settings = LiquidGlassSettings(
      glassColor: theme.sheet.fill.withValues(alpha: dark ? .72 : .62),
      bodyMode: GlassBodyMode.clear,
      blur: 8,
      thickness: 28,
      refractiveIndex: 1.18,
      chromaticAberration: .015,
      lightIntensity: .7,
      saturation: 1.25,
    );
    final shape = LiquidRoundedSuperellipse(borderRadius: surfaceRadius);
    final content = Material(type: MaterialType.transparency, child: child);
    // Web 背景采样。 见 docs/openspec/changes/theme/code-structure.md
    final glass =
        !ImageFilter.isShaderFilterSupported &&
            !GlassAccessibilityData.of(context).reduceTransparency
        ? LightweightLiquidGlass(
            key: ValueKey(theme),
            shape: shape,
            settings: settings,
            backgroundKey: backgroundKey ?? LiquidGlassScope.of(context),
            child: content,
          )
        : AdaptiveGlass(
            key: ValueKey(resolvedQuality),
            shape: shape,
            settings: settings,
            quality: resolvedQuality,
            child: content,
          );
    return glass
        .decoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(surfaceRadius),
            border: Border.all(
              color: Colors.white.withValues(alpha: dark ? .18 : .75),
              width: .75,
            ),
          ),
          position: DecorationPosition.foreground,
        )
        .decoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(surfaceRadius),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: dark ? .18 : .06),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
        );
  }
}
