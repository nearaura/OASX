import 'dart:math' as math;

import 'package:exui/exui.dart';
import 'package:flutter/cupertino.dart' show CupertinoTheme, CupertinoThemeData;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';

// 主页液态玻璃展示：质量跟随设置里的玻璃渲染档位（默认自动），背景是彩绘（大字 + 光斑），用来观察多通道着色器的折射与色散；展示页不常驻动画，避免测试里 `pumpAndSettle` 无法收敛。 见 docs/openspec/changes/home/design.md$5
class LiquidGlassShowcase extends ConsumerStatefulWidget {
  const LiquidGlassShowcase({super.key});

  @override
  ConsumerState<LiquidGlassShowcase> createState() =>
      _LiquidGlassShowcaseState();
}

class _LiquidGlassShowcaseState extends ConsumerState<LiquidGlassShowcase> {
  static const _palettes = <_BackdropPalette>[
    _BackdropPalette(
      name: '极光',
      bg0: Color(0xFF050816),
      bg1: Color(0xFF14103F),
      bg2: Color(0xFF042330),
      accents: [Color(0xFF3BE8FF), Color(0xFF9B6BFF), Color(0xFF5CFFB8)],
      tint: Color(0x33DFF6FF),
    ),
    _BackdropPalette(
      name: '熔岩',
      bg0: Color(0xFF1A0505),
      bg1: Color(0xFF32101A),
      bg2: Color(0xFF1C0A24),
      accents: [Color(0xFFFF5E3A), Color(0xFFFFB13B), Color(0xFFFF2D95)],
      tint: Color(0x33FFE5D6),
    ),
    _BackdropPalette(
      name: '冰川',
      bg0: Color(0xFF03121D),
      bg1: Color(0xFF0A2E42),
      bg2: Color(0xFF082235),
      accents: [Color(0xFF7FE8FF), Color(0xFF9FD8FF), Color(0xFFE8FBFF)],
      tint: Color(0x33E6F9FF),
    ),
  ];

  int _paletteIndex = 0;
  int _material = 1;
  double _refraction = 1.24;
  bool _dispersion = true;
  bool _glow = true;

  _BackdropPalette get _palette => _palettes[_paletteIndex];

  LiquidGlassSettings _settings() {
    final palette = _palette;
    final thickness = switch (_material) {
      0 => 18.0,
      1 => 30.0,
      _ => 38.0,
    };
    final chromatic = switch (_material) {
      0 => 0.008,
      1 => 0.03,
      _ => 0.06,
    };
    return LiquidGlassSettings.ios27Dark.copyWith(
      glassColor: palette.tint,
      thickness: thickness,
      refractiveIndex: _refraction,
      chromaticAberration: _dispersion ? chromatic : 0,
      lightIntensity: _glow ? 0.4 : 0,
      saturation: 1.45,
    );
  }

