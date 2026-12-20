// 壁纸身后的页面长什么样：浅色 / 深色下页面渐变的颜色，用来垫在半透明图片下、并作为 提亮 / 压暗的颜色。深色把页面色压向黑，亮图会被"调暗"而不是发灰。 见 docs/openspec/changes/add-wallpaper-background/design.md

import 'package:flutter/material.dart';
import 'package:oasx/themes/accent.dart';
import 'package:oasx/themes/surfaces.dart';

// 一套配色的页面，在一种模式下的样子。 见 docs/openspec/changes/add-wallpaper-background/design.md
@immutable
class WallpaperLook {
  const WallpaperLook({
    required this.brightness,
    required this.veilTop,
    required this.veilBottom,
  });

  // [accent] 的页面在 [brightness] 下的样子。 见 docs/openspec/changes/add-wallpaper-background/design.md
  factory WallpaperLook.forAccent(AppAccent accent, Brightness brightness) =>
      _cache[(accent, brightness)] ??= _make(accent, brightness);

  // [context] 所在页面的样子。 见 docs/openspec/changes/add-wallpaper-background/design.md
  factory WallpaperLook.of(BuildContext context) {
    final theme = Theme.of(context);
    return WallpaperLook.forAccent(
      OasxSurfaces.of(context).accent,
      theme.brightness,
    );
  }

  static final _cache = <(AppAccent, Brightness), WallpaperLook>{};

  // 深色页面色往黑里压多少。 见 docs/openspec/changes/add-wallpaper-background/design.md
  static const deepen = 0.55;

  static WallpaperLook _make(AppAccent accent, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final surfaces = dark
        ? OasxSurfaces.dark(accent)
        : OasxSurfaces.light(accent);
    // 浅色：页面的晨雾。深色：页面的石板压到接近黑，亮图像被调暗的照片（颜色还在）， 而不是蒙上一层灰。 见 docs/openspec/changes/add-wallpaper-background/design.md
    Color veil(Color c) =>
        dark ? Color.lerp(c, const Color(0xFF000000), deepen)! : c;
    return WallpaperLook(
      brightness: brightness,
      veilTop: veil(surfaces.backdropTop),
      veilBottom: veil(surfaces.backdropBottom),
    );
  }

  final Brightness brightness;

  // 页面自己的渐变，垫在图片下面。 见 docs/openspec/changes/add-wallpaper-background/design.md
  final Color veilTop;
  final Color veilBottom;

  bool get dark => brightness == Brightness.dark;

  @override
  bool operator ==(Object other) =>
      other is WallpaperLook &&
      other.brightness == brightness &&
      other.veilTop == veilTop &&
      other.veilBottom == veilBottom;

  @override
  int get hashCode => Object.hash(brightness, veilTop, veilBottom);
}
