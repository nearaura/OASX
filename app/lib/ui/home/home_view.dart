import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/widgets.dart';

import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/home/liquid_glass_showcase.dart';

@RoutePage(name: 'HomeRoute')
class HomeView extends StatelessWidget {
  const HomeView({super.key});

  static const path = 'homeview';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'home',
      id: 'home',
      label: '主页',
    ),
  };

  @override
  Widget build(BuildContext context) => const LiquidGlassShowcase();
}
