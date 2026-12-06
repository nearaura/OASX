import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef ActiveDestination = ({
  String path,
  String primaryMenuId,
  String secondaryMenuId,
  String title,
  String? instanceId,
  String? taskId,
});

typedef NavigationState = ({
  ActiveDestination? active,
  String? browsingGroupId,
});

final navigationProvider = NotifierProvider<Navigation, NavigationState>(
  Navigation.new,
);

class Navigation extends Notifier<NavigationState> {
  @override
  NavigationState build() => (active: null, browsingGroupId: null);

  void showDestination(ActiveDestination destination) {
    if (state.active == destination && state.browsingGroupId == null) return;
    state = (active: destination, browsingGroupId: null);
  }

  void browse(String? groupId) {
    if (state.browsingGroupId == groupId) return;
    state = (active: state.active, browsingGroupId: groupId);
  }
}
