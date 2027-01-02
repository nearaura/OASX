import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/instance_state.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/ui/args/args_fixture_view.dart';
import 'package:oasx/ui/args/args_legacy_fixture_view.dart';
import 'package:oasx/ui/args/tasks/args_view.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/connection/login_page.dart';
import 'package:oasx/ui/home/component_gallery/component_basics_view.dart';
import 'package:oasx/ui/home/component_gallery/component_feedback_view.dart';
import 'package:oasx/ui/home/component_gallery/component_layout_view.dart';
import 'package:oasx/ui/home/component_gallery/component_motion_view.dart';
import 'package:oasx/ui/home/component_gallery/component_risk_view.dart';
import 'package:oasx/ui/home/component_gallery/component_rows_view.dart';
import 'package:oasx/ui/home/home_view.dart';
import 'package:oasx/ui/home/notification_test_view.dart';
import 'package:oasx/ui/home/route_tree_view.dart';
import 'package:oasx/ui/home/tool_view.dart';
import 'package:oasx/ui/notifications/notifications_view.dart';
import 'package:oasx/ui/onboarding/onboarding_page.dart';
import 'package:oasx/ui/overview/overview_view.dart';
import 'package:oasx/ui/settings/about_view.dart';
import 'package:oasx/ui/settings/appearance_view.dart';
import 'package:oasx/ui/settings/connection_settings_view.dart';
import 'package:oasx/ui/settings/settings_view.dart';
import 'package:oasx/ui/skeleton/gate/gate.dart';
import 'package:oasx/ui/skeleton/gate/gate_page.dart';
import 'package:oasx/ui/skeleton/gate/storage_error_page.dart';
import 'package:oasx/ui/skeleton/layout/menu/menu_page.dart';
import 'package:oasx/ui/skeleton/router/app_router.gr.dart';
import 'package:oasx/ui/skeleton/router/page_navigation.dart';
import 'package:oasx/ui/skeleton/router/submenu_page.dart';
import 'package:oasx/ui/skeleton/skeleton.dart';
import 'package:oasx/ui/submenu/component_submenu_view.dart';
import 'package:oasx/ui/tasks/task_config_view.dart';
import 'package:oasx/ui/update/oas_update_view.dart';

final appRouterProvider = Provider.autoDispose<AppRouter>((ref) {
  final router = AppRouter();
  ref.onDispose(router.dispose);
  return router;
});

final navigationDriverProvider = Provider.autoDispose<AppRouter>((ref) {
  final router = ref.watch(appRouterProvider);
  final navigation = ref.read(navigationProvider.notifier);
  navigation.resolve = router.resolveTarget;
  router.navigation = navigation;
  var queue = Future<void>.value();
  ref.listen(navigationProvider.select((state) => state.request), (_, request) {
    if (request == null) return;
    queue = queue.then((_) async {
      if (!ref.mounted) return;
      await router._apply(request);
      if (request.path == '/login' && ref.mounted) {
        ref.invalidate(instanceOverviewProvider);
        ref.invalidate(taskArgsProvider);
      }
    });
  });
  return router;
});

DeepLink buildGateDeepLink(
  PlatformDeepLink link,
  AppRouter router,
  EntryScreen? initialScreen,
) {
  if (router.startupComplete) {
    router.openExternalPath(link.uri.toString());
    return DeepLink.none;
  }
  final path = link.uri.path;
  final target =
      link.isValid &&
          path.isNotEmpty &&
          path != '/' &&
          path != GatePage.path &&
          path != '/storage-error'
      ? link.uri
      : null;
  if (link.initial || target != null) router.startupTarget = target;
  if (!link.initial) return DeepLink.none;
  router.startupScreen = initialScreen;
  return const DeepLink.path(GatePage.path, includePrefixMatches: false);
}

