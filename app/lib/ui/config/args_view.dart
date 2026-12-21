import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/instance_state.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';

@RoutePage(name: 'ArgsRoute')
class ArgsView extends ConsumerWidget {
  const ArgsView({super.key});

  static const path = 'instances/:instanceId/argsview/:taskId';
  static final routeMeta = {
    MainDestination.metaKey: MainDestination(
      id: 'args',
      label: 'menuArgs'.tr(),
    ),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final params = context.routeData.params;
    final task = (
      instanceId: params.getString('instanceId'),
      taskId: params.getString('taskId'),
    );
    final title = instanceTasks[task.instanceId]?[task.taskId];
    if (title == null) return Text('argsTaskNotFound'.tr()).center();
    final draft = taskArgsProvider(task);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('${task.instanceId} · $title'),
        const SizedBox(height: 16),
        TextFormField(
          key: ValueKey(task),
          initialValue: ref.read(draft),
          onChanged: ref.read(draft.notifier).edit,
          decoration: InputDecoration(labelText: 'argsDraftLabel'.tr()),
        ),
      ],
    );
  }
}
