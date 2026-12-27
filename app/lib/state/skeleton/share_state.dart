import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/navigation_state.dart';

class ShareState {
  const ShareState({
    this.active,
    this.selectedGroupId = 'home',
    this.returnPath = '/homeview',
    this.isMenuRoute = false,
    this.menuSection,
  });

  final ActiveDestination? active;
  final String selectedGroupId;
  final String returnPath;
  final bool isMenuRoute;
  final String? menuSection;

  String? get selectedSecondaryId =>
      active?.primaryMenuId == selectedGroupId ? active?.secondaryMenuId : null;

  String? get instanceId => active?.instanceId;
}

final shareStateProvider = Provider<ShareState>((ref) {
  final navigation = ref.watch(navigationProvider);
  final active = navigation.active;
  return ShareState(
    active: active,
    selectedGroupId:
        navigation.browsingGroupId ?? active?.primaryMenuId ?? 'home',
    returnPath: active?.path ?? '/homeview',
    isMenuRoute: navigation.isMenuRoute,
    menuSection: navigation.menuSection,
  );
});
