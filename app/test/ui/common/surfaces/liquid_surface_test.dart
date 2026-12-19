import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';

void main() {
  test('Windows 与 Linux 不预加载不支持的平台 premium 着色器', () {
    expect(
      liquidGlassWarmUpMode(
        isWeb: false,
        platform: TargetPlatform.windows,
        shaderFilterSupported: true,
      ),
      GlassWarmUpMode.auto,
    );
    expect(
      liquidGlassWarmUpMode(
        isWeb: false,
        platform: TargetPlatform.linux,
        shaderFilterSupported: true,
      ),
      GlassWarmUpMode.auto,
    );
  });

  test('支持 shader filter 的移动端保留 premium 着色器预热', () {
    expect(
      liquidGlassWarmUpMode(
        isWeb: false,
        platform: TargetPlatform.android,
        shaderFilterSupported: true,
      ),
      GlassWarmUpMode.always,
    );
  });

  test('Web 与不支持 shader filter 的平台不强制预热 premium 着色器', () {
    expect(
      liquidGlassWarmUpMode(
        isWeb: true,
        platform: TargetPlatform.android,
        shaderFilterSupported: true,
      ),
      GlassWarmUpMode.auto,
    );
    expect(
      liquidGlassWarmUpMode(
        isWeb: false,
        platform: TargetPlatform.windows,
        shaderFilterSupported: false,
      ),
      GlassWarmUpMode.auto,
    );
  });
}
