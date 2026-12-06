import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../../themes/theme_scope.dart';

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
    final theme = AppThemeScope.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final settings = LiquidGlassSettings(
      glassColor: theme.palette['sheetFill'].withValues(
        alpha: dark ? .72 : .62,
      ),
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
    return DecoratedBox(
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
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: Colors.white.withValues(alpha: dark ? .18 : .75),
            width: .75,
          ),
        ),
        child: glass,
      ),
    );
  }
}
