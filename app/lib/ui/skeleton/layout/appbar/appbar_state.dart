import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/skeleton/share_state.dart';
import 'package:oasx/ui/common/navigator/menu_data.dart';

class AppBarState {
  const AppBarState({required this.title});

  final String title;
}

// AppBar 的标题状态：按当前路由与共享导航状态派生，不包含 OASX 前缀与实例前缀。 见 docs/openspec/changes/style-sidebar-appbar/design.md
final appBarStateProvider = Provider<AppBarState>((ref) {
  ref.watch(l10nRevisionProvider);
  final share = ref.watch(shareStateProvider);
  if (share.isMenuRoute) {
    final section = share.menuSection;
    if (section == null) return AppBarState(title: 'menuLabel'.tr());
    final item = ref
        .watch(primaryMenuProvider)
        .where((item) => item.id == section)
        .firstOrNull;
    return AppBarState(title: item?.label ?? 'menuLabel'.tr());
  }
  return AppBarState(title: (share.active?.title ?? 'menuHome').tr());
});
