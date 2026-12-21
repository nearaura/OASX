import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';

import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';

@RoutePage(name: 'ToolRoute')
class ToolView extends StatelessWidget {
  const ToolView({super.key});

  static const path = 'toolview';
  static final routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'home',
      id: 'tools',
      label: 'menuTools'.tr(),
    ),
  };

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
