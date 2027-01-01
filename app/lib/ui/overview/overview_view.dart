import 'dart:math' as math;

import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/instance_state.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/ui/common/layout/window_layout.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/common/surfaces/theme_surface.dart';
import 'package:oasx/ui/overview/overview_log_panel.dart';
import 'package:oasx/ui/overview/overview_preview.dart';
import 'package:oasx/ui/overview/overview_solana_panel.dart';
import 'package:oasx/ui/overview/overview_task_panel.dart';
import 'package:oasx/ui/themes/app_icons.dart';

@RoutePage(name: 'OverviewRoute')
class OverviewView extends ConsumerWidget {
  const OverviewView({super.key});

  static const path = 'instances/:instanceId/overview';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      id: 'overview',
      label: 'menuOverview',
    ),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(l10nRevisionProvider);
    final instanceId = context.routeData.params.getString('instanceId');
    if (!instanceTasks.containsKey(instanceId)) {
      return Text('overviewInstanceNotFound'.tr()).center();
    }

    final provider = instanceOverviewProvider(instanceId);
    final overview = ref.watch(provider);
    final actions = ref.read(provider.notifier);
    final overviewSettings = ref.watch(
      settingsProvider.select(
        (settings) => (
          style: settings.overviewStyle,
          order: settings.overviewOrder,
          hidden: settings.overviewHidden,
        ),
      ),
    );
    final showInlinePreview =
        overviewSettings.style == OverviewStyle.solana &&
        overviewSettings.order.isNotEmpty &&
        overviewSettings.order.first == OverviewRegion.pic &&
        !overviewSettings.hidden.contains(OverviewRegion.pic);
    final taskPanel = OverviewTaskPanel(
      instanceId: instanceId,
      overview: overview,
      actions: actions,
      footer: showInlinePreview
          ? OverviewPreview(instanceId: instanceId)
          : null,
    );
    final rightPanel = switch (overviewSettings.style) {
      OverviewStyle.oasx => OverviewLogPanel(
        instanceId: instanceId,
        overview: overview,
        actions: actions,
      ),
      OverviewStyle.solana => OverviewSolanaPanel(
        instanceId: instanceId,
        overview: overview,
        actions: actions,
      ),
    };
    if (WindowLayout.forSize(MediaQuery.sizeOf(context)) ==
        WindowLayout.narrow) {
      return _PanelPager(
        initialPanel: overview.panel,
        onChanged: actions.selectPanel,
        panels: [
          taskPanel,
          ThemeSurface(
            margin: EdgeInsets.zero,
            child: [
              Text('overviewLiveView'.tr()).paddingAll(8),
              <Widget>[
                const Icon(AppIcons.imageBroken, size: 32),
                const SizedBox(height: 8),
                Text('overviewNoSignal'.tr()),
              ].column(mainAxisSize: MainAxisSize.min).center().expandedFlex(),
            ].column(),
          ),
          rightPanel,
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return [
              taskPanel.sizedBox(
                width: math.min(
                  280,
                  math.max(0, (constraints.maxWidth - 30) * .46),
                ),
              ),
              const SizedBox(width: 10),
              rightPanel.expandedFlex(),
            ]
            .row(crossAxisAlignment: CrossAxisAlignment.stretch)
            .padding(const EdgeInsets.fromLTRB(10, 0, 10, 10));
      },
    );
  }
}

class _PanelPager extends StatefulWidget {
  const _PanelPager({
    required this.initialPanel,
    required this.onChanged,
    required this.panels,
  });

  final int initialPanel;
  final ValueChanged<int> onChanged;
  final List<Widget> panels;

  @override
  State<_PanelPager> createState() => _PanelPagerState();
}

class _PanelPagerState extends State<_PanelPager> {
  late final PageController _controller = PageController(
    initialPage: widget.initialPanel,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return [
      [
        for (var i = 0; i < widget.panels.length; i++)
          Semantics(
            selected: i == widget.initialPanel,
            child: IconButton(
              tooltip: 'overviewPanelTooltip'
                  .tr()
                  .replaceAll('{index}', '${i + 1}')
                  .replaceAll('{total}', '${widget.panels.length}'),
              onPressed: () => _controller.jumpToPage(i),
              icon: const SizedBox.shrink().container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: i == widget.initialPanel
                      ? colors.primary
                      : colors.outlineVariant,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
      ].row(mainAxisAlignment: MainAxisAlignment.center),
      PageView.builder(
        key: const ValueKey('overview-panels'),
        controller: _controller,
        onPageChanged: widget.onChanged,
        itemCount: widget.panels.length,
        itemBuilder: (context, index) => widget.panels[index].padding(
          const EdgeInsets.fromLTRB(8, 0, 8, 10),
        ),
      ).expandedFlex(),
    ].column();
  }
}
