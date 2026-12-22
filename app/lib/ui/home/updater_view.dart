import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/widgets.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';

@RoutePage(name: 'UpdaterRoute')
class UpdaterView extends StatelessWidget {
  const UpdaterView({super.key});

  static const path = 'updaterview';
  static final routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'home',
      id: 'updater',
      label: 'menuUpdater'.tr(),
    ),
  };

  @override
  Widget build(BuildContext context) => Text('updaterNoInfo'.tr()).center();
}
