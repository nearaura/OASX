import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../themes/theme_pack.dart';

const accentPresets = <String, (String, double, double)>{
  'mist': ('雾蓝', 267, .125),
  'ink': ('黛青', 238, .085),
  'plum': ('暮紫', 300, .075),
  'teal': ('松石', 186, .068),
  'amber': ('琥珀', 70, .082),
  'graphite': ('石墨', 262, .008),
};

Color oklch(double l, double c, double hue) {
  Color convert(double chroma) {
    final a = chroma * math.cos(hue * math.pi / 180);
    final b = chroma * math.sin(hue * math.pi / 180);
    final x = math.pow(l + .3963377774 * a + .2158037573 * b, 3).toDouble();
    final y = math.pow(l - .1055613458 * a - .0638541728 * b, 3).toDouble();
    final z = math.pow(l - .0894841775 * a - 1.291485548 * b, 3).toDouble();
    double gamma(double v) =>
        v <= .0031308 ? 12.92 * v : 1.055 * math.pow(v, 1 / 2.4) - .055;
    return Color.from(
      alpha: 1,
      red: gamma(4.0767416621 * x - 3.3077115913 * y + .2309699292 * z),
      green: gamma(-1.2684380046 * x + 2.6097574011 * y - .3413193965 * z),
      blue: gamma(-.0041960863 * x - .7034186147 * y + 1.707614701 * z),
    );
  }

  var color = convert(c);
  while ([color.r, color.g, color.b].any((v) => v < 0 || v > 1) && c > .0001) {
    c *= .9;
    color = convert(c);
  }
  return Color.from(
    alpha: 1,
    red: color.r.clamp(0, 1),
    green: color.g.clamp(0, 1),
    blue: color.b.clamp(0, 1),
  );
}

(double, double, double) colorOklch(Color color) {
  double linear(double v) =>
      v <= .04045 ? v / 12.92 : math.pow((v + .055) / 1.055, 2.4).toDouble();
  final r = linear(color.r), g = linear(color.g), b = linear(color.b);
  final x = math
      .pow(.4122214708 * r + .5363325363 * g + .0514459929 * b, 1 / 3)
      .toDouble();
  final y = math
      .pow(.2119034982 * r + .6806995451 * g + .1073969566 * b, 1 / 3)
      .toDouble();
  final z = math
      .pow(.0883024619 * r + .2817188376 * g + .6299787005 * b, 1 / 3)
      .toDouble();
  final l = .2104542553 * x + .793617785 * y - .0040720468 * z;
  final a = 1.9779984951 * x - 2.428592205 * y + .4505937099 * z;
  final bb = .0259040371 * x + .7827717662 * y - .808675766 * z;
  return (
    l,
    math.sqrt(a * a + bb * bb),
    (math.atan2(bb, a) * 180 / math.pi + 360) % 360,
  );
}

double contrast(Color a, Color b) {
  final x = a.computeLuminance();
  final y = b.computeLuminance();
  return (math.max(x, y) + .05) / (math.min(x, y) + .05);
}

Color ensureContrast(Color foreground, Color background, double target) {
  Color flatten(Color c) => Color.alphaBlend(c, background);
  if (contrast(flatten(foreground), background) >= target) return foreground;
  final end =
      contrast(Colors.black, background) > contrast(Colors.white, background)
      ? Colors.black
      : Colors.white;
  double low = 0, high = 1;
  for (var i = 0; i < 24; i++) {
    final mid = (low + high) / 2;
    if (contrast(
          Color.lerp(foreground.withValues(alpha: 1), end, mid)!,
          background,
        ) >=
        target) {
      high = mid;
    } else {
      low = mid;
    }
  }
  return Color.lerp(foreground.withValues(alpha: 1), end, high)!;
}

Color hexColor(Object? value, Color fallback) {
  if (value is! String) return fallback;
  final text = value.substring(1);
  return Color(int.parse(text.length == 6 ? 'ff$text' : text, radix: 16));
}

class AppPalette {
  AppPalette(this.scheme, this.colors);
  final ColorScheme scheme;
  final Map<String, Color> colors;
  Color operator [](String role) => colors[role]!;

