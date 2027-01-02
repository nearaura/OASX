import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/instance_state.dart';
import 'package:oasx/state/overview/overview_details_state.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/ui/common/style/style_gap.dart';
import 'package:oasx/ui/common/surfaces/theme_surface.dart';
import 'package:oasx/ui/overview/overview_log_panel.dart';
import 'package:oasx/ui/overview/overview_preview.dart';
import 'package:oasx/ui/overview/overview_toolbar_style.dart';
import 'package:oasx/ui/themes/semantic_colors.dart';

class OverviewSolanaPanel extends ConsumerWidget {
  const OverviewSolanaPanel({
    super.key,
    required this.instanceId,
    required this.overview,
    required this.actions,
  });

  final String instanceId;
  final OverviewState overview;
  final InstanceOverview actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(overviewDetailsProvider(instanceId));
    final layout = ref.watch(
      settingsProvider.select(
        (settings) =>
            (order: settings.overviewOrder, hidden: settings.overviewHidden),
      ),
    );
    final settings = ref.read(settingsProvider.notifier);
    final entries = overviewLogEntries(instanceId, overview);
    final picInColumn =
        layout.order.isNotEmpty && layout.order.first == OverviewRegion.pic;
    final rightRegions = [
      for (final region in layout.order)
        if (!layout.hidden.contains(region) &&
            !(region == OverviewRegion.pic && picInColumn))
          region,
    ];
    final content = rightRegions.isEmpty
        ? ThemeSurface(
            key: const ValueKey('overview-solana-empty'),
            margin: EdgeInsets.zero,
            child: SizedBox.expand(
              child: Text(
                'overviewNoRegions'.tr(),
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: OasxColors.of(context).textTertiary),
              ).center(),
            ),
          )
        : CustomScrollView(
            key: const ValueKey('overview-solana-dashboard'),
            slivers: [
              for (var index = 0; index < rightRegions.length; index++) ...[
                if (index > 0)
                  const SliverToBoxAdapter(child: SizedBox(height: 10)),
                _regionSliver(
                  context,
                  rightRegions[index],
                  details,
                  fillLog: index == rightRegions.length - 1,
                ),
              ],
            ],
          );
    return [
      _SolanaToolbar(
        entries: entries,
        overview: overview,
        actions: actions,
        order: layout.order,
        hidden: layout.hidden,
        onToggle: settings.toggleOverviewRegion,
        onMove: settings.moveOverviewRegion,
      ),
      const SizedBox(height: 10),
      content.expandedFlex(),
    ].column(
      key: const ValueKey('overview-solana'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
    );
  }

  Widget _section(
    BuildContext context,
    OverviewRegion region,
    OverviewDetailsData details,
  ) => switch (region) {
    OverviewRegion.pic => OverviewPreview(instanceId: instanceId),
    OverviewRegion.currentTask => _MetricSection(metrics: details.metrics),
    OverviewRegion.gameResources => _ResourceSection(
      resources: details.resources,
    ),
    OverviewRegion.goals => _GoalSection(goals: details.goals),
    OverviewRegion.logs => OverviewLogPanel(
      key: const ValueKey('overview-solana-logs'),
      instanceId: instanceId,
      overview: overview,
      actions: actions,
      showHeader: false,
    ),
  };

  Widget _regionSliver(
    BuildContext context,
    OverviewRegion region,
    OverviewDetailsData details, {
    required bool fillLog,
  }) {
    if (region != OverviewRegion.logs) {
      return SliverToBoxAdapter(child: _section(context, region, details));
    }
    final logs = _section(context, region, details);
    if (!fillLog) {
      return SliverToBoxAdapter(
        child: logs.sizedBox(height: _solanaLogMinHeight),
      );
    }
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final remaining =
            constraints.viewportMainAxisExtent -
            constraints.precedingScrollExtent;
        final height = remaining > _solanaLogMinHeight
            ? remaining
            : _solanaLogMinHeight;
        return SliverToBoxAdapter(child: logs.sizedBox(height: height));
      },
    );
  }
}

const _solanaLogMinHeight = 260.0;

class _SolanaToolbar extends StatelessWidget {
  const _SolanaToolbar({
    required this.entries,
    required this.overview,
    required this.actions,
    required this.order,
    required this.hidden,
    required this.onToggle,
    required this.onMove,
  });

