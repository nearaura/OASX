import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/instance_state.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/state/tasks/tasks_state.dart';
import 'package:oasx/ui/common/surfaces/theme_surface.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:oasx/ui/themes/semantic_colors.dart';

class OverviewTaskPanel extends ConsumerWidget {
  const OverviewTaskPanel({
    super.key,
    required this.instanceId,
    required this.overview,
    required this.actions,
    this.footer,
  });

  final String instanceId;
  final OverviewState overview;
  final InstanceOverview actions;
  final Widget? footer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(l10nRevisionProvider);
    final tasks = ref.watch(tasksInstancesProvider(instanceId));
    final runningTasks = [
      for (final task in tasks.instances)
        if (task.runState == TaskRunState.running) task,
    ];
    final queuedTasks = [
      for (final task in tasks.instances)
        if (task.runState == TaskRunState.queued) task,
    ];
    final waitingTasks = [
      for (final task in tasks.instances)
        if (task.enabled &&
            (task.runState == TaskRunState.idle ||
                task.runState == TaskRunState.goalReferenced))
          task,
    ];
    final tertiary = OasxColors.of(context).textTertiary;
    final warning = OasxColors.of(context).warning;
    return ListView(
      key: const ValueKey('overview-tasks'),
      padding: EdgeInsets.zero,
      children: [
        ThemeSurface(
          key: const ValueKey('overview-scheduler'),
          margin: const EdgeInsets.only(bottom: 10),
          child: [
            Text(
              'overviewScheduler'.tr(),
              style: Theme.of(context).textTheme.titleMedium,
            ).expandedFlex(),
            Tooltip(
              message:
                  (overview.running
                          ? 'overviewSchedulerRunning'
                          : 'overviewSchedulerStopped')
                      .tr()
                      .replaceAll('{instance}', instanceId),
              child: const SizedBox.shrink().container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: overview.running
                      ? warning
                      : Theme.of(context).colorScheme.outline,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: 6),
            IconButton(
              tooltip: overview.running
                  ? 'overviewStop'.tr()
                  : 'overviewStart'.tr(),
              onPressed: actions.toggleRunning,
              icon: const Icon(AppIcons.power),
            ),
          ].row().paddingSymmetric(horizontal: 8).sizedBox(height: 48),
        ),
        _TaskCard(
          key: const ValueKey('overview-running-tasks'),
          title: 'overviewGroupRunning'.tr(),
          children: [
            if (!overview.running)
              Text(
                'overviewSchedulerStopped'.tr().replaceAll(
                  '{instance}',
                  instanceId,
                ),
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: tertiary),
              ).paddingOnly(bottom: 10)
            else if (runningTasks.isEmpty)
              Text(
                'overviewNoRunningTask'.tr(),
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: tertiary),
              ).paddingOnly(bottom: 10)
            else
              for (final task in runningTasks)
                _taskRow(
                  context,
                  ref,
                  tasks: tasks,
                  task: task,
                  showReorder: false,
                ),
          ],
        ),
        _MergedTaskCard(
          queued: [
            for (final task in queuedTasks)
              _taskRow(
                context,
                ref,
                tasks: tasks,
                task: task,
                showReorder: true,
              ),
          ],
          waiting: [
            for (final task in waitingTasks)
              _taskRow(
                context,
                ref,
                tasks: tasks,
                task: task,
                showReorder: true,
              ),
          ],
        ),
        if (footer != null) footer!,
      ],
    );
  }

  Widget _taskRow(
    BuildContext context,
    WidgetRef ref, {
    required TasksInstanceState tasks,
    required TaskInstance task,
    required bool showReorder,
  }) {
    final text = Theme.of(context).textTheme;
    final template = tasks.templateById(task.templateId);
    final label = task.displayName(template?.labelKey.tr() ?? task.templateId);
    final nextRun = _nextRun(task.scheduler);
    return [
      [
        Text(label, style: text.labelLarge),
        Text(
          nextRun == null ? task.scheduler : _formatDateTime(nextRun),
          style: text.labelMedium,
        ),
      ].column(crossAxisAlignment: CrossAxisAlignment.start).expandedFlex(),
      if (showReorder) ...[
        Icon(
          AppIcons.reorder,
          size: 16,
          color: OasxColors.of(context).textTertiary,
        ),
        const SizedBox(width: 8),
      ],
      TextButton(
        style: TextButton.styleFrom(
          minimumSize: const Size(40, 28),
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        onPressed: () => ref
            .read(navigationProvider.notifier)
            .open(
              '/app/instances/${Uri.encodeComponent(instanceId)}/argsview/${Uri.encodeComponent(task.id)}',
            ),
        child: Text('menuSettings'.tr(), style: text.bodySmall),
      ).sizedBox(height: 30),
    ].row().paddingOnly(bottom: 10);
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ThemeSurface(
    margin: const EdgeInsets.only(bottom: 10),
    child:
        [
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
              ).sizedBox(height: 26),
              const Divider(height: 12),
              ...children,
            ]
            .column(crossAxisAlignment: CrossAxisAlignment.stretch)
            .padding(const EdgeInsets.fromLTRB(8, 8, 8, 0)),
  );
}

class _MergedTaskCard extends StatelessWidget {
  const _MergedTaskCard({required this.queued, required this.waiting});

  final List<Widget> queued;
  final List<Widget> waiting;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tertiary = OasxColors.of(context).textTertiary;
    return ThemeSurface(
      key: const ValueKey('overview-merged-tasks'),
      margin: const EdgeInsets.only(bottom: 10),
      child:
          [
                Text(
                  'overviewGroupQueued'.tr(),
                  style: text.titleMedium,
                ).sizedBox(height: 26),
                const Divider(height: 12),
                if (queued.isEmpty)
                  Text(
                    'overviewNoQueuedTask'.tr(),
                    style: text.bodySmall?.copyWith(color: tertiary),
                  ).paddingOnly(bottom: 10)
                else
                  ...queued,
                const SizedBox(height: 4),
                Text(
                  'overviewGroupWaiting'.tr(),
                  style: text.titleMedium,
                ).sizedBox(height: 26),
                const Divider(height: 12),
                if (waiting.isEmpty)
                  Text(
                    'overviewNoWaitingTask'.tr(),
                    style: text.bodySmall?.copyWith(color: tertiary),
                  ).paddingOnly(bottom: 10)
                else
                  ...waiting,
              ]
              .column(crossAxisAlignment: CrossAxisAlignment.stretch)
              .padding(const EdgeInsets.fromLTRB(8, 8, 8, 0)),
    );
  }
}

DateTime? _nextRun(String scheduler) {
  const prefix = 'cron:';
  if (!scheduler.startsWith(prefix)) return null;
  final parts = scheduler.substring(prefix.length).trim().split(RegExp(r'\s+'));
  if (parts.length != 5) return null;
  if (parts[2] != '*' || parts[3] != '*' || parts[4] != '*') return null;
  final minute = int.tryParse(parts[0]);
  final hour = int.tryParse(parts[1]);
  if (minute == null || hour == null) return null;
  if (minute < 0 || minute > 59 || hour < 0 || hour > 23) return null;
  final now = DateTime.now();
  var next = DateTime(now.year, now.month, now.day, hour, minute);
  if (!next.isAfter(now)) next = next.add(const Duration(days: 1));
  return next;
}

String _formatDateTime(DateTime value) {
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  final hour = value.hour.toString().padLeft(2, '0');
  final minute = value.minute.toString().padLeft(2, '0');
  return '${value.year}-$month-$day $hour:$minute:00';
}
