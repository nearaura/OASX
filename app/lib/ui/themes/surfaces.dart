import '../../themes/theme_pack.dart';

class SurfaceStyle {
  const SurfaceStyle(
    this.preset,
    this.opacity,
    this.blur,
    this.borderWidth,
    this.shadowOpacity,
  );
  final SurfacePreset preset;
  final double opacity, blur, borderWidth, shadowOpacity;

  factory SurfaceStyle.resolve(ThemePack pack, {SurfacePreset? override}) {
    final s = pack.section('surfaces');
    final preset =
        override ??
        SurfacePreset.values.byName(s['preset'] as String? ?? 'glass');
    double n(String key, double value) => (s[key] as num?)?.toDouble() ?? value;
    return SurfaceStyle(
      preset,
      preset == SurfacePreset.glass ? n('cardOpacity', 1) : 1,
      preset == SurfacePreset.glass ? n('sheetBlur', 12) : 0,
      n('hairlineWidth', preset == SurfacePreset.outlined ? 1 : .5),
      n(
        'shadowOpacity',
        preset == SurfacePreset.flat || preset == SurfacePreset.glass ? 0 : .04,
      ),
    );
  }
}
