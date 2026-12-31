import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/ui/ui_state/common/menu_groups.dart';
import 'package:oasx/ui/ui_state/skeleton/layout_state.dart';

class AppBarState {
  const AppBarState({
    required this.title,
    required this.instanceId,
    required this.isMenuRoute,
    required this.showBackButton,
    required this.menusVisible,
    required this.showTopMenu,
  });

  final String title;
  final String? instanceId;
  final bool isMenuRoute;
  final bool showBackButton;
  final bool menusVisible;
  final bool showTopMenu;
}

final appBarStateProvider = Provider<AppBarState>((ref) {
  ref.watch(l10nRevisionProvider);
  final (isMenuRoute, menuSection, title, instanceId) = ref.watch(
    navigationProvider.select(
      (state) => (
        state.isMenuRoute,
        state.menuSection,
        state.active?.title,
        state.active?.instanceId,
      ),
    ),
  );
  return AppBarState(
    title: isMenuRoute
        ? menuGroupLabels()[menuSection] ?? 'menuLabel'.tr()
        : (title ?? 'menuHome').tr(),
    instanceId: instanceId,
    isMenuRoute: isMenuRoute,
    showBackButton: isMenuRoute && menuSection != null,
    menusVisible: ref.watch(wideMenusVisibleProvider),
    showTopMenu: ref.watch(wideMenuPlacementProvider) == WideMenuPlacement.top,
  );
});
