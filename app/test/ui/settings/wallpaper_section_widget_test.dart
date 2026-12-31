import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/appearance_state.dart';
import 'package:oasx/state/wallpaper/wallpaper_state.dart';
import 'package:oasx/ui/common/wallpaper/wallpaper_providers.dart';
import 'package:oasx/ui/settings/wallpaper_section.dart';
import 'package:oasx/ui/themes/app_theme.dart';
import 'package:oasx/ui/themes/wallpaper/wallpaper_render.dart';
import 'package:oasx/wallpaper/custom_wallpaper.dart';
import 'package:oasx/wallpaper/wallpaper_import.dart';

void main() {
  testWidgets('card fill slider only saves after release', (tester) async {
    final container = ProviderContainer(
      overrides: [
        appearanceProvider.overrideWith(
          () => _RecordingAppearance(
            const AppearanceSettings(cardFillLight: 0.4, loaded: true),
          ),
        ),
        customWallpaperProvider.overrideWith(_FixedWallpaper.new),
        wallpaperRendererProvider.overrideWithValue(_NullWallpaperRenderer()),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: buildLightTheme(cardFill: 0.4),
          home: const Scaffold(
            body: SingleChildScrollView(child: WallpaperSection()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final appearance =
        container.read(appearanceProvider.notifier) as _RecordingAppearance;
    final tile = find.byKey(const ValueKey('card-fill'));
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();

    final slider = find.descendant(of: tile, matching: find.byType(Slider));
    expect(slider, findsOneWidget);

    final gesture = await tester.startGesture(tester.getCenter(slider));
    await gesture.moveBy(const Offset(80, 0));
    await tester.pump();
    expect(appearance.saved, isEmpty);
    expect(container.read(appearanceProvider).cardFillLight, 0.4);

    await gesture.up();
    await tester.pump();
    expect(appearance.saved, hasLength(1));
    expect(appearance.saved.single.$1, Brightness.light);
    expect(container.read(appearanceProvider).cardFillLight, isNot(0.4));
  });

  testWidgets('首次点自定义选用随包默认图，不打开文件选择器', (tester) async {
    late _DefaultWallpaperController controller;
    final container = ProviderContainer(
      overrides: [
        appearanceProvider.overrideWith(
          () => _RecordingAppearance(const AppearanceSettings(loaded: true)),
        ),
        customWallpaperProvider.overrideWith(() {
          controller = _DefaultWallpaperController();
          return controller;
        }),
        wallpaperRendererProvider.overrideWithValue(_NullWallpaperRenderer()),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: buildLightTheme(),
          home: const Scaffold(
            body: SingleChildScrollView(child: WallpaperSection()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('wallpaper-custom')));
    await tester.pumpAndSettle();

    expect(controller.usedDefault, 1);
    expect(controller.chooseCalls, 0);
  });
}

class _DefaultWallpaperController extends CustomWallpaperController {
  // ignore: riverpod_lint/avoid_public_notifier_properties
  var usedDefault = 0;
  // ignore: riverpod_lint/avoid_public_notifier_properties
  var chooseCalls = 0;

  @override
  Future<CustomWallpaper?> build() async => null;

  @override
  Future<WallpaperImportProblem?> useDefault() async {
    usedDefault++;
    return null;
  }

  @override
  Future<WallpaperImportProblem?> choose() async {
    chooseCalls++;
    return null;
  }
}

class _RecordingAppearance extends AppearanceController {
  _RecordingAppearance(this.initial);

  final AppearanceSettings initial;
  final saved = <(Brightness, double)>[];

  @override
  AppearanceSettings build() => initial;

  @override
  Future<void> setCardFill(Brightness brightness, double opacity) {
    saved.add((brightness, opacity));
    return super.setCardFill(brightness, opacity);
  }
}

class _FixedWallpaper extends CustomWallpaperController {
  @override
  Future<CustomWallpaper?> build() async => const CustomWallpaper(
    path: 'wallpaper/test.png',
    width: 1200,
    height: 800,
  );
}

class _NullWallpaperRenderer extends WallpaperRenderer {
  _NullWallpaperRenderer()
    : super((path) async => throw StateError('test renderer does not read'));

  @override
  Future<ui.Image?> bake(
    CustomWallpaper wallpaper,
    WallpaperFrame frame, {
    double? density,
  }) async => null;
}