  final List<OverviewLogEntry> entries;
  final OverviewState overview;
  final InstanceOverview actions;
  final List<OverviewRegion> order;
  final Set<OverviewRegion> hidden;
  final ValueChanged<OverviewRegion> onToggle;
  final void Function(OverviewRegion from, OverviewRegion to) onMove;

  @override
  Widget build(BuildContext context) {
    return ThemeSurface(
      key: const ValueKey('overview-solana-toolbar'),
      margin: EdgeInsets.zero,
      child:
          [
                [
                      for (final region in order)
                        _RegionIcon(
                          region: region,
                          hidden: hidden.contains(region),
                          order: order,
                          onToggle: onToggle,
                          onMove: onMove,
                        ),
                    ]
                    .row(mainAxisSize: MainAxisSize.min)
                    .fittedBox(fit: BoxFit.scaleDown)
                    .flex(flex: order.length),
                OverviewLogActions(
                  entries: entries,
                  overview: overview,
                  actions: actions,
                  followIcons: (
                    on: Icons.pause_circle_outline_rounded,
                    off: Icons.play_circle_outline_rounded,
                  ),
                ).fittedBox(fit: BoxFit.scaleDown).flex(flex: 3),
              ]
              .row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                spacing: 8,
              )
              .paddingSymmetric(horizontal: 8)
              .sizedBox(height: 50),
    );
  }
}

class _RegionIcon extends StatelessWidget {
  const _RegionIcon({
    required this.region,
    required this.hidden,
    required this.order,
    required this.onToggle,
    required this.onMove,
  });

  final OverviewRegion region;
  final bool hidden;
  final List<OverviewRegion> order;
  final ValueChanged<OverviewRegion> onToggle;
  final void Function(OverviewRegion from, OverviewRegion to) onMove;

  @override
  Widget build(BuildContext context) {
    final label = _regionLabel(region);
    final icon = switch (region) {
      OverviewRegion.pic => Icons.screenshot_monitor_outlined,
      OverviewRegion.currentTask => Icons.pending_actions_outlined,
      OverviewRegion.gameResources => Icons.inventory_2_outlined,
      OverviewRegion.goals => Icons.track_changes_outlined,
      OverviewRegion.logs => Icons.feed_outlined,
    };
    final shown = !hidden;
    final state = (shown ? 'overviewRegionShown' : 'overviewRegionHidden').tr();
    final tooltip = '$label · $state';
    final colorScheme = Theme.of(context).colorScheme;
    final color = overviewToolbarToggleColor(context, on: shown);
    final index = order.indexOf(region);
    final previous = index > 0 ? order[index - 1] : null;
    final next = index >= 0 && index < order.length - 1
        ? order[index + 1]
        : null;
    final tile = Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        hint: 'overviewDragToReorder'.tr(),
        customSemanticsActions: {
          if (previous != null)
            CustomSemanticsAction(label: 'overviewMoveRegionUp'.tr()): () =>
                onMove(region, previous),
          if (next != null)
            CustomSemanticsAction(label: 'overviewMoveRegionDown'.tr()): () =>
                onMove(region, next),
        },
        child: IconButton(
          key: ValueKey('overview-region-${region.name}'),
          style: overviewToolbarButtonStyle,
          color: color,
          isSelected: shown,
          onPressed: () => onToggle(region),
          icon: Icon(icon),
        ),
      ),
    );
    return DragTarget<OverviewRegion>(
      onWillAcceptWithDetails: (details) => details.data != region,
      onAcceptWithDetails: (details) => onMove(details.data, region),
      builder: (context, candidates, _) => AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        decoration: BoxDecoration(
          color: candidates.isEmpty
              ? Colors.transparent
              : color.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Draggable<OverviewRegion>(
          data: region,
          feedback: Material(
            color: Colors.transparent,
            child:
                IconTheme(
                      data: IconThemeData(size: 22, color: color),
                      child: Icon(icon),
                    )
                    .center()
                    .sizedBox(width: 40, height: 40)
                    .decoratedBox(
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        shape: BoxShape.circle,
                        boxShadow: const [
                          BoxShadow(
                            color: Color.fromRGBO(0, 0, 0, .18),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                    ),
          ),
          childWhenDragging: tile.opacity(.35),
          child: tile,
        ),
      ),
    );
  }
}

