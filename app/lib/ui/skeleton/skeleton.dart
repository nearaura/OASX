import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/ui/common/layout/window_layout.dart';
import 'package:oasx/ui/community/star_prompt_host.dart';
import 'package:oasx/ui/skeleton/app_update_host.dart';
import 'package:oasx/ui/skeleton/layout/layout.dart';
import 'package:oasx/ui/skeleton/router/app_router.gr.dart';
import 'package:oasx/ui/skeleton/shell_navigation.dart';

@RoutePage(name: 'SkeletonRoute')
class Skeleton extends StatelessWidget {
  const Skeleton({super.key});

  static const path = '/';

  @override
  Widget build(BuildContext context) =>
      AutoRouter(builder: (_, child) => _MainFrame(mainArea: child));
}

class _MainFrame extends ConsumerWidget {
  const _MainFrame({required this.mainArea});

  final Widget mainArea;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = AutoRouter.of(context, watch: true);
    final current = router.current;
    final onMenuRoute =
        current.name == MenuRoute.name || current.name == SubmenuRoute.name;

    if (onMenuRoute &&
        WindowLayout.forSize(MediaQuery.sizeOf(context)) !=
            WindowLayout.narrow) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        final route = AutoRouter.of(context).current;
        if (route.name == MenuRoute.name || route.name == SubmenuRoute.name) {
          ref.read(shellNavigationProvider).returnToMain(context);
        }
      });
    }

    return AppUpdateHost(
      menuOpen: onMenuRoute,
      child: StarPromptHost(
        menuOpen: onMenuRoute,
        child: Layout(mainArea: mainArea),
      ),
    );
  }
}
