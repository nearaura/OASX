import 'dart:ui';

import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

// 顶部横排与窄屏底栏共用同一组液态玻璃参数，参数取库 demo 的默认值。 见 docs/openspec/changes/style-sidebar-appbar/design.md
abstract final class OasxGlassCapsule {
  static const interactionBehavior = GlassInteractionBehavior.full;
  static const iconSize = 28.0;
  static const labelFontSize = 10.0;
  static const iconLabelSpacing = 0.0;
  static const barHeight = 62.0;
  static const verticalPadding = 20.0;
  static const horizontalPadding = 21.0;
  static const topTabWidth = 64.0;
  static const topBarHeight = 42.0;
  static const topVerticalPadding = 4.0;
  static const topHorizontalPadding = 12.0;
  static const topCapsuleHeight = topBarHeight + topVerticalPadding * 2;
  static const settings = LiquidGlassSettings(
    glassColor: Color.fromRGBO(255, 255, 255, 0.08),
    thickness: 30,
    blur: 3,
    chromaticAberration: .01,
    lightAngle: GlassDefaults.lightAngle,
    lightIntensity: .5,
    ambientStrength: 0,
    refractiveIndex: 1.2,
    saturation: 1.2,
    specularSharpness: GlassSpecularSharpness.medium,
  );

  // 宽屏顶部只要选中项的玻璃指示器，轨道材质全透明，不画整条胶囊玻璃背景。 见 docs/openspec/changes/style-sidebar-appbar/design.md
  static const barTransparentSettings = LiquidGlassSettings(
    glassColor: Color.fromRGBO(255, 255, 255, 0),
    thickness: 0,
    blur: 0,
    chromaticAberration: 0,
    ambientStrength: 0,
    shadowElevation: 0,
    specularSharpness: GlassSpecularSharpness.medium,
  );
}
