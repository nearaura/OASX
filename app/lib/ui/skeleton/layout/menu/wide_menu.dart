import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/skeleton/share_state.dart';
import 'package:oasx/ui/common/navigator/menu_view.dart';
import 'package:oasx/ui/skeleton/shell_navigation.dart';

class WideMenu extends ConsumerWidget {
  const WideMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(
      shareStateProvider.select((state) => state.selectedGroupId),
    );
    return Menu(
      selected: selected,
      compact: true,
      onSelect: ref.read(shellNavigationProvider).openMenuDefault,
    );
  }
}