String _regionLabel(OverviewRegion region) => switch (region) {
  OverviewRegion.pic => 'overviewPreview'.tr(),
  OverviewRegion.currentTask => 'overviewCurrentTask'.tr(),
  OverviewRegion.gameResources => 'overviewResources'.tr(),
  OverviewRegion.goals => 'overviewGoals'.tr(),
  OverviewRegion.logs => 'overviewLogs'.tr(),
};

class _MetricSection extends StatelessWidget {
  const _MetricSection({required this.metrics});

  final List<OverviewMetricData> metrics;

  @override
  Widget build(BuildContext context) {
    return ThemeSurface(
      key: const ValueKey('overview-solana-metrics'),
      margin: EdgeInsets.zero,
      child: metrics.isEmpty
          ? _emptyCardBody(context, 'overviewNoMetrics'.tr())
          : LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 500 ? 3 : 2;
                const gap = 12.0;
                final width =
                    (constraints.maxWidth - gap * (columns - 1)) / columns;
                return [
                  for (final metric in metrics)
                    _MetricTile(
                      value: metric.valueKey?.tr() ?? metric.value,
                      label: metric.labelKey.tr(),
                      freshness: _freshness(metric.age, metric.justNow),
                      dot: _toneColor(context, metric.tone),
                      progress: metric.progress,
                    ).sizedBox(width: width),
                ].toWrap(spacing: gap, runSpacing: 10);
              },
            ).padding(const EdgeInsets.symmetric(horizontal: 18, vertical: 8)),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.value,
    required this.label,
    required this.freshness,
    required this.dot,
    required this.progress,
  });

  final String value;
  final String label;
  final String? freshness;
  final Color dot;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return [
      [
        const SizedBox.shrink().container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            height: 1.15,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ).expandedFlex(),
      ].row(),
      const SizedBox(height: 2),
      Text(
        freshness == null ? label : '$label · $freshness',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall?.copyWith(
          color: OasxColors.of(context).textTertiary,
          height: 1.2,
        ),
      ),
      const SizedBox(height: 6),
      LinearProgressIndicator(
        value: progress,
        minHeight: 3,
        backgroundColor: scheme.outlineVariant.withValues(alpha: .35),
        color: scheme.primary,
      ).clipRRect(borderRadius: BorderRadius.circular(999)),
    ].column(crossAxisAlignment: CrossAxisAlignment.start);
  }
}

class _ResourceSection extends StatelessWidget {
  const _ResourceSection({required this.resources});

  final List<OverviewResourceData> resources;

  @override
  Widget build(BuildContext context) {
    return ThemeSurface(
      key: const ValueKey('overview-solana-resources'),
      margin: EdgeInsets.zero,
      child: resources.isEmpty
          ? _emptyCardBody(context, 'overviewNoResources'.tr())
          : LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 520 ? 4 : 2;
                const gap = 12.0;
                final width =
                    (constraints.maxWidth - gap * (columns - 1)) / columns;
                return [
                  for (final resource in resources)
                    _ResourceTile(
                      icon: resource.icon,
                      value: resource.valueKey?.tr() ?? resource.value,
                      limit: resource.limit,
                      label: resource.labelKey.tr(),
                      freshness: _freshness(resource.age, resource.justNow),
                    ).sizedBox(width: width),
                ].toWrap(spacing: gap, runSpacing: 10);
              },
            ).padding(const EdgeInsets.symmetric(horizontal: 18, vertical: 10)),
    );
  }
}

class _ResourceTile extends StatelessWidget {
  const _ResourceTile({
    required this.icon,
    required this.value,
    required this.limit,
    required this.label,
    required this.freshness,
  });

  final String icon;
  final String value;
  final String? limit;
  final String label;
  final String? freshness;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tertiary = OasxColors.of(context).textTertiary;
    return [
      Image.asset(
        'assets/item_icons/$icon',
        width: 18,
        height: 18,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      ),
      const SizedBox(width: 10),
      [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: value,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.15,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (limit != null)
                TextSpan(
                  text: ' / $limit',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: tertiary,
                    height: 1.2,
                  ),
                ),
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          freshness == null ? label : '$label · $freshness',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: tertiary,
            height: 1.2,
          ),
        ),
      ].column(crossAxisAlignment: CrossAxisAlignment.start).expandedFlex(),
    ].row(crossAxisAlignment: CrossAxisAlignment.start);
  }
}

class _GoalSection extends StatelessWidget {
  const _GoalSection({required this.goals});

  final List<OverviewGoalData> goals;

