import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/appearance_state.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/ui/common/surfaces/theme_background.dart';
import 'package:oasx/ui/skeleton/l10n_gate.dart';
import 'package:oasx/ui/skeleton/root_gate.dart';
import 'package:oasx/ui/skeleton/router/app_router.dart';
import 'package:oasx/ui/skeleton/router/app_router.gr.dart';
import 'package:oasx/ui/skeleton/storage_gate.dart';
import 'package:oasx/ui/themes/app_theme.dart';
import 'package:oasx/ui/themes/legacy_theme.dart';
import 'package:oasx/ui/themes/motion.dart';
import 'package:oasx/ui/themes/theme_reveal.dart';

class OasxApp extends ConsumerWidget {
  const OasxApp({super.key, this.initialScreen});

  final EntryScreen? initialScreen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final accent = ref.watch(accentProvider);
    final pack = ref.watch(activeThemePackProvider);
    final fonts = ref.watch(activeThemeFontsProvider);
    final mode = ref.watch(settingsProvider).themeMode;
    final reduced = AppMotion.reduced(context);
    final light = buildLightTheme(
      accent: accent,
      themePack: pack,
      loadedFonts: fonts,
      instantPages: reduced,
      fluid: !reduced,
    );
    final dark = buildDarkTheme(
      accent: accent,
      themePack: pack,
      loadedFonts: fonts,
      instantPages: reduced,
      fluid: !reduced,
    );
    return MaterialApp.router(
      title: 'OASX',
      debugShowCheckedModeBanner: false,
      theme: light,
      darkTheme: dark,
      themeMode: mode,
      themeAnimationStyle: reduced || ThemeRevealHost.active
          ? const AnimationStyle(duration: Duration.zero)
          : const AnimationStyle(
              duration: AppMotion.standard,
              curve: AppMotion.std,
            ),
      builder: (context, child) {
        return Theme(
          data: legacyPageTheme(Theme.of(context)),
          child: AppMotionScope(
            fluid: !reduced,
            child: ThemeRevealHost(
              child: ThemeBackground(
                child: StorageGate(child: L10nGate(child: child!)),
              ),
            ),
          ),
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
