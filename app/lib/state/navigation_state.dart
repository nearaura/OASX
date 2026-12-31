import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/themes/page_transition_style.dart';

typedef ActiveDestination = ({
  String path,
  String menuId,
  String subMenuId,
  String title,
  String? instanceId,
  String? taskId,
});

typedef PageTarget = ({
  String rootPath,
  ActiveDestination? destination,
  bool isMenu,
  String? section,
});

enum PageChange { replace, push, back }

typedef PageRequest = ({
  String path,
  List<String> history,
  PageChange change,
  PageTransitionDirection direction,
  bool animate,
});

typedef NavigationState = ({
  String rootPath,
  List<String> history,
  String? returnPath,
  ActiveDestination? active,
  String? browsingGroupId,
  bool isMenuRoute,
  String? menuSection,
  PageRequest? request,
});

final navigationProvider = NotifierProvider<Navigation, NavigationState>(
  Navigation.new,
);

final selectedSubMenuIdProvider = Provider.family<String?, String>(
  (ref, menuId) => ref.watch(
    navigationProvider.select((state) {
      final active = state.active;
      return active?.menuId == menuId ? active?.subMenuId : null;
    }),
  ),
);

class Navigation extends Notifier<NavigationState> {
  PageTarget? Function(String)? resolve;

  @override
  NavigationState build() => (
    rootPath: '/gate',
    history: const [],
    returnPath: null,
    active: null,
    browsingGroupId: null,
    isMenuRoute: false,
    menuSection: null,
    request: null,
  );

  bool get inMainArea => state.rootPath == '/app';
  List<String> get history => state.history;

  bool open(
    String path, {
    PageChange change = PageChange.replace,
    PageTransitionDirection direction = PageTransitionDirection.down,
    bool animate = true,
    bool rememberReturn = false,
  }) {
    if (!path.startsWith('/') || path.startsWith('//')) return false;
    final uri = Uri.tryParse(path);
    if (uri == null || path.contains(r'\')) return false;
    if (uri.path == '/app' || uri.path == '/app/') {
      path = uri.replace(path: '/app/homeview').toString();
    }
    final target = resolve?.call(path);
    if (target == null) return false;
    final rootChanged = state.rootPath != target.rootPath;
    final history = rootChanged ? <String>[] : [...state.history];
    if (target.rootPath == '/app') {
      if (change == PageChange.replace) {
        if (!target.isMenu && state.isMenuRoute) {
          while (history.isNotEmpty && _isMenu(history.last)) {
            history.removeLast();
          }
        } else if (history.isNotEmpty && history.last != path) {
          history.removeLast();
        }
      }
      final targetPath = Uri.parse(path).path;
      final existing = history.lastIndexWhere(
        (entry) => Uri.parse(entry).path == targetPath,
      );
      if (existing == -1) {
        history.add(path);
      } else {
        history.replaceRange(existing, history.length, [path]);
      }
    }
    final unchanged =
        !rootChanged &&
        (history.isEmpty || history.last == state.history.lastOrNull) &&
        history.length == state.history.length;
    if (unchanged) {
      if (!target.isMenu) browse(null);
      return false;
    }
    final nextHistory = List<String>.unmodifiable(history);
    state = (
      rootPath: target.rootPath,
      history: nextHistory,
      returnPath: rememberReturn ? state.history.lastOrNull : null,
      active: target.destination ?? (target.isMenu ? state.active : null),
      browsingGroupId: target.section,
      isMenuRoute: target.isMenu,
      menuSection: target.section,
      request: (
        path: path,
        history: nextHistory,
        change: change,
        direction: direction,
        animate: animate,
      ),
    );
    return true;
  }

  bool back() {
    final history = state.history;
    final target =
        state.returnPath ??
        (history.length > 1 ? history[history.length - 2] : null);
    return target != null && open(target, change: PageChange.back);
  }

  static bool _isMenu(String path) {
    final location = Uri.parse(path).path;
    return location == '/app/menu' || location.startsWith('/app/menu/');
  }

  void browse(String? groupId) {
    if (state.browsingGroupId == groupId) return;
    state = (
      rootPath: state.rootPath,
      history: state.history,
      returnPath: state.returnPath,
      active: state.active,
      browsingGroupId: groupId,
      isMenuRoute: state.isMenuRoute,
      menuSection: state.menuSection,
      request: state.request,
    );
  }
}
