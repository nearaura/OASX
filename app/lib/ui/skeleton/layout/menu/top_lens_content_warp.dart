// 改自 liquid_glass_widgets 1.31.0 的 lens_content_warp.dart（MIT） 见 docs/openspec/changes/style-sidebar-appbar/design.md
import 'dart:async';
import 'dart:ui' as ui;

import 'package:exui/exui.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/ui/common/style/style_gap.dart';

typedef TopLensGeometryResolver = ({RRect rrect, Matrix4 transform}) Function(
  Size size,
);

class TopLensContentWarp extends StatefulWidget {
  const TopLensContentWarp({
    required this.optics,
    required this.lift,
    required this.lensGeometry,
    required this.child,
    this.backdrop = const Color(0xFFF5F5F7),
    this.clipBehavior = Clip.antiAlias,
    super.key,
  });
  final IndicatorLensOptics optics;
  final double lift;
  final TopLensGeometryResolver lensGeometry;
  final Color backdrop;

  final Clip clipBehavior;

  final Widget child;

  static const _assetPath =
      'packages/liquid_glass_widgets/shaders/lens_content_warp.frag';
  static ui.FragmentProgram? _program;
  static Future<ui.FragmentProgram> load() =>
      ui.FragmentProgram.fromAsset(_assetPath);

  @override
  State<TopLensContentWarp> createState() => _TopLensContentWarpState();
}

class _TopLensContentWarpState extends State<TopLensContentWarp> {
  static final ui.ImageFilter _identity = ui.ImageFilter.matrix(
    Matrix4.identity().storage,
  );

  ui.FragmentShader? _shader;

  @override
  void initState() {
    super.initState();
    unawaited(_ensureShaderLoaded());
  }

  @override
  void didUpdateWidget(covariant TopLensContentWarp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.optics.enabled && widget.optics.enabled) {
      unawaited(_ensureShaderLoaded());
    }
  }

  Future<void> _ensureShaderLoaded() async {
    if (widget.optics.enabled &&
        TopLensContentWarp._program == null &&
        ui.ImageFilter.isShaderFilterSupported) {
      try {
        TopLensContentWarp._program = await TopLensContentWarp.load();
        if (mounted) setState(() {});
      } on Exception catch (error) {
        debugPrint('Top tab lens shader load failed: $error');
      }
    }
  }

  @override
  void dispose() {
    _shader?.dispose();
    super.dispose();
  }

  bool get _warping =>
      TopLensContentWarp._program != null &&
      widget.optics.enabled &&
      widget.lift > 0.001 &&
      ui.ImageFilter.isShaderFilterSupported;

  ui.ImageFilter _filterFor(Size size) {
    final lens = widget.lensGeometry(size);
    final rect = lens.rrect.outerRect;
    final m = lens.transform.storage;
    final optics = widget.optics;
    final shader = _shader ??= TopLensContentWarp._program!.fragmentShader();
    shader
      ..setFloat(2, size.width)
      ..setFloat(3, size.height)
      ..setFloat(4, rect.center.dx)
      ..setFloat(5, rect.center.dy)
      ..setFloat(6, rect.width / 2)
      ..setFloat(7, rect.height / 2)
      ..setFloat(8, lens.rrect.tlRadiusX)
      ..setFloat(9, optics.contentDisplacement * widget.lift)
      ..setFloat(10, optics.contentBevel)
      ..setFloat(11, optics.ovalization)
      ..setFloat(12, optics.aberration * widget.lift)
      ..setFloat(13, optics.aberrationBand)
      ..setFloat(14, m[0])
      ..setFloat(15, m[1])
      ..setFloat(16, m[4])
      ..setFloat(17, m[5])
      ..setFloat(18, m[12])
      ..setFloat(19, m[13])
      ..setFloat(20, widget.backdrop.r)
      ..setFloat(21, widget.backdrop.g)
      ..setFloat(22, widget.backdrop.b);
    return ui.ImageFilter.shader(shader, filterQuality: ui.FilterQuality.low);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final warping = _warping && !size.isEmpty;
        return ImageFiltered(
          enabled: warping,
          imageFilter: warping ? _filterFor(size) : _identity,
          child:
              [
                    warping
                        ? const ColoredBox(color: Color(0x01000000))
                        : const SizedBox.shrink(),
                    widget.child,
                  ]
                  .stack(fit: StackFit.expand)
                  .clipRect(clipBehavior: warping ? Clip.hardEdge : Clip.none),
        ).clipPath(
          clipBehavior: warping ? Clip.none : widget.clipBehavior,
          clipper: _LensClipper(widget.lensGeometry, clipToLens: !warping),
        );
      },
    );
  }
}

class _LensClipper extends CustomClipper<Path> {
  _LensClipper(this.lensGeometry, {required this.clipToLens});

  final TopLensGeometryResolver lensGeometry;
  final bool clipToLens;

  @override
  Path getClip(Size size) {
    if (!clipToLens) return Path()..addRect(Offset.zero & size);
    final lens = lensGeometry(size);
    return (Path()..addRRect(lens.rrect)).transform(lens.transform.storage);
  }

  @override
  bool shouldReclip(_LensClipper oldClipper) => true;
}