ActiveDestination? _destinationFromMatch(String path, RouteMatch match) {
  final meta = match.meta[MainDestination.metaKey] as MainDestination?;
  if (meta == null) return null;
  final instanceId = match.params.optString('instanceId');
  final taskId = match.params.optString('taskId');
  final menuId = instanceId ?? meta.menuId;
  if (menuId == null) return null;
  return (
    path: path,
    menuId: menuId,
    subMenuId: taskId ?? meta.id,
    title: meta.title ?? meta.label,
    instanceId: instanceId,
    taskId: taskId,
  );
}

@AutoRouterConfig()
class AppRouter extends RootStackRouter {
  // 置位与生命周期。 见 docs/openspec/changes/root-gate/design.md$3
  bool startupComplete = false;

  Navigation? navigation;
  Uri? startupTarget;
  EntryScreen? startupScreen;
  String? pendingNoticePath;

  void openNotice(String path) {
    if (!_validNoticePath(path)) return;
    if (!startupComplete) {
      pendingNoticePath = path;
    } else if (navigation?.inMainArea == true) {
      navigation?.open(path, change: PageChange.push);
    }
  }

  void openExternalPath(String path) {
    if (navigation?.inMainArea != true ||
        resolveTarget(path)?.rootPath != '/app') {
      return;
    }
    navigation?.open(path, change: PageChange.push, animate: false);
  }

  String startupDestination(
    String path,
    String defaultPath,
    String? launchNotice,
  ) {
    final notice = pendingNoticePath ?? launchNotice;
    startupTarget = null;
    startupScreen = null;
    pendingNoticePath = null;
    startupComplete = true;
    if (defaultPath.startsWith('/app/') &&
        notice != null &&
        _validNoticePath(notice)) {
      return notice;
    }
    return path;
  }

  bool _validNoticePath(String path) {
    final destination = resolveTarget(path)?.destination;
    if (destination == null) return false;
    final instanceId = destination.instanceId;
    return instanceId == null || instanceTasks.containsKey(instanceId);
  }

