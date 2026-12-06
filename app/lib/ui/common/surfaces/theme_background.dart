import 'dart:math' as math;
import 'dart:ui';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../../themes/theme_scope.dart';

class ThemeBody extends StatelessWidget {
  const ThemeBody({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => GlassBackgroundSource(
    child: ThemeBackground(
      child: Material(type: MaterialType.transparency, child: child),
    ),
  );
}

class ThemeBackground extends StatelessWidget {
  const ThemeBackground({
    super.key,
    required this.child,
    this.assets = const {},
  });
  final Widget child;
  final Map<String, dynamic> assets;
  @override
  Widget build(BuildContext context) {
    final theme = AppThemeScope.of(context);
    final p = theme.palette;
    final s = theme.pack.section('surfaces');
    final name = s['backdropImage'] as String?;
    final data = (assets.isEmpty ? theme.assets : assets)[name];
    final reduce = MediaQuery.disableAnimationsOf(context);
    return ColoredBox(
      color: p['surface'],
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [p['backdropTop'], p['backdropBottom']],
              ),
            ),
          ),
          if (data != null)
            Opacity(
              opacity: (s['backdropOpacity'] as num?)?.toDouble() ?? .18,
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(
                  sigmaX: (s['backdropBlur'] as num?)?.toDouble() ?? 0,
                  sigmaY: (s['backdropBlur'] as num?)?.toDouble() ?? 0,
                ),
                child: _BackdropImage(
                  data: data,
                  animate: s['backdropAnimate'] != false && !reduce,
                  repeat: s['backdropRepeat'] == true,
                  alignment: s['backdropAlign'] == 'top'
                      ? Alignment.topCenter
                      : s['backdropAlign'] == 'bottom'
                      ? Alignment.bottomCenter
                      : Alignment.center,
                ),
              ),
            ),
          for (final (color, center) in [
            (
              p['glowPrimary'],
              s['glowLayout'] == 'bottom'
                  ? Alignment.bottomCenter
                  : s['glowLayout'] == 'center'
                  ? Alignment.center
                  : Alignment.topRight,
            ),
            (p['glowSecondary'], Alignment.bottomLeft),
          ])
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: center,
                    radius: 1.05,
                    colors: [
                      color.withValues(
                        alpha:
                            (color.a *
                                    ((theme.pack.section(
                                                  'palette',
                                                )['glowOpacity']
                                                as num?)
                                            ?.toDouble() ??
                                        1))
                                .clamp(0, 1),
                      ),
                      color.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          IgnorePointer(
            child: CustomPaint(painter: _Pattern(s, p['patternInk'])),
          ),
          child,
        ],
      ),
    );
  }
}

class _Pattern extends CustomPainter {
  _Pattern(this.settings, this.ink);
  final Map<String, Object?> settings;
  final Color ink;
  @override
  void paint(Canvas canvas, Size size) {
    final pattern = settings['pattern'] ?? 'none';
    if (pattern == 'none') return;
    final paint = Paint()
      ..color = ink.withValues(
        alpha: (settings['patternOpacity'] as num?)?.toDouble() ?? .06,
      )
      ..strokeWidth = .5;
    final step = 24 * ((settings['patternScale'] as num?)?.toDouble() ?? 1);
    final random = math.Random(0);
    for (double x = 0; x < size.width + size.height; x += step) {
      if (pattern == 'grid' || pattern == 'diagonal') {
        canvas.drawLine(
          Offset(x, 0),
          Offset(pattern == 'diagonal' ? x - size.height : x, size.height),
          paint,
        );
      }
      if (pattern == 'grid' || pattern == 'lines') {
        canvas.drawLine(Offset(0, x), Offset(size.width, x), paint);
      }
      if (pattern == 'dots' || pattern == 'grain')
        for (double y = 0; y < size.height; y += step) {
          canvas.drawCircle(
            Offset(
              pattern == 'grain' ? random.nextDouble() * size.width : x,
              y,
            ),
            pattern == 'grain' ? .5 : 1,
            paint,
          );
        }
    }
  }

  @override
  bool shouldRepaint(_Pattern old) =>
      old.settings != settings || old.ink != ink;
}

class _BackdropImage extends StatefulWidget {
  const _BackdropImage({
    required this.data,
    required this.animate,
    required this.repeat,
    required this.alignment,
  });
  final Uint8List data;
  final bool animate, repeat;
  final Alignment alignment;
  @override
  State<_BackdropImage> createState() => _BackdropImageState();
}

class _BackdropImageState extends State<_BackdropImage> {
  ImageInfo? _frame;
  @override
  void initState() {
    super.initState();
    if (!widget.animate) _decode();
  }

  @override
  void didUpdateWidget(_BackdropImage old) {
    super.didUpdateWidget(old);
    if (old.data != widget.data || old.animate != widget.animate) {
      _frame?.dispose();
      _frame = null;
      if (!widget.animate) _decode();
    }
  }

  Future<void> _decode() async {
    final bytes = widget.data;
    final codec = await instantiateImageCodec(bytes);
    FrameInfo frame;
    try {
      frame = await codec.getNextFrame();
    } finally {
      codec.dispose();
    }
    if (!mounted || bytes != widget.data || widget.animate) {
      frame.image.dispose();
      return;
    }
    setState(() => _frame = ImageInfo(image: frame.image));
  }

  @override
  void dispose() {
    _frame?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.animate
      ? Image.memory(
          widget.data,
          fit: widget.repeat ? null : BoxFit.cover,
          alignment: widget.alignment,
          repeat: widget.repeat ? ImageRepeat.repeat : ImageRepeat.noRepeat,
        )
      : RawImage(
          image: _frame?.image,
          fit: widget.repeat ? null : BoxFit.cover,
          alignment: widget.alignment,
          repeat: widget.repeat ? ImageRepeat.repeat : ImageRepeat.noRepeat,
        );
}
