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
  bool isMenuRoute,
  String? menuSection,
  String? requestedPath,
});

final navigationProvider = NotifierProvider<Navigation, NavigationState>(
  Navigation.new,
);

class Navigation extends Notifier<NavigationState> {
  @override
  NavigationState build() => (
    active: null,
    browsingGroupId: null,
    isMenuRoute: false,
    menuSection: null,
    requestedPath: null,
  );

  void requestDestination(ActiveDestination destination) =>
      _setDestination(destination, requestedPath: destination.path);

  void showDestination(ActiveDestination destination) =>
      _setDestination(destination);

  void _setDestination(ActiveDestination destination, {String? requestedPath}) {
    if (state.active == destination &&
        state.browsingGroupId == null &&
        !state.isMenuRoute &&
        state.menuSection == null) {
      return;
    }
    state = (
      active: destination,
      browsingGroupId: null,
      isMenuRoute: false,
      menuSection: null,
      requestedPath: requestedPath,
    );
  }

  void browse(String? groupId) {
    if (state.browsingGroupId == groupId) return;
    state = (
      active: state.active,
      browsingGroupId: groupId,
      isMenuRoute: state.isMenuRoute,
      menuSection: state.menuSection,
      requestedPath: state.requestedPath,
    );
  }

  void openMenuRoute(String? section) {
    if (state.isMenuRoute &&
        state.menuSection == section &&
        state.browsingGroupId == section) {
      return;
    }
    state = (
      active: state.active,
      browsingGroupId: section,
      isMenuRoute: true,
      menuSection: section,
      requestedPath: null,
    );
  }
}
