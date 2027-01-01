import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/instance_state.dart';
import 'package:oasx/ui/common/surfaces/theme_surface.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:oasx/ui/themes/semantic_colors.dart';

typedef OverviewLogEntry = ({String level, String time, String message});

List<OverviewLogEntry> overviewLogEntries(
  String instanceId,
  OverviewState overview,
) {
  if (overview.logsCleared) return const [];
  return [
    (level: 'INFO', time: '10:47:51.833', message: 'logCheckingDevices'.tr()),
    (level: 'INFO', time: '10:47:51.835', message: 'emulator-5554'),
    (level: 'INFO', time: '10:47:51.836', message: 'logConfigRead'.tr()),
    (level: 'INFO', time: '10:47:51.840', message: '127.0.0.1:16384 (offline)'),
    (level: 'ERROR', time: '10:47:51.840', message: 'AdbError: device offline'),
    (
      level: 'INFO',
      time: '10:47:54.842',
      message: 'logDeviceDisconnected'.tr(),
    ),
    (level: 'INFO', time: '10:47:56.120', message: 'logTaskPlanLoaded'.tr()),
    (level: 'INFO', time: '10:47:58.432', message: 'logRedetecting'.tr()),
    (level: 'INFO', time: '10:47:59.041', message: 'logDeviceFound'.tr()),
    for (final (index, task) in instanceTasks[instanceId]!.values.indexed)
      (
        level: 'INFO',
        time: '10:48:${(index + 1).toString().padLeft(2, '0')}.120',
        message: 'logSchedulerRegistered'.tr().replaceAll('{task}', task),
      ),
    (level: 'INFO', time: '10:48:18.002', message: 'logUpdatingQueue'.tr()),
    (level: 'INFO', time: '10:48:18.087', message: 'logSubscriptionReady'.tr()),
    (level: 'INFO', time: '10:48:18.188', message: 'logStateSynced'.tr()),
    (level: 'INFO', time: '10:48:18.310', message: 'logSchedulerReady'.tr()),
    (level: 'INFO', time: '10:48:18.380', message: 'logCheckingNextTask'.tr()),
    (level: 'INFO', time: '10:48:18.422', message: 'logPanelRefreshed'.tr()),
    (
      level: 'INFO',
      time: '10:48:18.462',
      message: 'logCurrentInstance'.tr().replaceAll('{instance}', instanceId),
    ),
    (
      level: 'INFO',
      time: '10:48:18.594',
      message: overview.running
          ? 'logSchedulerRunning'.tr()
          : 'logSchedulerStopped'.tr(),
    ),
  ];
}

String overviewLogText(List<OverviewLogEntry> entries) => entries
    .map((line) => '${line.level} | ${line.time} | ${line.message}')
    .join('\n');

class OverviewLogActions extends StatelessWidget {
  const OverviewLogActions({
    super.key,
    required this.entries,
    required this.overview,
    required this.actions,
  });

  final List<OverviewLogEntry> entries;
  final OverviewState overview;
  final InstanceOverview actions;

  @override
  Widget build(BuildContext context) {
    return [
      IconButton(
        tooltip: 'logAutoScroll'.tr(),
        iconSize: 20,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints.tightFor(width: 36, height: 36),
        padding: EdgeInsets.zero,
        isSelected: overview.followLogs,
        icon: const Icon(AppIcons.play),
        selectedIcon: const Icon(AppIcons.pause),
        onPressed: actions.toggleFollowLogs,
      ),
      IconButton(
        tooltip: 'logCopy'.tr(),
        iconSize: 18,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints.tightFor(width: 36, height: 36),
        padding: EdgeInsets.zero,
        icon: const Icon(AppIcons.copy),
        onPressed: entries.isEmpty
            ? null
            : () => Clipboard.setData(
                ClipboardData(text: overviewLogText(entries)),
              ),
      ),
      IconButton(
        tooltip: 'logClear'.tr(),
        iconSize: 20,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints.tightFor(width: 36, height: 36),
        padding: EdgeInsets.zero,
        icon: const Icon(AppIcons.delete),
        onPressed: entries.isEmpty ? null : actions.clearLogs,
      ),
    ].row(mainAxisSize: MainAxisSize.min);
  }
}

class OverviewLogPanel extends StatefulWidget {
  const OverviewLogPanel({
    super.key,
    required this.instanceId,
    required this.overview,
    required this.actions,
    this.showHeader = true,
  });

  final String instanceId;
  final OverviewState overview;
  final InstanceOverview actions;
  final bool showHeader;

  @override
  State<OverviewLogPanel> createState() => _OverviewLogPanelState();
}

class _OverviewLogPanelState extends State<OverviewLogPanel> {
  final _scrollController = ScrollController();

  @override
  void didUpdateWidget(OverviewLogPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.overview.followLogs &&
        (!oldWidget.overview.followLogs ||
            oldWidget.overview.running != widget.overview.running)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToEnd());
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entries = overviewLogEntries(widget.instanceId, widget.overview);
    final style = Theme.of(context).textTheme.titleSmall
        ?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    return [
      if (widget.showHeader)
        ThemeSurface(
          margin: const EdgeInsets.only(bottom: 10),
          child: [
            Text(
              'logTitle'.tr(),
              style: Theme.of(context).textTheme.titleMedium,
            ).expandedFlex(),
            OverviewLogActions(
              entries: entries,
              overview: widget.overview,
              actions: widget.actions,
            ),
          ].row().paddingSymmetric(horizontal: 8).sizedBox(height: 48),
        ),
      ThemeSurface(
        margin: EdgeInsets.zero,
        child: entries.isEmpty
            ? Text('logEmpty'.tr()).center()
            : SelectionArea(
                child: ListView.builder(
                  key: const ValueKey('overview-logs'),
                  controller: _scrollController,
                  padding: const EdgeInsets.all(10),
                  itemExtent: 22,
                  itemCount: entries.length,
                  itemBuilder: (context, index) {
                    final line = entries[index];
                    return Text.rich(
                      TextSpan(
                        children: [
                          WidgetSpan(
                            alignment: PlaceholderAlignment.baseline,
                            baseline: TextBaseline.alphabetic,
                            child: Text(
                              line.level,
                              style: style?.copyWith(
                                color: line.level == 'INFO'
                                    ? OasxColors.of(context).info
                                    : OasxColors.of(context).danger,
                              ),
                            ).sizedBox(width: 66),
                          ),
                          const TextSpan(text: '| '),
                          TextSpan(
                            text: line.time,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          TextSpan(text: ' | ${line.message}'),
                        ],
                      ),
                      style: style,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    );
                  },
                ),
              ),
      ).expandedFlex(),
    ].column(crossAxisAlignment: CrossAxisAlignment.stretch);
  }
}
