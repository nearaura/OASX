import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/instance_state.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/ui/common/surfaces/theme_surface.dart';

class OverviewTaskPanel extends ConsumerWidget {
  const OverviewTaskPanel({
    super.key,
    required this.instanceId,
    required this.tasks,
    required this.overview,
    required this.actions,
  });

  final String instanceId;
  final Map<String, String> tasks;
  final OverviewState overview;
  final InstanceOverview actions;

  static const _queued = {
    'patrol': '10:46:29',
    'bounty': '08:00:00',
    'cat': '08:00:00',
    'dispatch': '08:00:00',
  };
  static const _waiting = {
    'realm': '11:25:22',
    'realmGift': '16:34:26',
    'encounter': '17:30:00',
    'hunt': '19:00:00',
    'breakthrough': '21:00:00',
    'guild': '21:00:00',
    'explore': '21:24:39',
  };

  Widget _task(BuildContext context, WidgetRef ref, String id, String time) {
    final text = Theme.of(context).textTheme;
    return [
      [
        Text(tasks[id]!, style: text.labelLarge),
        Text('2026-12-06 $time', style: text.labelMedium),
      ].column(crossAxisAlignment: CrossAxisAlignment.start).expandedFlex(),
      OutlinedButton(
        style: OutlinedButton.styleFrom(
          fixedSize: const Size(56, 30),
          visualDensity: VisualDensity.standard,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        onPressed: () => ref
            .read(navigationProvider.notifier)
            .open(
              '/app/instances/${Uri.encodeComponent(instanceId)}/argsview/${Uri.encodeComponent(id)}',
            ),
        child: Text('menuSettings'.tr(), style: text.bodySmall),
      ).sizedBox(height: 30),
    ].row().paddingOnly(bottom: 10);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final running = overview.running;
    final current = tasks.containsKey('restart') ? 'restart' : 'daily';
    return ListView(
      key: const ValueKey('overview-tasks'),
      padding: EdgeInsets.zero,
      children: [
        ThemeSurface(
          margin: const EdgeInsets.only(bottom: 10),
          child: [
            Text(
              'overviewScheduler'.tr(),
              style: Theme.of(context).textTheme.titleMedium,
            ).expandedFlex(),
            Tooltip(
              message:
                  (running
                          ? 'overviewSchedulerRunning'
                          : 'overviewSchedulerStopped')
                      .tr()
                      .replaceAll('{instance}', instanceId),
              child: Icon(
                running ? Icons.circle : Icons.donut_large,
                color: running
                    ? const Color(0xffffb55a)
                    : Theme.of(context).colorScheme.outline,
                size: 26,
              ),
            ),
            IconButton(
              tooltip: running ? 'overviewStop'.tr() : 'overviewStart'.tr(),
              onPressed: actions.toggleRunning,
              icon: const Icon(Icons.power_settings_new_rounded),
            ),
          ].row().paddingSymmetric(horizontal: 8).sizedBox(height: 48),
        ),
        if (!overview.pendingOnly) ...[
          _TaskGroup(
            title: 'overviewGroupRunning'.tr(),
            children: [
              if (running)
                _task(context, ref, current, '10:46:31')
              else
                Text(
                  'overviewSchedulerStopped'.tr().replaceAll(
                    '{instance}',
                    instanceId,
                  ),
                ).paddingOnly(bottom: 10),
            ],
          ),
          _TaskGroup(
            title: 'overviewGroupQueued'.tr(),
            children: [
              for (final entry in _queued.entries)
                if (tasks.containsKey(entry.key))
                  _task(context, ref, entry.key, entry.value),
            ],
          ),
        ],
        _TaskGroup(
          title: 'overviewGroupWaiting'.tr(),
          action: IconButton(
            tooltip: 'overviewFilterWaiting'.tr(),
            isSelected: overview.pendingOnly,
            onPressed: () => actions.filterPending(!overview.pendingOnly),
            icon: const Icon(Icons.filter_list, size: 18),
          ),
          children: [
            for (final entry in _waiting.entries)
              if (tasks.containsKey(entry.key))
                _task(context, ref, entry.key, entry.value),
            if (!tasks.keys.any(_waiting.containsKey))
              _task(context, ref, 'daily', '11:25:22'),
          ],
        ),
      ],
    );
  }
}

class _TaskGroup extends StatelessWidget {
  const _TaskGroup({required this.title, required this.children, this.action});

  final String title;
  final List<Widget> children;
  final Widget? action;

  @override
  Widget build(BuildContext context) => ThemeSurface(
    margin: const EdgeInsets.only(bottom: 10),
    child:
        [
              [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ).expandedFlex(),
                if (action != null) action!.sizedBox(width: 30),
              ].row().sizedBox(height: 26),
              const Divider(height: 12),
              ...children,
            ]
            .column(crossAxisAlignment: CrossAxisAlignment.stretch)
            .padding(const EdgeInsets.fromLTRB(8, 8, 8, 0)),
  );
}
