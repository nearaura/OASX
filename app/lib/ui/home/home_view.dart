import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';

import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/home/console/console_board.dart';

@RoutePage(name: 'HomeRoute')
class HomeView extends StatelessWidget {
  const HomeView({super.key});

  static const path = 'homeview';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      menuId: 'home',
      id: 'home',
      label: 'menuConsole',
    ),
  };

  @override
  Widget build(BuildContext context) => const ConsoleBoard();
}
