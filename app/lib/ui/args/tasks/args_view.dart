import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/state/instance_state.dart';
import 'package:oasx/state/tasks/tasks_state.dart';
import 'package:oasx/ui/args/tasks/args_task_view.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';

@RoutePage(name: 'ArgsRoute')
class ArgsView extends ConsumerWidget {
  const ArgsView({super.key});

  static const path = 'instances/:instanceId/argsview/:taskId';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(id: 'args', label: 'menuArgs'),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final params = context.routeData.params;
    final task = (
      instanceId: params.getString('instanceId'),
      taskId: params.getString('taskId'),
    );
    ref.watch(l10nRevisionProvider);
    final tasksState = ref.watch(tasksInstancesProvider(task.instanceId));
    final instance = tasksState.instanceById(task.taskId);
    final template = instance == null
        ? null
        : tasksState.templateById(instance.templateId);
    final taskLabel = instanceTasks[task.instanceId]?[task.taskId];
    final title = instance == null || template == null
        ? taskLabel
        : instance.displayName(template.labelKey.tr());
    if (title == null) return Text('argsTaskNotFound'.tr()).center();
    return ArgsTaskView(
      taskKey: ArgsTaskKey(task.instanceId, task.taskId),
      title: '${task.instanceId} · $title',
    );
  }
}
