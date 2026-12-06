import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'state/appearance_state.dart';
import 'ui/themes/app_theme.dart';
import 'ui/themes/theme_scope.dart';
import 'ui/common/surfaces/theme_background.dart';
import 'ui/skeleton/root_gate.dart';
import 'ui/skeleton/router/app_router.dart';
import 'ui/skeleton/router/app_router.gr.dart';

class OasxApp extends ConsumerWidget {
  const OasxApp({super.key, this.initialScreen});

  final EntryScreen? initialScreen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final wallpaper = ref.watch(wallpaperColorProvider).value;
    final appearance =
        ref.watch(appearanceProvider).value ?? const AppearanceSettings();
    AppTheme resolve(Brightness brightness) => AppTheme(
      pack: appearance.pack,
      seedOverride: appearance.preset == 'wallpaper' ? wallpaper : null,
      fonts: appearance.fonts,
      assets: appearance.installed?.assets ?? const {},
      brightness: brightness,
      preset: appearance.preset,
      hue: appearance.hue,
      surfaceOverride: appearance.themeId == null ? appearance.material : null,
    );
    final light = resolve(Brightness.light);
    final dark = resolve(Brightness.dark);
    return MaterialApp.router(
      title: 'OASX',
      debugShowCheckedModeBanner: false,
      theme: light.material,
      darkTheme: dark.material,
      themeMode: appearance.mode == 'light'
          ? ThemeMode.light
          : appearance.mode == 'dark'
          ? ThemeMode.dark
          : ThemeMode.system,
      themeAnimationDuration:
          MediaQuery.maybeOf(context)?.disableAnimations == true
          ? Duration.zero
          : const Duration(milliseconds: 200),
      builder: (context, child) {
        final current = Theme.of(context).brightness == Brightness.dark
            ? dark
            : light;
        return ThemeScope(
          theme: current,
          child: ThemeBackground(child: child!),
        );
      },
      routerConfig: router.config(
        rebuildStackOnDeepLink: true,
        deepLinkBuilder: (link) {
          if (link.path != '/') return link;
          return switch (RootGate.resolve(initialScreen)) {
            EntryScreen.main => link,
            EntryScreen.setup => DeepLink.single(SetupRoute()),
            EntryScreen.login => DeepLink.single(const LoginRoute()),
          };
        },
      ),
    );
  }
}
