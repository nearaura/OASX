// 设置 › 壁纸 › 调整位置：图片铺满整屏，按屏幕将要取景的样子显示。拖动移动、双指缩放 （始终盖住屏幕）；完成保留取景。 见 docs/openspec/changes/add-wallpaper-background/design.md

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/wallpaper/wallpaper_state.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/themes/surfaces.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:oasx/ui/themes/app_theme.dart';
import 'package:oasx/ui/themes/glass.dart';
import 'package:oasx/ui/themes/interaction/pressable.dart';
import 'package:oasx/ui/themes/motion.dart';
import 'package:oasx/wallpaper/custom_wallpaper.dart';

Future<void> showWallpaperEditor(
  BuildContext context,
  CustomWallpaper wallpaper,
) => Navigator.of(context).push(
  PageRouteBuilder<void>(
    opaque: true,
    transitionDuration: AppMotion.of(context, AppMotion.standard),
    reverseTransitionDuration: AppMotion.of(context, AppMotion.quick),
    pageBuilder: (context, _, _) => WallpaperEditorPage(wallpaper: wallpaper),
    transitionsBuilder: (context, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  ),
);

class WallpaperEditorPage extends ConsumerStatefulWidget {
  const WallpaperEditorPage({super.key, required this.wallpaper});

  final CustomWallpaper wallpaper;

  // 图片长边最多解码到这个尺寸：足够放大看。 见 docs/openspec/changes/add-wallpaper-background/design.md
  static const decodeSide = 2560;

  @override
  ConsumerState<WallpaperEditorPage> createState() =>
      _WallpaperEditorPageState();
}

class _WallpaperEditorPageState extends ConsumerState<WallpaperEditorPage> {
  final _transform = TransformationController();
  ui.Image? _picture;
  bool _failed = false;
  Size? _screen;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _transform.dispose();
    _picture?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    ui.Codec? codec;
    try {
      final bytes = await ref
          .read(blobStoreProvider)
          .read(widget.wallpaper.path);
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      codec = await ui.instantiateImageCodecWithSize(
        buffer,
        getTargetSize: (w, h) {
          final scale = math.min(
            1.0,
            WallpaperEditorPage.decodeSide / math.max(w, h),
          );
          return ui.TargetImageSize(
            width: math.max(1, (w * scale).round()),
            height: math.max(1, (h * scale).round()),
          );
        },
      );
      final image = (await codec.getNextFrame()).image;
      if (!mounted) {
        image.dispose();
        return;
      }
      setState(() => _picture = image);
    } on Object {
      if (mounted) setState(() => _failed = true);
    } finally {
      codec?.dispose();
    }
  }

  // 图片按盖住 [screen] 的大小摆好后的尺寸。 见 docs/openspec/changes/add-wallpaper-background/design.md
  Size _cover(Size screen) {
    final p = _picture!;
    final scale = math.max(screen.width / p.width, screen.height / p.height);
    return Size(p.width * scale, p.height * scale);
  }

  // 在 [screen] 大小的视图里显示 [zoom] 与 [alignX] / [alignY] 的矩阵。 见 docs/openspec/changes/add-wallpaper-background/design.md
  Matrix4 _matrixFor(Size screen, double zoom, double alignX, double alignY) {
    final child = _cover(screen);
    final z = zoom.clamp(1.0, CustomWallpaper.maxZoom);
    final spare = Size(
      child.width - screen.width / z,
      child.height - screen.height / z,
    );
    final left = spare.width / 2 * (1 + alignX);
    final top = spare.height / 2 * (1 + alignY);
    return Matrix4.identity()
      ..translateByDouble(-left * z, -top * z, 0, 1)
      ..scaleByDouble(z, z, 1, 1);
  }

  // 视图现在显示的取景。 见 docs/openspec/changes/add-wallpaper-background/design.md
  (double, double, double) _framing(Size screen) {
    final m = _transform.value;
    final z = m.getMaxScaleOnAxis();
    final child = _cover(screen);
    final left = -m.storage[12] / z;
    final top = -m.storage[13] / z;
    final spare = Size(
      child.width - screen.width / z,
      child.height - screen.height / z,
    );
    double align(double offset, double room) =>
        room < 0.5 ? 0 : (offset / room * 2 - 1).clamp(-1.0, 1.0);
    return (z, align(left, spare.width), align(top, spare.height));
  }

  Future<void> _done() async {
    final screen = _screen;
    if (_picture == null || screen == null) {
      Navigator.of(context).pop();
      return;
    }
    final (zoom, alignX, alignY) = _framing(screen);
    final navigator = Navigator.of(context);
    await ref
        .read(customWallpaperProvider.notifier)
        .frame(zoom: zoom, alignX: alignX, alignY: alignY);
    navigator.pop();
  }

  void _reset() {
    final screen = _screen;
    if (screen == null || _picture == null) return;
    unawaited(HapticFeedback.selectionClick());
    _transform.value = _matrixFor(screen, 1, 0, 0);
  }

  @override
  Widget build(BuildContext context) {
    // 照片自己的页面：用当前配色的深色主题，控件颜色和背后的照片一致。 见 docs/openspec/changes/add-wallpaper-background/design.md
    final surfaces = OasxSurfaces.of(context);
    return Theme(
      data: buildDarkTheme(
        accent: surfaces.accent,
        glassBlur: surfaces.blurEnabled,
        instantPages: AppMotion.reduced(context),
      ),
      child: Builder(builder: _page),
    );
  }

  Widget _page(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final screen = MediaQuery.sizeOf(context);
    final picture = _picture;
    if (picture != null && _screen != screen) {
      // 第一次布局（或转屏）：用存着的取景。 见 docs/openspec/changes/add-wallpaper-background/design.md
      final w = widget.wallpaper;
      final framing = _screen == null
          ? (w.zoom, w.alignX, w.alignY)
          : _framing(_screen!);
      _screen = screen;
      _transform.value = _matrixFor(screen, framing.$1, framing.$2, framing.$3);
    }
    final hint = Theme.of(context).textTheme.labelLarge
        ?.copyWith(color: Theme.of(context).colorScheme.onSurface);
    final cover = picture == null ? null : _cover(screen);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: oasxSystemOverlay(Brightness.dark),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: [
          if (picture != null)
            InteractiveViewer(
              key: const ValueKey('wallpaper-editor-view'),
              transformationController: _transform,
              constrained: false,
              minScale: 1,
              maxScale: CustomWallpaper.maxZoom,
              boundaryMargin: EdgeInsets.zero,
              child: RawImage(
                image: picture,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.medium,
              ).sizedBox(width: cover!.width, height: cover.height),
            )
          else
            (_failed
                    ? Text(
                        'wallpaperUnreadable'.tr(),
                        style: hint?.copyWith(color: Colors.white),
                      )
                    : const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ).sizedBox(width: 24, height: 24))
                .center(),
          // 状态栏和按钮下面压一层柔软的阴影，任何图片上都读得清。 见 docs/openspec/changes/add-wallpaper-background/design.md
          const IgnorePointer(child: _Shade()),
          [
            _GlassKey(
              key: const ValueKey('wallpaper-editor-cancel'),
              tooltip: MaterialLocalizations.of(context).cancelButtonLabel,
              onTap: () => Navigator.of(context).pop(),
              child: Icon(
                AppIcons.close,
                size: 20,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const Spacer(),
            GlassSurface(
              key: const ValueKey('wallpaper-editor-done'),
              tier: GlassTier.chrome,
              stadium: true,
              onTap: picture == null ? null : () => unawaited(_done()),
              child: Text(
                'commonDone'.tr(),
                style: hint?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ).center().paddingSymmetric(horizontal: 20).sizedBox(height: 44),
            ),
          ].row().positioned(left: 12, right: 12, top: padding.top + 6),
          if (picture != null)
            GlassSurface(
              tier: GlassTier.chrome,
              stadium: true,
              child: [
                18.0.gapHorizontal,
                Text('wallpaperEditorHint'.tr(), style: hint),
                10.0.gapHorizontal,
                VerticalDivider(
                  width: 1,
                  color: Theme.of(context).colorScheme.outlineVariant,
                ).sizedBox(height: 16),
                Semantics(
                  button: true,
                  child: Pressable(
                    key: const ValueKey('wallpaper-editor-reset'),
                    onTap: _reset,
                    child:
                        Text(
                              'wallpaperEditorReset'.tr(),
                              style: hint?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            )
                            .center()
                            .paddingOnly(left: 12, right: 18)
                            .sizedBox(height: 40),
                  ),
                ),
              ].row(mainAxisSize: MainAxisSize.min).sizedBox(height: 40),
            ).center().positioned(
              left: 0,
              right: 0,
              bottom: padding.bottom + 20,
            ),
        ].stack(fit: StackFit.expand),
      ),
    );
  }
}

class _GlassKey extends StatelessWidget {
  const _GlassKey({
    super.key,
    required this.tooltip,
    required this.onTap,
    required this.child,
  });

  final String tooltip;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: GlassSurface(
      tier: GlassTier.chrome,
      circle: true,
      onTap: onTap,
      child: child.center().sizedBox(width: 44, height: 44),
    ),
  );
}

class _Shade extends StatelessWidget {
  const _Shade();

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    const shade = Color(0x59000000);
    return [
      const SizedBox.shrink().container(
        height: padding.top + 72,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [shade, Color(0x00000000)],
          ),
        ),
      ),
      const Spacer(),
      const SizedBox.shrink().container(
        height: padding.bottom + 88,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [shade, Color(0x00000000)],
          ),
        ),
      ),
    ].column();
  }
}
