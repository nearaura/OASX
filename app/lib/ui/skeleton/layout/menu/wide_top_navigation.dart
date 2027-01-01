import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/state/skeleton/share_state.dart';
import 'package:oasx/ui/common/navigator/menu_data.dart';
import 'package:oasx/ui/skeleton/layout/menu/top_glass_tab_strip.dart';
import 'package:oasx/ui/skeleton/shell_navigation.dart';

class WideTopNavigation extends ConsumerWidget {
  const WideTopNavigation({super.key, this.flushLeading = false});

  final bool flushLeading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menu = ref.watch(menuProvider);
    final selection = ref.watch(
      shareStateProvider.select((state) => state.selectedGroupId),
    );
    final ordered = [
      ...menu.where((item) => item.id == 'home'),
      ...menu.where((item) => item.id == 'settings'),
      ...menu.where((item) => item.id != 'home' && item.id != 'settings'),
    ];
    if (ordered.isEmpty) return const SizedBox.shrink();
    final index = ordered.indexWhere((item) => item.id == selection);
    return TopGlassTabStrip(
      flushLeading: flushLeading,
      selectedIndex: index < 0 ? 0 : index,
      onTabSelected: (index) =>
          ref.read(shellNavigationProvider).openMenuDefault(ordered[index].id),
      tabs: [
        for (final item in ordered)
          GlassTab(
            icon: Icon(item.icon),
            label: item.label,
            semanticLabel: item.label,
            semanticsIdentifier: 'wide-top-${item.id}',
          ),
      ],
    );
  }
}
