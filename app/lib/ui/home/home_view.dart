import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';

import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/home/liquid_glass_showcase.dart';

@RoutePage(name: 'HomeRoute')
class HomeView extends StatelessWidget {
  const HomeView({super.key});

  static const path = 'homeview';
  static final routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'home',
      id: 'home',
      label: 'menuHome'.tr(),
    ),
  };

  @override
  Widget build(BuildContext context) => const LiquidGlassShowcase();
}
