import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';

import '../common/navigator/menu_destination.dart';

@RoutePage(name: 'HomeRoute')
class HomeView extends StatelessWidget {
  const HomeView({super.key});

  static const path = 'homeview';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      section: MenuSection.home,
      label: '项目首页',
      title: '首页',
    ),
  };

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
