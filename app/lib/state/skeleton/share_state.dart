import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/navigation_state.dart';

class ShareState {
  const ShareState({
    this.active,
    this.selectedGroupId = 'home',
    this.returnPath = '/app/homeview',
    this.isMenuRoute = false,
    this.menuSection,
  });

  final ActiveDestination? active;
  final String selectedGroupId;
  final String returnPath;
  final bool isMenuRoute;
  final String? menuSection;

  String? get selectedSubMenuId =>
      active?.menuId == selectedGroupId ? active?.subMenuId : null;

  String? get instanceId => active?.instanceId;
}

final shareStateProvider = Provider<ShareState>((ref) {
  final navigation = ref.watch(navigationProvider);
  final active = navigation.active;
  return ShareState(
    active: active,
    selectedGroupId: navigation.browsingGroupId ?? active?.menuId ?? 'home',
    returnPath: active?.path ?? '/app/homeview',
    isMenuRoute: navigation.isMenuRoute,
    menuSection: navigation.menuSection,
  );
});
