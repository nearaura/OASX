import 'package:flutter/material.dart';

import 'package:oasx/ui/themes/theme_style.dart';

// docs/openspec/changes/theme/legacy-baseline.md：旧业务页消费约束。
ThemeData legacyPageTheme(ThemeData theme) {
  final text = Typography.material2021(platform: theme.platform);
  final baseText =
      (theme.brightness == Brightness.dark ? text.white : text.black).apply(
        fontFamily: 'LatoLato',
        bodyColor: theme.colorScheme.onSurface,
        displayColor: theme.colorScheme.onSurface,
      );
  final style = theme.extension<OasxThemeStyle>()!;
  return theme.copyWith(
    textTheme: applyThemePackTypography(
      baseText,
      style.pack,
      style.loadedFonts,
    ),
    scaffoldBackgroundColor: Colors.transparent,
    iconTheme: IconThemeData(
      color: theme.colorScheme.onSurfaceVariant,
      size: 24,
    ),
    cardTheme: theme.cardTheme.copyWith(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    navigationRailTheme: theme.navigationRailTheme.copyWith(
      backgroundColor: Colors.transparent,
    ),
  );
}