  factory AppPalette.resolve({
    required Brightness brightness,
    required ThemePack pack,
    required String preset,
    required double hue,
    Color? seedOverride,
  }) {
    final dark = brightness == Brightness.dark;
    final custom = preset == 'custom';
    final tone = accentPresets[preset] ?? accentPresets['mist']!;
    final seed =
        seedOverride ??
        hexColor(
          pack.section('palette')['seed'],
          preset == 'mist'
              ? const Color(0xff4b67b4)
              : oklch(.53, custom ? .1 : tone.$3, custom ? hue : tone.$2),
        );
    final (_, chroma, seedHue) = colorOklch(seed);
    final specification = pack.section('palette');
    final tintHue =
        (specification['tintHue'] as num?)?.toDouble() ??
        (specification['seed'] == null && preset == 'mist' ||
                pack.id == 'default'
            ? 266
            : seedHue);
    final tintChroma =
        (specification['tintChroma'] as num?)?.toDouble() ??
        (specification['seed'] == null && preset == 'mist' ||
                pack.id == 'default'
            ? 1
            : (chroma / .125).clamp(0, 1));
    Color neutral(int argb) {
      final color = Color(argb);
      if (tintHue == 266 && tintChroma == 1) return color;
      final (l, c, h) = colorOklch(color);
      return oklch(l, c * tintChroma, h + tintHue - 266);
    }

    final low = neutral(dark ? 0xff232730 : 0xfff6f9fe);
    final lowest = neutral(dark ? 0xff14171e : 0xfffbfcff);
    final container = neutral(dark ? 0xff272c36 : 0xffeef1f9);
    final high = neutral(dark ? 0xff2d323c : 0xffe7ebf4);
    final highest = neutral(dark ? 0xff343944 : 0xffdfe4ee);
    final defaultSurface = neutral(dark ? 0xff1c1f28 : 0xfff0f4fd);
    final ink = neutral(dark ? 0xffe6e9f0 : 0xff1e232e);
    final muted = neutral(dark ? 0xffb6bbc5 : 0xff4f5562);
    final seedDark = hexColor(
      specification['seedDark'],
      seed == const Color(0xff4b67b4)
          ? const Color(0xff97b1f0)
          : oklch(.764, chroma * .76, seedHue),
    );
    var scheme = ColorScheme(
      brightness: brightness,
      primary: dark ? seedDark : seed,
      onPrimary: dark ? const Color(0xff121c34) : Colors.white,
      primaryContainer: dark
          ? const Color(0xff2e3c5f)
          : const Color(0xffdee8ff),
      onPrimaryContainer: dark
          ? const Color(0xffd8e1f6)
          : const Color(0xff213262),
      secondary: neutral(dark ? 0xffb3bed2 : 0xff545e6f),
      onSecondary: dark ? const Color(0xff1a2230) : Colors.white,
      secondaryContainer: neutral(dark ? 0xff303642 : 0xffe2e6f0),
      onSecondaryContainer: ink,
      tertiary: Color(dark ? 0xffbeaede : 0xff6b578f),
      onTertiary: dark ? const Color(0xff251c36) : Colors.white,
      tertiaryContainer: Color(dark ? 0xff3e3451 : 0xffece5fb),
      onTertiaryContainer: Color(dark ? 0xffe4ddf3 : 0xff3b2c54),
      error: Color(dark ? 0xffe69089 : 0xffa54743),
      onError: Color(dark ? 0xff331513 : 0xfffdf9f8),
      errorContainer: Color(dark ? 0xff542c29 : 0xffffe2e0),
      onErrorContainer: Color(dark ? 0xfff8d9d7 : 0xff642724),
      surface: defaultSurface,
      onSurface: ink,
      onSurfaceVariant: muted,
      surfaceDim: dark ? lowest : highest,
      surfaceBright: dark ? highest : lowest,
      surfaceContainerLowest: lowest,
      surfaceContainerLow: low,
      surfaceContainer: container,
      surfaceContainerHigh: high,
      surfaceContainerHighest: highest,
      outline: neutral(dark ? 0xff737781 : 0xff7e838d),
      outlineVariant: neutral(dark ? 0xff343841 : 0xffdce0e8),
      shadow: Color(dark ? 0xff03060d : 0xff0b152d),
      scrim: const Color(0xff0b111f),
      surfaceTint: Colors.transparent,
      inverseSurface: dark ? const Color(0xffe6e9f0) : const Color(0xff2c3039),
      onInverseSurface: dark
          ? const Color(0xff1e232e)
          : const Color(0xfff4f6fb),
      inversePrimary: dark ? seed : seedDark,
    );
    final overrides =
        pack.section('palette')[dark ? 'dark' : 'light']
            as Map<String, Object?>? ??
        const {};
    Color get(String role, Color fallback) =>
        hexColor(overrides[role], fallback);
    final surface = get('surface', scheme.surface);
    final primary = ensureContrast(
      get(
        'primary',
        dark ? hexColor(pack.section('palette')['seedDark'], seedDark) : seed,
      ),
      surface,
      3,
    );
    final foreground = ensureContrast(
      get('onSurface', scheme.onSurface),
      surface,
      4.5,
    );
    scheme = scheme.copyWith(
      surface: surface,
      primary: primary,
      onSurface: foreground,
      onPrimary: ensureContrast(
        get(
          'onPrimary',
          dark ? oklch(.231, chroma * .39, seedHue) : Colors.white,
        ),
        primary,
        4.5,
      ),
      onSurfaceVariant: ensureContrast(
        get('onSurfaceVariant', scheme.onSurfaceVariant),
        surface,
        4.5,
      ),
      primaryContainer: seed == const Color(0xff4b67b4)
          ? scheme.primaryContainer
          : oklch(dark ? .361 : .93, chroma * (dark ? .51 : .26), seedHue),
      onPrimaryContainer: seed == const Color(0xff4b67b4)
          ? scheme.onPrimaryContainer
          : oklch(dark ? .909 : .33, chroma * (dark ? .24 : .7), seedHue),
      outline: ensureContrast(get('outline', scheme.outline), surface, 3),
    );
    final colors = <String, Color>{
      'surface': surface,
      'onSurface': foreground,
      'onSurfaceVariant': scheme.onSurfaceVariant,
      'primary': primary,
      'onPrimary': scheme.onPrimary,
      'outline': scheme.outline,
      'cardFill': get(
        'cardFill',
        dark ? const Color(0x0dffffff) : const Color(0x9effffff),
      ),
      'chromeFill': get(
        'chromeFill',
        dark
            ? neutral(0xff292e39).withValues(alpha: .72)
            : Colors.white.withValues(alpha: .70),
      ),
      'sheetFill': get(
        'sheetFill',
        dark
            ? neutral(0xff232832).withValues(alpha: .86)
            : low.withValues(alpha: .82),
      ),
      'hairline': get(
        'hairline',
        dark
            ? Colors.white.withValues(alpha: .07)
            : const Color(0xff0b152d).withValues(alpha: .06),
      ),
      'textTertiary': ensureContrast(
        get('textTertiary', scheme.onSurfaceVariant),
        surface,
        4.5,
      ),
      'link': ensureContrast(get('link', primary), surface, 4.5),
      'success': dark ? const Color(0xff80c99b) : const Color(0xff26613c),
      'warning': dark ? const Color(0xffedc16c) : const Color(0xff795500),
      'danger': scheme.error,
      'info': dark ? const Color(0xff98cafa) : const Color(0xff1b5f97),
      'userBubble': scheme.primaryContainer,
      'onUserBubble': scheme.onPrimaryContainer,
      'assistantBubble': scheme.surfaceContainerLow,
      'onAssistantBubble': foreground,
      'codeWellBg': dark ? const Color(0xff191b20) : const Color(0xffeef0f6),
      'codeWellFg': foreground,
      'codeWellHeader': scheme.surfaceContainerHighest,
      'inlineCodeBg': scheme.surfaceContainerHighest,
      'inlineCodeFg': foreground,
      'composerFill': scheme.surfaceContainer,
      'composerBorder': scheme.outline,
      'sendButton': primary,
      'onSendButton': scheme.onPrimary,
      'syntaxKeyword': dark ? const Color(0xffc5abed) : const Color(0xff704693),
      'syntaxString': dark ? const Color(0xffa6d5a2) : const Color(0xff356c36),
      'syntaxNumber': dark ? const Color(0xffecc18d) : const Color(0xff80521c),
      'syntaxComment': scheme.onSurfaceVariant,
      'syntaxFunction': primary,
      'syntaxType': primary,
      'backdropTop': neutral(dark ? 0xff1d222c : 0xffebf1fe),
      'backdropBottom': neutral(dark ? 0xff1b1c23 : 0xfff6f7fc),
      'glowPrimary':
          (seed == const Color(0xff4b67b4) && !dark
                  ? const Color(0xffabc3fc)
                  : oklch(
                      dark ? .52 : .819,
                      chroma * (dark ? .72 : .68),
                      seedHue,
                    ))
              .withValues(alpha: dark ? .28 : .42),
      'glowSecondary': const Color(
        0xffd5cbeb,
      ).withValues(alpha: dark ? .24 : .38),
      'patternInk': foreground,
    };
    for (final e in overrides.entries) {
      colors[e.key] = hexColor(e.value, colors[e.key] ?? foreground);
    }
    colors.addAll({
      'surface': surface,
      'onSurface': foreground,
      'primary': primary,
      'onPrimary': scheme.onPrimary,
      'outline': scheme.outline,
      'onSurfaceVariant': scheme.onSurfaceVariant,
    });
    for (final role in [
      'textTertiary',
      'link',
      'success',
      'warning',
      'danger',
      'info',
    ]) {
      colors[role] = ensureContrast(colors[role]!, surface, 4.5);
    }
    for (final (bg, fg) in [
      ('cardFill', 'onSurface'),
      ('userBubble', 'onUserBubble'),
      ('assistantBubble', 'onAssistantBubble'),
      ('codeWellBg', 'codeWellFg'),
      ('inlineCodeBg', 'inlineCodeFg'),
      ('sendButton', 'onSendButton'),
    ]) {
      colors[fg] = ensureContrast(
        colors[fg]!,
        Color.alphaBlend(colors[bg]!, surface),
        4.5,
      );
    }
    return AppPalette(
      scheme.copyWith(
        onSurface: colors['onSurface'],
        onPrimary: colors['onPrimary'],
      ),
      Map.unmodifiable(colors),
    );
  }
}
