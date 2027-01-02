import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';

Map<String, Map<String, String>> get instanceTasks => {
  'oas1': {
    'restart': 'taskRestart'.tr(),
    'patrol': 'taskPatrol'.tr(),
    'bounty': 'taskBounty'.tr(),
    'cat': 'taskCat'.tr(),
    'daily': 'taskDaily'.tr(),
    'realm': 'taskRealm'.tr(),
    'realmGift': 'taskRealmGift'.tr(),
    'encounter': 'taskEncounter'.tr(),
    'hunt': 'taskHunt'.tr(),
    'breakthrough': 'taskBreakthrough'.tr(),
    'guild': 'taskGuild'.tr(),
    'explore': 'taskExplore'.tr(),
  },
  'oas2': {'daily': 'taskDaily'.tr(), 'dispatch': 'taskDispatch'.tr()},
  'oas3': {'daily': 'taskDaily'.tr(), 'explore': 'taskExplore'.tr()},
  'oas4': {'daily': 'taskDaily'.tr()},
};

class OverviewState {
  const OverviewState({
    this.running = true,
    this.panel = 0,
    this.pendingOnly = false,
    this.logsCleared = false,
    this.followLogs = true,
  });

  final bool running;
  final int panel;
  final bool pendingOnly;
  final bool logsCleared;
  final bool followLogs;

  OverviewState copyWith({
    bool? running,
    int? panel,
    bool? pendingOnly,
    bool? logsCleared,
    bool? followLogs,
  }) => OverviewState(
    running: running ?? this.running,
    panel: panel ?? this.panel,
    pendingOnly: pendingOnly ?? this.pendingOnly,
    logsCleared: logsCleared ?? this.logsCleared,
    followLogs: followLogs ?? this.followLogs,
  );
}

final instanceOverviewProvider =
    NotifierProvider.family<InstanceOverview, OverviewState, String>(
      InstanceOverview.new,
    );

class InstanceOverview extends Notifier<OverviewState> {
  InstanceOverview(String _);

  @override
  OverviewState build() => const OverviewState();

  void toggleRunning() => state = state.copyWith(running: !state.running);
  void selectPanel(int panel) => state = state.copyWith(panel: panel);
  void filterPending(bool value) => state = state.copyWith(pendingOnly: value);
  void clearLogs() => state = state.copyWith(logsCleared: true);
  void toggleFollowLogs() =>
      state = state.copyWith(followLogs: !state.followLogs);
}

typedef TaskKey = ({String instanceId, String taskId});

final taskArgsProvider = NotifierProvider.family<TaskArgs, String, TaskKey>(
  TaskArgs.new,
);

class TaskArgs extends Notifier<String> {
  TaskArgs(TaskKey _);

  @override
  String build() => '';

  void edit(String value) => state = value;
}
