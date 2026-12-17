import 'dart:ui' show ImageFilter;

import 'package:exui/exui.dart';
import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/themes/surfaces.dart';

/// 启动时液态玻璃着色器预热模式。
///
/// Windows 等 `GlassWarmUpMode.auto` 会跳过多通道预加载的平台若支持 shader
/// filter，需改为 `always`，避免首次打开弹层时才异步加载 premium 着色器。
/// 见 docs/openspec/changes/theme/code-structure.md「液态玻璃接入」。
@visibleForTesting
GlassWarmUpMode liquidGlassWarmUpMode({
  required bool isWeb,
  required bool shaderFilterSupported,
}) => !isWeb && shaderFilterSupported
    ? GlassWarmUpMode.always
    : GlassWarmUpMode.auto;

Future<void> initializeLiquidGlass() {
  return LiquidGlassWidgets.initialize(
    warmUpMode: liquidGlassWarmUpMode(
      isWeb: kIsWeb,
      shaderFilterSupported: ImageFilter.isShaderFilterSupported,
    ),
  );
}

class LiquidSurface extends StatelessWidget {
  const LiquidSurface.overlay({
    super.key,
    required this.child,
    this.radius = 12,
    this.backgroundKey,
  });
  const LiquidSurface.bottomBar({super.key, required this.child})
    : radius = 12,
      backgroundKey = null;
  final Widget child;
  final double radius;
  final GlobalKey? backgroundKey;
  @override
  Widget build(BuildContext context) {
    final theme = OasxSurfaces.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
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
    final shape = LiquidRoundedSuperellipse(borderRadius: radius);
    final content = Material(type: MaterialType.transparency, child: child);
    // docs/openspec/changes/theme/code-structure.md：Web 背景采样。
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
            shape: shape,
            settings: settings,
            quality: GlassQuality.premium,
            child: content,
          );
    return glass
        .decoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: Colors.white.withValues(alpha: dark ? .18 : .75),
              width: .75,
            ),
          ),
          position: DecorationPosition.foreground,
        )
        .decoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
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