  Future<void> _openDialog() {
    final settings = _settings();
    return GlassDialog.show<void>(
      context: context,
      title: '液态玻璃弹窗',
      message: 'Premium 多通道着色器：折射、色散与镜面高光。',
      quality: ref.read(glassQualityProvider),
      settings: settings,
      actions: [
        GlassDialogAction(
          label: '关闭',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        GlassDialogAction(
          label: '太棒了',
          isPrimary: true,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = _palette;
    final settings = _settings();
    final accent = palette.accents.first;
    final quality = ref.watch(glassQualityProvider);

    return GlassTheme(
      data: const GlassThemeData.ios27(brightness: Brightness.dark),
      child: Theme(
        data: Theme.of(context).copyWith(brightness: Brightness.dark),
        child: CupertinoTheme(
          data: const CupertinoThemeData(brightness: Brightness.dark),
          child:
              [
                    RepaintBoundary(
                      child: CustomPaint(painter: _BackdropPainter(palette)),
                    ),
                    SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 22, 24, 32),
                      child: [
                        Text(
                          'PREMIUM · IOS 27 MATERIAL',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: .7),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 4,
                          ),
                        ),
                        8.0.sizedHeight,
                        const Text(
                          'Liquid Glass',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 46,
                            fontWeight: FontWeight.w800,
                            height: 1,
                            letterSpacing: -1.5,
                          ),
                        ),
                        10.0.sizedHeight,
                        Text(
                          '真实折射 · 色散 · 镜面高光 · 液态形变',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: .72),
                            fontSize: 14,
                          ),
                        ),
                        18.0.sizedHeight,
                        GlassTabBar.inline(
                              tabs: const [
                                GlassTab(label: '极光'),
                                GlassTab(label: '熔岩'),
                                GlassTab(label: '冰川'),
                              ],
                              selectedIndex: _paletteIndex,
                              onTabSelected: (index) =>
                                  setState(() => _paletteIndex = index),
                              quality: quality,
                              settings: settings,
                              selectedLabelColor: Colors.white,
                              unselectedLabelColor: Colors.white.withValues(
                                alpha: .66,
                              ),
                            )
                            .sizedBox(width: 300)
                            .align(alignment: Alignment.centerLeft),
                        22.0.sizedHeight,
                        GlassContainer.card(
                          quality: quality,
                          useOwnLayer: true,
                          settings: settings,
                          padding: const EdgeInsets.all(24),
                          child:
                              [
                                [
                                  const Icon(
                                    Icons.auto_awesome_rounded,
                                    color: Colors.white,
                                  ).container(
                                    width: 46,
                                    height: 46,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      gradient: LinearGradient(
                                        colors: palette.accents,
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                    ),
                                  ),
                                  [
                                        const Text(
                                          'Premium 渲染管线',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        2.0.sizedHeight,
                                        Text(
                                          '多通道 Impeller 着色器 · 实时采样背景',
                                          style: TextStyle(
                                            color: Colors.white.withValues(
                                              alpha: .66,
                                            ),
                                            fontSize: 12,
                                          ),
                                        ),
                                      ]
                                      .column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                      )
                                      .expandedFlex(),
                                ].row(spacing: 12),
                                18.0.sizedHeight,
                                const Text(
                                  '折射、色散与高光，\n来自同一块液态玻璃。',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                    height: 1.25,
                                  ),
                                ),
                                18.0.sizedHeight,
                                [
                                  _Stat(
                                    value: _refraction.toStringAsFixed(2),
                                    label: '折射率',
                                  ),
                                  _Stat(
                                    value: _dispersion
                                        ? (0.01 + _material * 0.02)
                                              .toStringAsFixed(2)
                                        : '0.00',
                                    label: '色散',
                                  ),
                                  _Stat(
                                    value: quality.name.toUpperCase(),
                                    label: '渲染质量',
                                  ),
                                ].row(),
                              ].column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                              ),
                        ),
                        18.0.sizedHeight,
                        [
                          GlassButton(
                            icon: const Icon(Icons.play_arrow_rounded),
                            onTap: _openDialog,
                            width: 64,
                            height: 56,
                            shape: const LiquidRoundedSuperellipse(
                              borderRadius: 18,
                            ),
                            label: '打开玻璃弹窗',
                            iconColor: Colors.white,
                            glowColor: Colors.white,
                            quality: quality,
                            useOwnLayer: true,
                            settings: settings,
                          ),
                          GlassIconButton(
                            icon: const Icon(Icons.favorite_rounded),
                            onPressed: () => setState(() => _glow = !_glow),
                            size: 56,
                            shape: GlassIconButtonShape.roundedSquare,
                            semanticLabel: '切换高光',
                            quality: quality,
                            useOwnLayer: true,
                            settings: settings,
                          ),
                          GlassIconButton(
                            icon: const Icon(Icons.blur_on_rounded),
                            onPressed: () =>
                                setState(() => _dispersion = !_dispersion),
                            size: 56,
                            shape: GlassIconButtonShape.roundedSquare,
                            semanticLabel: '切换色散',
                            quality: quality,
                            useOwnLayer: true,
                            settings: settings,
                          ),
                        ].row(spacing: 12),
                        16.0.sizedHeight,
                        [
                          for (final label in ['真实折射', '色散边缘', '动态高光'])
                            GlassChip(
                              label: label,
                              icon: const Icon(Icons.diamond_rounded),
                              labelStyle: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                              iconColor: Colors.white,
                              quality: quality,
                              useOwnLayer: true,
                              settings: settings,
                              onTap: () {},
                            ),
                        ].row(spacing: 10),
                        24.0.sizedHeight,
                        const Text(
                          '实时调参',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        10.0.sizedHeight,
                        GlassSegmentedControl(
                          segments: const [
                            GlassSegment(label: '清透'),
                            GlassSegment(label: '折射'),
                            GlassSegment(label: '色散'),
                          ],
                          selectedIndex: _material,
                          onSegmentSelected: (index) =>
                              setState(() => _material = index),
                          quality: quality,
                          useOwnLayer: true,
                          settings: settings,
                          indicatorSettings: settings,
                          selectedTextStyle: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                          unselectedTextStyle: TextStyle(
                            color: Colors.white.withValues(alpha: .7),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        16.0.sizedHeight,
                        [
                          Text(
                            '折射强度 ${_refraction.toStringAsFixed(2)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ).expandedFlex(),
                          Icon(
                            Icons.water_drop_rounded,
                            color: accent,
                            size: 18,
                          ),
                        ].row(),
                        8.0.sizedHeight,
                        GlassSlider(
                          value: _refraction,
                          min: 1.05,
                          max: 1.6,
                          divisions: 11,
                          label: '折射强度',
                          onChanged: (value) =>
                              setState(() => _refraction = value),
                          activeColor: accent,
                          thumbColor: Colors.white,
                          quality: quality,
                          useOwnLayer: true,
                          settings: settings,
                        ),
                        12.0.sizedHeight,
                        [
                          Text(
                            '高光',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: .88),
                              fontWeight: FontWeight.w600,
                            ),
                          ).expandedFlex(),
                          GlassSwitch(
                            value: _glow,
                            onChanged: (value) => setState(() => _glow = value),
                            activeColor: accent,
                            quality: quality,
                            useOwnLayer: true,
                            settings: settings,
                          ),
                          24.0.sizedWidth,
                          Text(
                            '色散',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: .88),
                              fontWeight: FontWeight.w600,
                            ),
                          ).expandedFlex(),
                          GlassSwitch(
                            value: _dispersion,
                            onChanged: (value) =>
                                setState(() => _dispersion = value),
                            activeColor: palette.accents[1],
                            quality: quality,
                            useOwnLayer: true,
                            settings: settings,
                          ),
                        ].row(),
                        24.0.sizedHeight,
                        GlassContainer.card(
                          quality: quality,
                          useOwnLayer: true,
                          settings: settings,
                          padding: const EdgeInsets.all(20),
                          child: [
                            const Icon(
                              Icons.music_note_rounded,
                              color: Colors.white,
                              size: 36,
                            ).container(
                              width: 84,
                              height: 84,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                gradient: LinearGradient(
                                  colors: palette.accents.reversed.toList(),
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                            ),
                            [
                                  const Text(
                                    'Liquid Glass Suite',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  2.0.sizedHeight,
                                  Text(
                                    'Premium Multi-Pass Shader',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: .66,
                                      ),
                                      fontSize: 12,
                                    ),
                                  ),
                                  14.0.sizedHeight,
                                  LinearProgressIndicator(
                                    value: .62,
                                    minHeight: 6,
                                    borderRadius: BorderRadius.circular(4),
                                    backgroundColor: Colors.white.withValues(
                                      alpha: .18,
                                    ),
                                    valueColor: AlwaysStoppedAnimation(
                                      palette.accents.first,
                                    ),
                                  ),
                                ]
                                .column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                )
                                .expandedFlex(),
                          ].row(spacing: 16),
                        ),
                      ].column(crossAxisAlignment: CrossAxisAlignment.start),
                    ),
                  ]
                  .stack(fit: StackFit.expand)
                  .clipRRect(borderRadius: BorderRadius.circular(18)),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return [
      Text(
        value,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
      2.0.sizedHeight,
      Text(
        label,
        style: TextStyle(
          color: Colors.white.withValues(alpha: .6),
          fontSize: 11,
        ),
      ),
    ].column(crossAxisAlignment: CrossAxisAlignment.start).expandedFlex();
  }
}

