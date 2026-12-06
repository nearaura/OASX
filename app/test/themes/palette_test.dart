import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/themes/theme_pack.dart';
import 'package:oasx/themes/builtin_themes.dart';
import 'package:oasx/ui/themes/palette.dart';

void main() {
  test('默认雾蓝与 dsh-go 的明暗基色及表面一致', () {
    for (final pack in [
      ThemePack.parse({'schema': 1, 'id': 'accent', 'name': '预设'}),
      builtInThemes['default']!,
    ]) {
      final light = AppPalette.resolve(
        brightness: Brightness.light,
        pack: pack,
        preset: 'mist',
        hue: 267,
      );
      expect(light.scheme.primary, const Color(0xff4b67b4));
      expect(light.scheme.surface, const Color(0xfff0f4fd));
      expect(light.scheme.primaryContainer, const Color(0xffdee8ff));
      expect(light['backdropTop'], const Color(0xffebf1fe));
      expect(light['backdropBottom'], const Color(0xfff6f7fc));
      expect(
        light['glowPrimary'].withValues(alpha: 1),
        const Color(0xffabc3fc),
      );
      expect(light['cardFill'].a, closeTo(.62, .005));
      final dark = AppPalette.resolve(
        brightness: Brightness.dark,
        pack: pack,
        preset: 'mist',
        hue: 267,
      );
      expect(dark.scheme.primary, const Color(0xff97b1f0));
      expect(dark.scheme.surface, const Color(0xff1c1f28));
    }
  });

  test('明暗预设、色相与极端输入均满足语义色对比度', () {
    for (final brightness in Brightness.values) {
      for (final preset in [...accentPresets.keys, 'custom']) {
        for (double hue = 0; hue < 360; hue += 30) {
          for (final seed in [
            '#FFFFFF',
            '#000000',
            '#777777',
            '#FF0000',
            '#00FF00',
            '#0000FF',
          ]) {
            final pack = ThemePack.parse({
              'schema': 1,
              'id': 'contrast',
              'name': '对比',
              'palette': {'seed': seed},
            });
            final p = AppPalette.resolve(
              brightness: brightness,
              pack: pack,
              preset: preset,
              hue: hue,
            );
            expect(
              contrast(p['onSurface'], p['surface']),
              greaterThanOrEqualTo(4.5),
            );
            expect(
              contrast(p['primary'], p['surface']),
              greaterThanOrEqualTo(3),
            );
            expect(
              contrast(p['onPrimary'], p['primary']),
              greaterThanOrEqualTo(4.5),
            );
            for (final role in [
              'success',
              'warning',
              'danger',
              'info',
              'textTertiary',
              'link',
            ]) {
              expect(
                contrast(p[role], p['surface']),
                greaterThanOrEqualTo(4.5),
              );
            }
          }
        }
      }
    }
  });
  test('透明卡片按合成底色校验文字', () {
    final p = AppPalette.resolve(
      brightness: Brightness.light,
      pack: ThemePack.parse({
        'schema': 1,
        'id': 'transparent',
        'name': '透明',
        'palette': {
          'light': {'cardFill': '#88FFFFFF', 'onSurface': '#EEEEEE'},
        },
      }),
      preset: 'plum',
      hue: 300,
    );
    expect(
      contrast(p['onSurface'], Color.alphaBlend(p['cardFill'], p['surface'])),
      greaterThanOrEqualTo(4.5),
    );
  });
  test('六套内置主题明暗配色都可解析', () {
    for (final pack in builtInThemes.values) {
      for (final b in Brightness.values) {
        expect(
          AppPalette.resolve(
            brightness: b,
            pack: pack,
            preset: 'plum',
            hue: 300,
          ).colors,
          isNotEmpty,
        );
      }
    }
  });
}
