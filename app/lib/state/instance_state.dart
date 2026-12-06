import 'package:flutter_riverpod/flutter_riverpod.dart';

const instanceTasks = <String, Map<String, String>>{
  'oas1': {
    'restart': '重启',
    'patrol': '御魂整理',
    'bounty': '悬赏封印',
    'cat': '小猫咪',
    'daily': '日常任务',
    'realm': '结界挂卡',
    'realmGift': '结界赠卡',
    'encounter': '逢魔之时',
    'hunt': '狩猎战',
    'breakthrough': '寮突破',
    'guild': '集体任务',
    'explore': '探索',
  },
  'oas2': {'daily': '日常任务', 'dispatch': '派遣任务'},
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
