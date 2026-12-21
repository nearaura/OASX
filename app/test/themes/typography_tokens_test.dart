import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/themes/app_theme.dart';
import 'package:oasx/ui/themes/platform_fonts.dart';
import 'package:oasx/ui/themes/typography.dart';

void main() {
  final allowedSizes = <double>{11.0, 12.0, 14.0, 16.0, 20.0, 24.0, 28.0, 36.0};
  final allowedWeights = {FontWeight.w400, FontWeight.w700};

  List<(String, TextStyle?)> themeRoles(TextTheme t) => [
    ('displayLarge', t.displayLarge),
    ('displayMedium', t.displayMedium),
    ('displaySmall', t.displaySmall),
    ('headlineLarge', t.headlineLarge),
    ('headlineMedium', t.headlineMedium),
    ('headlineSmall', t.headlineSmall),
    ('titleLarge', t.titleLarge),
    ('titleMedium', t.titleMedium),
    ('titleSmall', t.titleSmall),
    ('bodyLarge', t.bodyLarge),
    ('bodyMedium', t.bodyMedium),
    ('bodySmall', t.bodySmall),
    ('labelLarge', t.labelLarge),
    ('labelMedium', t.labelMedium),
    ('labelSmall', t.labelSmall),
  ];

  test('typography tokens are the approved 11/12/14/16/20/24/28/36 scale', () {
    expect(AppType.fontSizes, {11.0, 12.0, 14.0, 16.0, 20.0, 24.0, 28.0, 36.0});
    expect(AppType.weights, {FontWeight.w400, FontWeight.w700});
    expect(AppType.fontSizeCaption, 11);
    expect(AppType.fontSizeSmall, 12);
    expect(AppType.fontSizeBody, 14);
    expect(AppType.fontSizeTitle, 16);
    expect(AppType.fontSizeHeadline, 20);
    expect(AppType.fontSizePageTitle, 24);
    expect(AppType.fontSizeHero, 28);
    expect(AppType.fontSizeDisplay, 36);
  });

  test('AppType.textTheme only uses approved tiers and old baseline roles', () {
    const theme = AppType.textTheme;
    for (final (name, style) in themeRoles(theme)) {
      expect(style, isNotNull, reason: name);
      expect(
        allowedSizes,
        contains(style!.fontSize),
        reason: '$name.fontSize=${style.fontSize}',
      );
      expect(
        allowedWeights,
        contains(style.fontWeight),
        reason: '$name.fontWeight=${style.fontWeight}',
      );
    }

    expect(theme.displayLarge!.fontSize, 36);
    expect(theme.displayMedium!.fontSize, 28);
    expect(theme.displaySmall!.fontSize, 28);
    expect(theme.headlineLarge!.fontSize, 28);
    expect(theme.headlineMedium!.fontSize, 24);
    expect(theme.headlineSmall!.fontSize, 20);
    expect(theme.titleLarge!.fontSize, 20);
    expect(theme.titleMedium!.fontSize, 16);
    expect(theme.bodyLarge!.fontSize, 16);
    expect(theme.titleSmall!.fontSize, 14);
    expect(theme.bodyMedium!.fontSize, 14);
    expect(theme.labelLarge!.fontSize, 14);
    expect(theme.bodySmall!.fontSize, 12);
    expect(theme.labelMedium!.fontSize, 12);
    expect(theme.labelSmall!.fontSize, 11);

    expect(theme.displayLarge!.height, 1.22);
    expect(theme.headlineLarge!.height, 1.29);
    expect(theme.headlineMedium!.height, 1.33);
    expect(theme.headlineSmall!.height, 1.35);
    expect(theme.titleMedium!.height, 1.5);
    expect(theme.bodyLarge!.height, 1.5);
    expect(theme.titleSmall!.height, 1.43);
    expect(theme.bodyMedium!.height, 1.43);
    expect(theme.bodySmall!.height, 1.33);
    expect(theme.labelMedium!.height, 1.33);
    expect(theme.labelSmall!.height, 1.45);
  });

  test('ui family is Lato on every platform with cjk fallback preserved', () {
    for (final platform in TargetPlatform.values) {
      final fonts = AppPlatformFonts.of(platform);
      expect(fonts.uiFamily, 'Lato', reason: '$platform');
      expect(fonts.cjkFallback, isNotEmpty, reason: '$platform');
    }
    expect(AppPlatformFonts.web.uiFamily, 'Lato');
    for (final theme in [buildLightTheme(), buildDarkTheme()]) {
      expect(theme.textTheme.bodyMedium!.fontFamily, 'Lato');
      expect(theme.textTheme.titleMedium!.fontFamily, 'Lato');
    }
  });

  test('theme component text styles inherit token sizes and weights', () {
    for (final (mode, theme) in [
      ('light', buildLightTheme()),
      ('dark', buildDarkTheme()),
    ]) {
      final styles = <String, TextStyle?>{
        'appBar.title': theme.appBarTheme.titleTextStyle,
        'filledButton': theme.filledButtonTheme.style?.textStyle?.resolve({}),
        'elevatedButton': theme.elevatedButtonTheme.style?.textStyle?.resolve(
          {},
        ),
        'outlinedButton': theme.outlinedButtonTheme.style?.textStyle?.resolve(
          {},
        ),
        'textButton': theme.textButtonTheme.style?.textStyle?.resolve({}),
        'dialog.title': theme.dialogTheme.titleTextStyle,
        'dialog.content': theme.dialogTheme.contentTextStyle,
        'snackBar.content': theme.snackBarTheme.contentTextStyle,
        'tooltip': theme.tooltipTheme.textStyle,
        'badge': theme.badgeTheme.textStyle,
        'chip.label': theme.chipTheme.labelStyle,
        'listTile.title': theme.listTileTheme.titleTextStyle,
        'listTile.subtitle': theme.listTileTheme.subtitleTextStyle,
        'searchBar.hint': theme.searchBarTheme.hintStyle?.resolve({}),
        'tabBar.label': theme.tabBarTheme.labelStyle,
        'popupMenu': theme.popupMenuTheme.textStyle,
      };
      for (final entry in styles.entries) {
        final style = entry.value;
        if (style == null) continue;
        expect(
          allowedSizes,
          contains(style.fontSize),
          reason: '$mode ${entry.key}.fontSize=${style.fontSize}',
        );
        if (style.fontWeight != null) {
          expect(
            allowedWeights,
            contains(style.fontWeight),
            reason: '$mode ${entry.key}.fontWeight=${style.fontWeight}',
          );
        }
      }

      expect(theme.appBarTheme.titleTextStyle!.fontSize, 16, reason: mode);
      expect(
        theme.filledButtonTheme.style!.textStyle!.resolve({})!.fontSize,
        14,
        reason: mode,
      );
      expect(
        theme.elevatedButtonTheme.style!.textStyle!.resolve({})!.fontSize,
        14,
        reason: mode,
      );
      expect(
        theme.outlinedButtonTheme.style!.textStyle!.resolve({})!.fontSize,
        14,
        reason: mode,
      );
      expect(theme.dialogTheme.titleTextStyle!.fontSize, 20, reason: mode);
    }
  });
}
