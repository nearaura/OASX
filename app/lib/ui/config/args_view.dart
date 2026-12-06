import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';

import '../common/navigator/menu_destination.dart';

@RoutePage(name: 'ArgsRoute')
class ArgsView extends StatelessWidget {
  const ArgsView({super.key});

  static const path = 'argsview';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      section: MenuSection.overview,
      label: '参数',
    ),
  };

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
