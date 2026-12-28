import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/state/skeleton/screen/wide_screen_state.dart';
import 'package:oasx/state/skeleton/share_state.dart';
import 'package:oasx/ui/common/navigator/menu_view.dart';
import 'package:oasx/ui/skeleton/layout/menu/wide_top_navigation.dart';
import 'package:oasx/ui/skeleton/shell_navigation.dart';

class WideMenu extends ConsumerWidget {
  const WideMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final placement = ref.watch(
      wideScreenStateProvider.select((state) => state.placement),
    );
    if (placement == WideMenuPlacement.top) return const WideTopNavigation();
    final selected = ref.watch(
      shareStateProvider.select((state) => state.selectedGroupId),
    );
    return PrimaryMenu(
      selected: selected,
      compact: true,
      onSelect: ref.read(shellNavigationProvider).browse,
    );
  }
}
