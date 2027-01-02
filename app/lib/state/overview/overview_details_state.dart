import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum OverviewTone { neutral, primary, warning, danger, info, success, muted }

class OverviewMetricData {
  const OverviewMetricData({
    required this.labelKey,
    required this.tone,
    required this.progress,
    this.value = '',
    this.valueKey,
    this.age,
    this.justNow = false,
  });

  final String labelKey;
  final String value;
  final String? valueKey;
  final Duration? age;
  final bool justNow;
  final OverviewTone tone;
  final double progress;
}

class OverviewResourceData {
  const OverviewResourceData({
    required this.icon,
    required this.labelKey,
    this.value = '',
    this.valueKey,
    this.limit,
    this.age,
    this.justNow = false,
  });

  final String icon;
  final String labelKey;
  final String value;
  final String? valueKey;
  final String? limit;
  final Duration? age;
  final bool justNow;
}

class OverviewGoalData {
  const OverviewGoalData({
    required this.titleKey,
    required this.progress,
    required this.stageKey,
    required this.statusKey,
    required this.tone,
    required this.taskTitleKey,
    required this.updatedAt,
    this.titleSuffix,
    this.taskSuffix,
  });

  final String titleKey;
  final String? titleSuffix;
  final String progress;
  final String stageKey;
  final String statusKey;
  final OverviewTone tone;
  final String taskTitleKey;
  final String? taskSuffix;
  final String updatedAt;
}

class OverviewDetailsData {
  const OverviewDetailsData({
    this.metrics = const [],
    this.resources = const [],
    this.goals = const [],
    this.previewImage,
  });

  final List<OverviewMetricData> metrics;
  final List<OverviewResourceData> resources;
  final List<OverviewGoalData> goals;
  final ImageProvider<Object>? previewImage;
}

final overviewDetailsProvider =
    NotifierProvider.family<OverviewDetails, OverviewDetailsData, String>(
      OverviewDetails.new,
    );

class OverviewDetails extends Notifier<OverviewDetailsData> {
  OverviewDetails(String _);

  @override
  OverviewDetailsData build() => overviewDetailsSeed();

  void setData(OverviewDetailsData data) => state = data;
}

OverviewDetailsData overviewDetailsSeed() {
  return const OverviewDetailsData(
    metrics: [
      OverviewMetricData(
        value: '00:12:35 / 00:35:00',
        labelKey: 'overviewMetricRuntime',
        age: Duration(minutes: 4),
        tone: OverviewTone.neutral,
        progress: .36,
      ),
      OverviewMetricData(
        value: '18/50',
        labelKey: 'overviewMetricCurrent',
        age: Duration(minutes: 4),
        tone: OverviewTone.warning,
        progress: .36,
      ),
      OverviewMetricData(
        value: '18',
        labelKey: 'overviewMetricBattleCount',
        tone: OverviewTone.danger,
        progress: .36,
      ),
      OverviewMetricData(
        value: '18',
        labelKey: 'overviewMetricExecutionCount',
        tone: OverviewTone.info,
        progress: .36,
      ),
      OverviewMetricData(
        value: '3/12',
        labelKey: 'overviewMetricTaskProgress',
        tone: OverviewTone.primary,
        progress: .25,
      ),
      OverviewMetricData(
        valueKey: 'overviewMetricGoalValue',
        labelKey: 'overviewMetricGoal',
        tone: OverviewTone.warning,
        progress: .36,
      ),
    ],
    resources: [
      OverviewResourceData(
        icon: 'AP.webp',
        valueKey: 'overviewResourceStaminaValue',
        limit: '100',
        labelKey: 'overviewResourceStamina',
        age: Duration(hours: 8),
      ),
      OverviewResourceData(
        icon: 'Jade.webp',
        valueKey: 'overviewResourceJadeValue',
        labelKey: 'overviewResourceJade',
        age: Duration(hours: 10),
      ),
      OverviewResourceData(
        icon: 'Gold.webp',
        valueKey: 'overviewResourceGoldValue',
        labelKey: 'overviewResourceGold',
        age: Duration(hours: 8),
      ),
      OverviewResourceData(
        icon: 'Mystery_Amulet.webp',
        value: '120',
        labelKey: 'overviewResourceBlueTicket',
        age: Duration(hours: 8),
      ),
      OverviewResourceData(
        icon: 'Orochi_Scales.webp',
        value: '9999',
        labelKey: 'overviewResourceGoldScale',
        age: Duration(minutes: 60),
      ),
      OverviewResourceData(
        icon: 'Tessos_Coin.webp',
        value: '1424',
        labelKey: 'overviewResourceSoulTicket',
        age: Duration(hours: 24),
      ),
      OverviewResourceData(
        icon: 'Challenge_Pass.webp',
        value: '30',
        limit: '30',
        labelKey: 'overviewResourceBreakthroughTicket',
        age: Duration(minutes: 30),
      ),
      OverviewResourceData(
        icon: 'Orochi_Reverse_Scales.webp',
        value: '8000',
        limit: '8000',
        labelKey: 'overviewResourcePurpleScale',
        justNow: true,
      ),
    ],
    goals: [
      OverviewGoalData(
        titleKey: 'overviewGoalShikigamiTraining',
        progress: '42 / 60',
        stageKey: 'overviewGoalStageExperience',
        statusKey: 'overviewGoalStatusInProgress',
        tone: OverviewTone.success,
        taskTitleKey: 'taskExplore',
        taskSuffix: '123',
        updatedAt: '2026.09.05 15:19:20',
      ),
      OverviewGoalData(
        titleKey: 'overviewGoalSoulTeam',
        titleSuffix: 'abc',
        progress: '18 / 30',
        stageKey: 'overviewGoalStageExploration',
        statusKey: 'overviewGoalStatusRunning',
        tone: OverviewTone.info,
        taskTitleKey: 'taskExplore',
        taskSuffix: '123',
        updatedAt: '2026.09.05 15:19:20',
      ),
      OverviewGoalData(
        titleKey: 'overviewGoalSoulCollection',
        progress: '24 / 50',
        stageKey: 'overviewGoalStageStamina',
        statusKey: 'overviewGoalStatusWaitingResource',
        tone: OverviewTone.warning,
        taskTitleKey: 'taskExplore',
        taskSuffix: '123',
        updatedAt: '2026.09.05 15:19:20',
      ),
      OverviewGoalData(
        titleKey: 'overviewGoalCharacterTraining',
        progress: '36 / 60',
        stageKey: 'overviewGoalStageSkill',
        statusKey: 'overviewGoalStatusInProgress',
        tone: OverviewTone.success,
        taskTitleKey: 'taskExplore',
        taskSuffix: '123',
        updatedAt: '2026.09.05 15:19:20',
      ),
      OverviewGoalData(
        titleKey: 'overviewGoalScrollTask',
        progress: '2 / 50',
        stageKey: 'overviewGoalStagePreparation',
        statusKey: 'overviewGoalStatusNotStarted',
        tone: OverviewTone.muted,
        taskTitleKey: 'taskExplore',
        taskSuffix: '123',
        updatedAt: '2026.09.05 15:19:20',
      ),
      OverviewGoalData(
        titleKey: 'overviewGoalSoulTeam',
        titleSuffix: '123',
        progress: '75 / 100',
        stageKey: 'overviewGoalStageGold',
        statusKey: 'overviewGoalStatusInProgress',
        tone: OverviewTone.success,
        taskTitleKey: 'taskExplore',
        taskSuffix: '123',
        updatedAt: '2026.09.05 15:19:20',
      ),
    ],
  );
}
