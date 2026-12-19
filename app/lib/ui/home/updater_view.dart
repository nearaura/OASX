import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/widgets.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';

@RoutePage(name: 'UpdaterRoute')
class UpdaterView extends StatelessWidget {
  const UpdaterView({super.key});

  static const path = 'updaterview';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'home',
      id: 'updater',
      label: '更新器',
    ),
  };

  @override
  Widget build(BuildContext context) => const Text('暂无更新信息').center();
}
