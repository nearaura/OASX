// 页面背景：有用户壁纸时画烘好的静态图；没有用户壁纸时交还给渐变 / 主题包背景。 壁纸只烘一张屏幕大小的位图；滚动、开合弹层、切页都不重新渲染。窗口尺寸或明暗模式变了才 重新烘。高对比度模式下让回渐变，保证可读性。 见 docs/openspec/changes/add-wallpaper-background/design.md

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/wallpaper/wallpaper_state.dart';
import 'package:oasx/ui/common/wallpaper/wallpaper_providers.dart';
import 'package:oasx/ui/themes/backdrop.dart';
import 'package:oasx/ui/themes/wallpaper/wallpaper_look.dart';
import 'package:oasx/ui/themes/wallpaper/wallpaper_render.dart';
import 'package:oasx/wallpaper/custom_wallpaper.dart';

// 有用户壁纸时铺在 [child] 后面；否则什么也不加。 见 docs/openspec/changes/add-wallpaper-background/design.md
class WallpaperBackdrop extends ConsumerStatefulWidget {
  const WallpaperBackdrop({super.key, required this.child});

  final Widget child;

  // 当前这屏的烘焙参数。 见 docs/openspec/changes/add-wallpaper-background/design.md
  static WallpaperFrame frameOf(BuildContext context) => WallpaperFrame(
    size: MediaQuery.sizeOf(context),
    pixelRatio: MediaQuery.maybeDevicePixelRatioOf(context) ?? 1,
    look: WallpaperLook.of(context),
  );

  @override
  ConsumerState<WallpaperBackdrop> createState() => _WallpaperBackdropState();
}

class _WallpaperBackdropState extends ConsumerState<WallpaperBackdrop> {
  ui.Image? _image;
  (CustomWallpaper, WallpaperFrame)? _wanted;
  (CustomWallpaper, WallpaperFrame)? _shown;
  (CustomWallpaper, WallpaperFrame)? _failed;
  int _generation = 0;

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  void _want(CustomWallpaper wallpaper, WallpaperFrame frame) {
    final key = (wallpaper, frame);
    if (key == _wanted || (key == _shown && _image != null) || key == _failed) {
      return;
    }
    _wanted = key;
    final generation = ++_generation;
    unawaited(
      ref.read(wallpaperRendererProvider).bake(wallpaper, frame).then((image) {
        if (!mounted || generation != _generation) {
          image?.dispose();
          return;
        }
        if (image == null) {
          _failed = key;
          return;
        }
        setState(() {
          _image?.dispose();
          _image = image;
          _shown = key;
          _failed = null;
        });
      }),
    );
  }

  Widget _plain() {
    _generation++;
    _image?.dispose();
    _image = null;
    _wanted = null;
    _shown = null;
    _failed = null;
    return AppBackdrop(child: widget.child);
  }

  @override
  Widget build(BuildContext context) {
    final wallpaper = ref.watch(customWallpaperProvider).value;
    final highContrast = MediaQuery.maybeHighContrastOf(context) ?? false;
    if (wallpaper == null || !wallpaper.on || highContrast) return _plain();
    final frame = WallpaperBackdrop.frameOf(context);
    _want(wallpaper, frame);
    final image = _image;
    return AppBackdrop(
      picture: image == null ? null : BackdropPicture(image: image),
      child: widget.child,
    );
  }
}
