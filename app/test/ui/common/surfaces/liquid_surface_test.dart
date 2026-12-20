import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';

void main() {
  test('按平台把渲染档位换算成 GlassQuality', () {
    GlassQuality resolve(
      GlassRenderMode mode, {
      TargetPlatform platform = TargetPlatform.windows,
      bool shaderFilterSupported = true,
    }) => liquidGlassQuality(
      mode: mode,
      isWeb: false,
      platform: platform,
      shaderFilterSupported: shaderFilterSupported,
    );

    expect(resolve(GlassRenderMode.auto), GlassQuality.standard);
    expect(
      resolve(GlassRenderMode.auto, platform: TargetPlatform.android),
      GlassQuality.premium,
    );
    expect(resolve(GlassRenderMode.premium), GlassQuality.premium);
    expect(
      resolve(GlassRenderMode.premium, platform: TargetPlatform.android),
      GlassQuality.premium,
    );
    expect(resolve(GlassRenderMode.standard), GlassQuality.standard);
    expect(
      resolve(GlassRenderMode.standard, platform: TargetPlatform.iOS),
      GlassQuality.standard,
    );
    expect(
      resolve(GlassRenderMode.premium, shaderFilterSupported: false),
      GlassQuality.standard,
    );
    expect(
      liquidGlassQuality(
        mode: GlassRenderMode.premium,
        isWeb: true,
        platform: TargetPlatform.android,
        shaderFilterSupported: true,
      ),
      GlassQuality.standard,
    );
  });

  test('Android、iOS、macOS 在支持 shader filter 时预加载 premium 着色器', () {
    for (final platform in [
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.macOS,
    ]) {
      expect(
        liquidGlassWarmUpMode(
          isWeb: false,
          platform: platform,
          shaderFilterSupported: true,
        ),
        GlassWarmUpMode.always,
      );
    }
  });

  test('Windows 与 Linux 不预加载 premium 着色器', () {
    for (final platform in [TargetPlatform.windows, TargetPlatform.linux]) {
      expect(
        liquidGlassWarmUpMode(
          isWeb: false,
          platform: platform,
          shaderFilterSupported: true,
        ),
        GlassWarmUpMode.auto,
      );
    }
  });

  test('Web 与不支持 shader filter 的平台不预加载 premium 着色器', () {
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
        platform: TargetPlatform.android,
        shaderFilterSupported: false,
      ),
      GlassWarmUpMode.auto,
    );
  });
}