class _BackdropPalette {
  const _BackdropPalette({
    required this.name,
    required this.bg0,
    required this.bg1,
    required this.bg2,
    required this.accents,
    required this.tint,
  });

  final String name;
  final Color bg0;
  final Color bg1;
  final Color bg2;
  final List<Color> accents;
  final Color tint;

  @override
  bool operator ==(Object other) =>
      other is _BackdropPalette && name == other.name;

  @override
  int get hashCode => name.hashCode;
}

class _BackdropPainter extends CustomPainter {
  const _BackdropPainter(this.palette);

  final _BackdropPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final w = size.width;
    final h = size.height;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.bg0, palette.bg1, palette.bg2],
        ).createShader(rect),
    );

    void blob(Offset center, double radius, Color color, double alpha) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    final a = palette.accents;
    blob(Offset(w * .12, h * .16), math.max(w, h) * .5, a[0], .7);
    blob(Offset(w * .86, h * .1), math.max(w, h) * .42, a[1], .65);
    blob(Offset(w * .78, h * .68), math.max(w, h) * .5, a[2], .45);
    blob(Offset(w * .18, h * .8), math.max(w, h) * .36, a[1], .45);

    // 斜向霓虹光带，玻璃边缘经过时会产生明显折射。 见 docs/openspec/changes/home/design.md$5
    final beam = Path()
      ..moveTo(-w * .1, h * .58)
      ..lineTo(w * .35, h * .32)
      ..lineTo(w * .5, h * .46)
      ..lineTo(-w * .02, h * .74)
      ..close();
    canvas.drawPath(
      beam,
      Paint()
        ..shader = LinearGradient(
          colors: [
            a[0].withValues(alpha: .55),
            a[1].withValues(alpha: .18),
            a[2].withValues(alpha: .04),
          ],
        ).createShader(rect),
    );

    // 同心圆环与星点，放大折射后的形变。 见 docs/openspec/changes/home/design.md$5
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var i = 0; i < 5; i++) {
      final r = w * (.055 + i * .036);
      ringPaint.color = Colors.white.withValues(alpha: .12 - i * .018);
      canvas.drawCircle(Offset(w * .62, h * .42), r, ringPaint);
    }
    final random = math.Random(11);
    final dotPaint = Paint();
    for (var i = 0; i < 46; i++) {
      final p = Offset(random.nextDouble() * w, random.nextDouble() * h);
      dotPaint.color = Colors.white.withValues(
        alpha: .08 + random.nextDouble() * .28,
      );
      canvas.drawCircle(p, .8 + random.nextDouble() * 1.6, dotPaint);
    }

    // 玻璃后面的大字：premium 的折射会把字形压弯，是最直观的效果展示。 见 docs/openspec/changes/home/design.md$5
    final text = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: 'LIQUID',
        style: TextStyle(
          color: Colors.white.withValues(alpha: .16),
          fontSize: w * .24,
          fontWeight: FontWeight.w900,
          letterSpacing: 8,
        ),
      ),
    )..layout();
    canvas.save();
    canvas.translate(w * .06, h * .08);
    canvas.rotate(-.08);
    text.paint(canvas, Offset.zero);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter oldDelegate) =>
      oldDelegate.palette != palette;
}
