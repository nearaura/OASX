import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../common/navigator/menu_page.dart';
import '../../config/args_view.dart';
import '../../connection/disconnected_page.dart';
import '../../home/home_view.dart';
import '../../home/tool_view.dart';
import '../../onboarding/setup_page.dart';
import '../../overview/overview_view.dart';
import '../../settings/appearance_page.dart';
import '../../settings/connection_settings_page.dart';
import '../../settings/settings_view.dart';
import '../skeleton.dart';
import 'app_router.gr.dart';

final appRouterProvider = Provider.autoDispose<AppRouter>((ref) {
  final router = AppRouter();
  ref.onDispose(router.dispose);
  return router;
});

@AutoRouterConfig()
class AppRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => [
    AutoRoute(
      path: Skeleton.path,
      page: SkeletonRoute.page,
      children: [
        AutoRoute(
          path: OverviewView.path,
          page: OverviewRoute.page,
          meta: OverviewView.routeMeta,
          initial: true,
        ),
        AutoRoute(
          path: ArgsView.path,
          page: ArgsRoute.page,
          meta: ArgsView.routeMeta,
        ),
        AutoRoute(
          path: HomeView.path,
          page: HomeRoute.page,
          meta: HomeView.routeMeta,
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
          path: AppearancePage.path,
          page: AppearanceRoute.page,
          meta: AppearancePage.routeMeta,
        ),
        AutoRoute(
          path: ConnectionSettingsPage.path,
          page: ConnectionSettingsRoute.page,
          meta: ConnectionSettingsPage.routeMeta,
        ),
        AutoRoute(
          path: MenuPage.path,
          page: MenuRoute.page,
          children: [
            AutoRoute(path: MenuIndexPage.path, page: MenuIndexRoute.page),
            AutoRoute(path: SubmenuPage.path, page: SubmenuRoute.page),
          ],
        ),
      ],
    ),
    AutoRoute(path: SetupPage.path, page: SetupRoute.page),
    AutoRoute(path: DisconnectedPage.path, page: DisconnectedRoute.page),
  ];
}
