import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';

void main() {
  test('支持 shader filter 的原生平台在启动时预加载 premium 着色器', () {
    expect(
      liquidGlassWarmUpMode(isWeb: false, shaderFilterSupported: true),
      GlassWarmUpMode.always,
    );
  });

  test('Web 与不支持 shader filter 的平台不预加载 premium 着色器', () {
    expect(
      liquidGlassWarmUpMode(isWeb: true, shaderFilterSupported: true),
      GlassWarmUpMode.auto,
    );
    expect(
      liquidGlassWarmUpMode(isWeb: false, shaderFilterSupported: false),
      GlassWarmUpMode.auto,
    );
  });
}
