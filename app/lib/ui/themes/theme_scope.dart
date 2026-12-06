import 'package:flutter/material.dart';
import 'package:mix/mix.dart';
import 'app_theme.dart';
import 'tokens.dart';

class AppThemeScope extends InheritedWidget {
  const AppThemeScope({super.key, required this.theme, required super.child});
  final AppTheme theme;
  static AppTheme of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppThemeScope>()!.theme;
  @override
  bool updateShouldNotify(AppThemeScope oldWidget) => theme != oldWidget.theme;
}

class ThemeScope extends StatelessWidget {
  const ThemeScope({super.key, required this.theme, required this.child});
  final AppTheme theme;
  final Widget child;
  @override
  Widget build(BuildContext context) => AppThemeScope(
    theme: theme,
    child: MixScope(
      colors: {
        for (final e in AppTokens.colors.entries) e.value: theme.palette[e.key],
        AppTokens.surface: theme.palette['surface'],
        AppTokens.text: theme.palette['onSurface'],
        AppTokens.secondaryText: theme.palette['onSurfaceVariant'],
        AppTokens.primary: theme.palette['primary'],
        AppTokens.card: theme.palette['cardFill'].withValues(
          alpha: theme.palette['cardFill'].a * theme.surface.opacity,
        ),
        AppTokens.border: theme.palette['hairline'],
      },
      doubles: {AppTokens.borderWidth: theme.surface.borderWidth},
      boxShadows: {
        AppTokens.shadows: [
          BoxShadow(
            color: Colors.black.withValues(alpha: theme.surface.shadowOpacity),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      },
      spaces: {AppTokens.contentPadding: 8},
      radii: {
        AppTokens.cardRadius: const Radius.circular(12),
        AppTokens.chatRadius: Radius.circular(
          (theme.pack.section('shapes')['bubbleRadius'] as num?)?.toDouble() ??
              16,
        ),
      },
      textStyles: {
        AppTokens.reading: Theme.of(context).textTheme.bodyMedium!.copyWith(
          height:
              (theme.pack.section('typography')['readingLineHeight'] as num?)
                  ?.toDouble() ??
              1.55,
          fontFamily:
              theme.fonts[theme.pack.section('typography')['readingFont']],
        ),
        AppTokens.code: Theme.of(context).textTheme.bodyMedium!.copyWith(
          fontFamily:
              theme.fonts[theme.pack.section('typography')['codeFont']] ??
              'monospace',
        ),
        AppTokens.title: Theme.of(context).textTheme.titleMedium!,
        AppTokens.body: Theme.of(context).textTheme.bodyMedium!,
      },
      child: child,
    ),
  );
}
