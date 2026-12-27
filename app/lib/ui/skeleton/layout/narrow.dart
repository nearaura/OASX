import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/skeleton/screen/narrow_screen_state.dart';
import 'package:oasx/state/skeleton/share_state.dart';
import 'package:oasx/ui/skeleton/layout/appbar/appbar.dart';
import 'package:oasx/ui/skeleton/layout/glass_capsule.dart';
import 'package:oasx/ui/skeleton/shell_navigation.dart';

class NarrowLayout extends ConsumerWidget {
  const NarrowLayout({super.key, required this.mainArea});

  final Widget mainArea;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(
      shareStateProvider.select(
        (state) => (state.isMenuRoute, state.menuSection),
      ),
      (previous, next) {
        if (previous == next) return;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) {
            ref.read(narrowScreenStateProvider.notifier).clearEmptyTab();
          }
        });
      },
    );
    final emptyTab = ref.watch(
      narrowScreenStateProvider.select((state) => state.emptyTab),
    );
    final isMenuRoute = ref.watch(
      shareStateProvider.select((state) => state.isMenuRoute),
    );
    final selectedIndex = emptyTab != null
        ? (emptyTab == NarrowEmptyTab.first ? 1 : 2)
        : (isMenuRoute ? 3 : 0);
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      appBar: const SkeletonAppBar(),
      body: mainArea.safeArea(),
      bottomNavigationBar: GlassTabBar.bottom(
        key: const ValueKey('narrow-navigation'),
        selectedIndex: selectedIndex,
        onTabSelected: (index) {
          final notifier = ref.read(narrowScreenStateProvider.notifier);
          final navigation = ref.read(shellNavigationProvider);
          if (index == 0) {
            notifier.clearEmptyTab();
            navigation.returnToMain(context);
          } else if (index == 1 || index == 2) {
            notifier.selectEmptyTab(
              index == 1 ? NarrowEmptyTab.first : NarrowEmptyTab.second,
            );
          } else {
            notifier.clearEmptyTab();
            navigation.openMenu(context);
          }
        },
        interactionBehavior: OasxGlassCapsule.interactionBehavior,
        iconSize: OasxGlassCapsule.iconSize,
        labelFontSize: OasxGlassCapsule.labelFontSize,
        iconLabelSpacing: OasxGlassCapsule.iconLabelSpacing,
        settings: OasxGlassCapsule.settings,
        tabs: [
          GlassTab(
            icon: const Icon(Icons.dashboard_outlined),
            label: 'navMainView'.tr(),
            semanticLabel: 'navMainView'.tr(),
            semanticsIdentifier: 'narrow-tab-main',
          ),
          const GlassTab(
            icon: SizedBox.shrink(),
            semanticsIdentifier: 'narrow-tab-empty-1',
          ),
          const GlassTab(
            icon: SizedBox.shrink(),
            semanticsIdentifier: 'narrow-tab-empty-2',
          ),
          GlassTab(
            icon: const Icon(Icons.menu),
            label: 'menuLabel'.tr(),
            semanticLabel: 'menuLabel'.tr(),
            semanticsIdentifier: 'narrow-tab-menu',
          ),
        ],
      ).padding(const EdgeInsets.fromLTRB(8, 0, 8, 8)),
    );
  }
}
