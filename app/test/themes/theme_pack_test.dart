import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:oasx/state/appearance_state.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/themes/appearance_preferences.dart';
import 'package:oasx/themes/theme_pack_validator.dart';
import 'package:oasx/ui/themes/legacy_theme.dart';
import 'package:oasx/ui/themes/platform_fonts.dart';
import 'package:oasx/ui/themes/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../store/support/storage_test_support.dart';

Uint8List workshopPng(int width, int height) => Uint8List.fromList(
  image.encodePng(image.Image(width: width, height: height)),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  Map<String, Object?> seamManifest([
    Map<String, Object?> overrides = const {},
  ]) => {'schema': 1, 'id': 'seams', 'name': 'Seams', ...overrides};
  test('card fill override changes only card fill opacity', () {
    final base = buildLightTheme().extension<OasxSurfaces>()!;
    final light = buildLightTheme(cardFill: 0.3);
    final dark = buildDarkTheme(cardFill: 0.3);
    final lightSurfaces = light.extension<OasxSurfaces>()!;
    final darkSurfaces = dark.extension<OasxSurfaces>()!;
    expect(lightSurfaces.card.fill.a, closeTo(0.3, 1e-9));
    expect(darkSurfaces.card.fill.a, closeTo(0.3, 1e-9));
    expect(lightSurfaces.card.fill.r, base.card.fill.r);
    expect(lightSurfaces.card.fill.g, base.card.fill.g);
    expect(lightSurfaces.card.fill.b, base.card.fill.b);
    expect(lightSurfaces.card.hairline, base.card.hairline);
    expect(light.cardTheme.color, lightSurfaces.card.fill);
  });

  test('submenu fill override stays separate from normal card fill', () {
    final base = buildLightTheme().extension<OasxSurfaces>()!;
    final themed = buildLightTheme(cardFill: 0.25, submenuFill: 0.4);
    final surfaces = themed.extension<OasxSurfaces>()!;
    expect(surfaces.card.fill.a, closeTo(0.25, 1e-9));
    expect(surfaces.submenu.fill.a, closeTo(0.4, 1e-9));
    expect(surfaces.submenu.fill.r, base.submenu.fill.r);
    expect(surfaces.submenu.fill.g, base.submenu.fill.g);
    expect(surfaces.submenu.fill.b, base.submenu.fill.b);
  });

  test('submenu fill defaults to 35 percent in light and dark themes', () {
    final light = buildLightTheme().extension<OasxSurfaces>()!;
    final dark = buildDarkTheme().extension<OasxSurfaces>()!;
    expect(light.submenu.fill.a, closeTo(0.35, 1e-9));
    expect(dark.submenu.fill.a, closeTo(0.35, 1e-9));
  });

  test(
    'submenu selected foreground is distinct and readable by brightness',
    () {
      for (final theme in [buildLightTheme(), buildDarkTheme()]) {
        final selected = theme
            .extension<OasxSurfaces>()!
            .accent
            .submenuSelectionColor(theme.brightness);
        expect(selected, isNot(theme.colorScheme.primary));
        expect(
          contrastRatio(selected, theme.colorScheme.surface),
          greaterThan(4.5),
        );
      }
    },
  );

  test('theme pack card opacity does not change submenu fill', () {
    const basePack = ThemePack(
      id: 'submenu-paper-base',
      name: 'Submenu paper base',
      surfaces: ThemeSurfaceSpec(preset: ThemeSurfacePreset.paper),
    );
    const tunedPack = ThemePack(
      id: 'submenu-paper-tuned',
      name: 'Submenu paper tuned',
      surfaces: ThemeSurfaceSpec(
        preset: ThemeSurfacePreset.paper,
        cardOpacity: 0.38,
        hairlineWidth: 1,
      ),
    );
    final base = buildLightTheme(themePack: basePack)
        .extension<OasxSurfaces>()!;
    final surfaces = buildLightTheme(themePack: tunedPack)
        .extension<OasxSurfaces>()!;
    expect(surfaces.card.fill.a, closeTo(0.38, 1e-9));
    expect(surfaces.submenu.fill.a, closeTo(base.submenu.fill.a, 1e-9));
    expect(surfaces.submenu.hairline, surfaces.card.hairline);
    expect(surfaces.submenu.hairlineWidth, 1);
    expect(surfaces.submenu.rim, Colors.transparent);
    expect(surfaces.submenu.shadows, isEmpty);
  });

  test('submenu override is independent in both brightness modes', () {
    final light = buildLightTheme(
      cardFill: 0.2,
      submenuFill: 0.44,
    ).extension<OasxSurfaces>()!;
    final dark = buildDarkTheme(
      cardFill: 0.7,
      submenuFill: 0.18,
    ).extension<OasxSurfaces>()!;
    expect(light.card.fill.a, closeTo(0.2, 1e-9));
    expect(light.submenu.fill.a, closeTo(0.44, 1e-9));
    expect(dark.card.fill.a, closeTo(0.7, 1e-9));
    expect(dark.submenu.fill.a, closeTo(0.18, 1e-9));
  });

  test('cards default to the 12 radius baseline', () {
    for (final theme in [buildLightTheme(), buildDarkTheme()]) {
      final shape = theme.cardTheme.shape as RoundedSuperellipseBorder;
      expect(shape.borderRadius, AppShape.radiusCard);
    }
    final themed = buildLightTheme(
      themePack: const ThemePack(
        id: 'default-card-radius',
        name: 'Default card radius',
      ),
    );
    final shape = themed.cardTheme.shape as RoundedSuperellipseBorder;
    expect(shape.borderRadius, AppShape.radiusCard);
  });

  test('theme pack cardRadius overrides the card shape', () {
    final themed = buildLightTheme(
      themePack: const ThemePack(
        id: 'card-radius-18',
        name: 'Card radius 18',
        shapes: ThemeShapeSpec(cardRadius: 18),
      ),
    );
    final shape = themed.cardTheme.shape as RoundedSuperellipseBorder;
    expect(shape.borderRadius, const BorderRadius.all(Radius.circular(18)));
  });

  test('drawer right corners use the 12 radius baseline', () {
    for (final theme in [buildLightTheme(), buildDarkTheme()]) {
      final shape = theme.drawerTheme.shape as SquircleBorder;
      expect(
        shape.borderRadius,
        const BorderRadius.only(
          topRight: Radius.circular(AppShape.cardRadius),
          bottomRight: Radius.circular(AppShape.cardRadius),
        ),
      );
    }
  });

  test('dialogs and bottom sheets default to the 12 radius baseline', () {
    for (final theme in [buildLightTheme(), buildDarkTheme()]) {
      final dialog = theme.dialogTheme.shape as RoundedSuperellipseBorder;
      expect(dialog.borderRadius, AppShape.radiusCard);
      final sheet = theme.bottomSheetTheme.shape as RoundedSuperellipseBorder;
      expect(
        sheet.borderRadius,
        const BorderRadius.vertical(top: Radius.circular(AppShape.cardRadius)),
      );
    }
  });
}
