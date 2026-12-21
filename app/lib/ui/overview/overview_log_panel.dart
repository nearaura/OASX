import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/instance_state.dart';
import 'package:oasx/ui/common/surfaces/theme_surface.dart';
import 'package:oasx/ui/themes/semantic_colors.dart';

typedef _LogEntry = ({String level, String time, String message});

class OverviewLogPanel extends StatefulWidget {
  const OverviewLogPanel({
    super.key,
    required this.instanceId,
    required this.overview,
    required this.actions,
  });

  final String instanceId;
  final OverviewState overview;
  final InstanceOverview actions;

  @override
  State<OverviewLogPanel> createState() => _OverviewLogPanelState();
}

class _OverviewLogPanelState extends State<OverviewLogPanel> {
  final _scrollController = ScrollController();

  @override
  void didUpdateWidget(OverviewLogPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.overview.followLogs &&
        oldWidget.overview.running != widget.overview.running) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToEnd());
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  List<_LogEntry> get _entries {
    if (widget.overview.logsCleared) return const [];
    return [
      (level: 'INFO', time: '10:47:51.833', message: 'logCheckingDevices'.tr()),
      (level: 'INFO', time: '10:47:51.835', message: 'emulator-5554'),
      (level: 'INFO', time: '10:47:51.836', message: 'logConfigRead'.tr()),
      (
        level: 'INFO',
        time: '10:47:51.840',
        message: '127.0.0.1:16384 (offline)',
      ),
      (
        level: 'ERROR',
        time: '10:47:51.840',
        message: 'AdbError: device offline',
      ),
      (
        level: 'INFO',
        time: '10:47:54.842',
        message: 'logDeviceDisconnected'.tr(),
      ),
      (level: 'INFO', time: '10:47:56.120', message: 'logTaskPlanLoaded'.tr()),
      (level: 'INFO', time: '10:47:58.432', message: 'logRedetecting'.tr()),
      (level: 'INFO', time: '10:47:59.041', message: 'logDeviceFound'.tr()),
      for (final (index, task)
          in instanceTasks[widget.instanceId]!.values.indexed)
        (
          level: 'INFO',
          time: '10:48:${(index + 1).toString().padLeft(2, '0')}.120',
          message: 'logSchedulerRegistered'.tr().replaceAll('{task}', task),
        ),
      (level: 'INFO', time: '10:48:18.002', message: 'logUpdatingQueue'.tr()),
      (
        level: 'INFO',
        time: '10:48:18.087',
        message: 'logSubscriptionReady'.tr(),
      ),
      (level: 'INFO', time: '10:48:18.188', message: 'logStateSynced'.tr()),
      (level: 'INFO', time: '10:48:18.310', message: 'logSchedulerReady'.tr()),
      (
        level: 'INFO',
        time: '10:48:18.380',
        message: 'logCheckingNextTask'.tr(),
      ),
      (level: 'INFO', time: '10:48:18.422', message: 'logPanelRefreshed'.tr()),
      (
        level: 'INFO',
        time: '10:48:18.462',
        message: 'logCurrentInstance'.tr().replaceAll(
          '{instance}',
          widget.instanceId,
        ),
      ),
      (
        level: 'INFO',
        time: '10:48:18.594',
        message: widget.overview.running
            ? 'logSchedulerRunning'.tr()
            : 'logSchedulerStopped'.tr(),
      ),
    ];
  }

  void _toggleFollow() {
    if (!widget.overview.followLogs) _scrollToEnd();
    widget.actions.toggleFollowLogs();
  }

  void _scrollToEnd() {
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entries = _entries;
    final style = Theme.of(context).textTheme.titleSmall
        ?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    return [
      ThemeSurface(
        margin: const EdgeInsets.only(bottom: 10),
        child: [
          Text(
            'logTitle'.tr(),
            style: Theme.of(context).textTheme.titleMedium,
          ).expandedFlex(),
          IconButton(
            tooltip: 'logAutoScroll'.tr(),
            iconSize: 20,
            isSelected: widget.overview.followLogs,
            icon: const Icon(Icons.flash_off),
            selectedIcon: const Icon(Icons.flash_on),
            onPressed: _toggleFollow,
          ),
          IconButton(
            tooltip: 'logCopy'.tr(),
            iconSize: 18,
            icon: const Icon(Icons.content_copy_rounded),
            onPressed: entries.isEmpty
                ? null
                : () => Clipboard.setData(
                    ClipboardData(
                      text: entries
                          .map(
                            (line) =>
                                '${line.level} | ${line.time} | ${line.message}',
                          )
                          .join('\n'),
                    ),
                  ),
          ),
          IconButton(
            tooltip: 'logClear'.tr(),
            iconSize: 20,
            icon: const Icon(Icons.delete_outlined),
            onPressed: entries.isEmpty ? null : widget.actions.clearLogs,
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