  @override
  Widget build(BuildContext context) {
    return ThemeSurface(
      key: const ValueKey('overview-solana-goals'),
      margin: EdgeInsets.zero,
      child: goals.isEmpty
          ? _emptyCardBody(context, 'overviewNoGoals'.tr())
          : LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 560
                    ? 3
                    : constraints.maxWidth >= 340
                    ? 2
                    : 1;
                final width = constraints.maxWidth / columns;
                return [
                  for (final (index, goal) in goals.indexed)
                    _GoalTile(
                      title: goal.titleSuffix == null
                          ? goal.titleKey.tr()
                          : '${goal.titleKey.tr()}@${goal.titleSuffix}',
                      progress: goal.progress,
                      stage: goal.stageKey.tr(),
                      status: goal.statusKey.tr(),
                      dot: _toneColor(context, goal.tone),
                      task: goal.taskSuffix == null
                          ? goal.taskTitleKey.tr()
                          : '${goal.taskTitleKey.tr()}@${goal.taskSuffix}',
                      updatedAt: goal.updatedAt,
                      firstColumn: index % columns == 0,
                      firstRow: index < columns,
                    ).sizedBox(width: width),
                ].toWrap();
              },
            ),
    );
  }
}

class _GoalTile extends StatelessWidget {
  const _GoalTile({
    required this.title,
    required this.progress,
    required this.stage,
    required this.status,
    required this.dot,
    required this.task,
    required this.updatedAt,
    required this.firstColumn,
    required this.firstRow,
  });

  final String title;
  final String progress;
  final String stage;
  final String status;
  final Color dot;
  final String task;
  final String updatedAt;
  final bool firstColumn;
  final bool firstRow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tertiary = OasxColors.of(context).textTertiary;
    final borderColor = scheme.outlineVariant.withValues(alpha: .55);
    final valueStyle = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurface,
      height: 1.2,
    );
    final mutedStyle = theme.textTheme.bodySmall?.copyWith(
      color: tertiary,
      height: 1.2,
    );
    return [
          [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
                height: 1.2,
              ),
            ).expandedFlex(),
            const SizedBox(width: 8),
            const SizedBox.shrink().container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              status,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.2,
              ),
            ).constrainedBox(constraints: const BoxConstraints(maxWidth: 80)),
          ].row(crossAxisAlignment: CrossAxisAlignment.center),
          const SizedBox(height: 2),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'overviewGoalProgressLabel'.tr(),
                  style: mutedStyle,
                ),
                TextSpan(text: progress, style: valueStyle),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'overviewGoalStageLabel'.tr(),
                  style: mutedStyle,
                ),
                TextSpan(text: stage, style: valueStyle),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          [
            Text(
              task,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: mutedStyle,
            ).expandedFlex(),
            const SizedBox(width: 8),
            Text(
              updatedAt,
              style: mutedStyle?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ].row(),
        ]
        .column(crossAxisAlignment: CrossAxisAlignment.start)
        .container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
          decoration: BoxDecoration(
            border: Border(
              left: firstColumn
                  ? BorderSide.none
                  : BorderSide(color: borderColor),
              top: firstRow ? BorderSide.none : BorderSide(color: borderColor),
            ),
          ),
        );
  }
}

String? _freshness(Duration? age, bool justNow) {
  if (justNow) return 'overviewFreshnessJustNow'.tr();
  if (age == null) return null;
  if (age.inMinutes < 60) {
    return 'overviewFreshnessMinutesAgo'.tr().replaceAll(
      '{minutes}',
      '${age.inMinutes}',
    );
  }
  return 'overviewFreshnessHoursAgo'.tr().replaceAll(
    '{hours}',
    '${age.inHours}',
  );
}

Color _toneColor(BuildContext context, OverviewTone tone) {
  final colors = OasxColors.of(context);
  final scheme = Theme.of(context).colorScheme;
  return switch (tone) {
    OverviewTone.neutral => scheme.onSurface,
    OverviewTone.primary => scheme.primary,
    OverviewTone.warning => colors.warning,
    OverviewTone.danger => colors.danger,
    OverviewTone.info => colors.info,
    OverviewTone.success => colors.success,
    OverviewTone.muted => scheme.outline,
  };
}

Widget _emptyCardBody(BuildContext context, String message) => Text(
  message,
  style: Theme.of(context).textTheme.bodyMedium
      ?.copyWith(color: OasxColors.of(context).textTertiary),
).center().sizedBox(height: 96);
