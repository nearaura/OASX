import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../themes/theme_pack.dart';
import 'palette.dart';
import 'surfaces.dart';

class AppTheme {
  AppTheme({
    required this.pack,
    required Brightness brightness,
    required String preset,
    required double hue,
    SurfacePreset? surfaceOverride,
    Color? seedOverride,
    this.fonts = const {},
    this.assets = const {},
  }) : palette = AppPalette.resolve(
         brightness: brightness,
         pack: pack,
         preset: preset,
         hue: hue,
         seedOverride: seedOverride,
       ),
       surface = SurfaceStyle.resolve(pack, override: surfaceOverride);
  final ThemePack pack;
  final Map<String, String> fonts;
  final Map<String, Uint8List> assets;
  final AppPalette palette;
  final SurfaceStyle surface;

  ThemeData get material {
    final base = ThemeData(useMaterial3: true, colorScheme: palette.scheme);
    return base.copyWith(
      scaffoldBackgroundColor: Colors.transparent,
      textTheme: base.textTheme.apply(
        fontFamily: fonts[pack.section('typography')['uiFont']],
        bodyColor: palette['onSurface'],
        displayColor: palette['onSurface'],
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      navigationRailTheme: const NavigationRailThemeData(
        backgroundColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: palette['cardFill'].withValues(
          alpha: palette['cardFill'].a * surface.opacity,
        ),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: palette['hairline'],
            width: surface.borderWidth,
          ),
        ),
      ),
      drawerTheme: const DrawerThemeData(backgroundColor: Colors.transparent),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
    );
  }
}