  PageTarget? resolveTarget(String path) {
    final uri = Uri.tryParse(path);
    if (uri == null ||
        !path.startsWith('/') ||
        path.startsWith('//') ||
        path.contains(r'\')) {
      return null;
    }
    final root = matcher.matchUri(uri, includePrefixMatches: false)?.lastOrNull;
    if (root == null) return null;
    final match = root.children?.lastOrNull ?? root;
    return (
      rootPath: root.stringMatch,
      destination: _destinationFromMatch(path, match),
      isMenu: match.name == MenuRoute.name || match.name == SubmenuRoute.name,
      section: match.params.optString('section'),
    );
  }

  @override
  Future<bool> maybePopTop<T extends Object?>([T? result]) async {
    final top = topMostRouter();
    if (top is StackRouter && top.hasPagelessTopRoute) {
      return super.maybePopTop(result);
    }
    return navigation?.back() ?? false;
  }

  Future<void> _apply(PageRequest request) async {
    final path = request.path;
    final root = matcher.match(path)!.last;
    if (root.name != current.name || root.name != SkeletonRoute.name) {
      // 根切换不等待页面退出才释放跳转队列。 见 docs/openspec/changes/navigator/design.md
      unawaited(replacePath(path));
      return;
    }
    final child = innerRouterOf<StackRouter>(SkeletonRoute.name);
    if (child == null) {
      await navigatePath(path);
      return;
    }
    await navigatePathInMainArea(
      this,
      child,
      request,
      root.children!.last.key,
      () => navigation?.history ?? request.history,
    );
  }

  @override
  List<AutoRoute> get routes => [
    AutoRoute(path: GatePage.path, page: GateRoute.page),
    AutoRoute(path: StorageErrorPage.path, page: StorageErrorRoute.page),
    AutoRoute(
      path: Skeleton.path,
      page: SkeletonRoute.page,
      children: [
        AutoRoute(
          path: OverviewView.path,
          page: OverviewRoute.page,
          meta: OverviewView.routeMeta,
          usesPathAsKey: true,
        ),
        AutoRoute(
          path: OasUpdateView.path,
          page: OasUpdateRoute.page,
          meta: OasUpdateView.routeMeta,
          usesPathAsKey: true,
        ),
        AutoRoute(
          path: ArgsView.path,
          page: ArgsRoute.page,
          meta: ArgsView.routeMeta,
          usesPathAsKey: true,
        ),
        AutoRoute(
          path: TaskConfigView.path,
          page: TaskConfigRoute.page,
          meta: TaskConfigView.routeMeta,
          usesPathAsKey: true,
        ),
        AutoRoute(
          path: HomeView.path,
          page: HomeRoute.page,
          meta: HomeView.routeMeta,
        ),
        AutoRoute(
          path: RouteTreeView.path,
          page: RouteTreeRoute.page,
          meta: RouteTreeView.routeMeta,
        ),
        AutoRoute(
          path: ComponentBasicsView.path,
          page: ComponentGalleryBasicsRoute.page,
          meta: ComponentBasicsView.routeMeta,
        ),
        AutoRoute(
          path: ComponentRowsView.path,
          page: ComponentGalleryRowsRoute.page,
          meta: ComponentRowsView.routeMeta,
        ),
        AutoRoute(
          path: ComponentFeedbackView.path,
          page: ComponentGalleryFeedbackRoute.page,
          meta: ComponentFeedbackView.routeMeta,
        ),
        AutoRoute(
          path: ComponentLayoutView.path,
          page: ComponentGalleryLayoutRoute.page,
          meta: ComponentLayoutView.routeMeta,
        ),
        AutoRoute(
          path: ComponentMotionView.path,
          page: ComponentGalleryMotionRoute.page,
          meta: ComponentMotionView.routeMeta,
        ),
        AutoRoute(
          path: ComponentRiskView.path,
          page: ComponentGalleryRiskRoute.page,
          meta: ComponentRiskView.routeMeta,
        ),
        AutoRoute(
          path: ComponentSubmenuView.path,
          page: ComponentSubmenuViewRoute.page,
          meta: ComponentSubmenuView.routeMeta,
        ),
        AutoRoute(
          path: ArgsFixtureView.path,
          page: ArgsFixtureRoute.page,
          meta: ArgsFixtureView.routeMeta,
        ),
        AutoRoute(
          path: ArgsLegacyFixtureView.path,
          page: ArgsLegacyFixtureRoute.page,
          meta: ArgsLegacyFixtureView.routeMeta,
        ),
        AutoRoute(
          path: NotificationTestView.path,
          page: NotificationTestRoute.page,
          meta: NotificationTestView.routeMeta,
        ),
        AutoRoute(
          path: NotificationsView.path,
          page: NotificationsRoute.page,
          meta: NotificationsView.routeMeta,
        ),
        AutoRoute(
          path: ToolView.path,
          page: ToolRoute.page,
          meta: ToolView.routeMeta,
        ),
        AutoRoute(
          path: SettingsView.path,
          page: SettingsRoute.page,
          meta: SettingsView.routeMeta,
        ),
        AutoRoute(
          path: AboutView.path,
          page: AboutRoute.page,
          meta: AboutView.routeMeta,
        ),
        AutoRoute(
          path: AppearanceView.path,
          page: AppearanceRoute.page,
          meta: AppearanceView.routeMeta,
        ),
        AutoRoute(
          path: ConnectionSettingsView.path,
          page: ConnectionSettingsRoute.page,
          meta: ConnectionSettingsView.routeMeta,
        ),
        AutoRoute(path: MenuPage.path, page: MenuRoute.page),
        AutoRoute(
          path: SubmenuPage.path,
          page: SubmenuRoute.page,
          usesPathAsKey: true,
        ),
      ],
    ),
    AutoRoute(path: OnboardingPage.path, page: OnboardingRoute.page),
    AutoRoute(path: LoginPage.path, page: LoginRoute.page),
  ];
}
