import 'dart:math' as math;

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/console/console_state.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/ui/common/style/style_gap.dart';
import 'package:oasx/ui/common/surfaces/theme_surface.dart';
import 'package:oasx/ui/home/console/console_card.dart';
import 'package:oasx/ui/home/console/console_toolbar.dart';
import 'package:oasx/ui/ui_state/home/console_view_state.dart';

class ConsoleBoard extends ConsumerWidget {
  const ConsoleBoard({super.key});

  static const _baseWidth = 330.0;
  static const _gap = 16.0;
  static const _maxContentWidth = 1680.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(l10nRevisionProvider);
    final instances = ref.watch(consoleInstancesProvider);
    final alignment = ref.watch(
      consoleViewStateProvider.select((state) => state.alignment),
    );
    final zoomPercent = ref.watch(
      consoleViewStateProvider.select((state) => state.zoomPercent),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final edge = constraints.maxWidth >= 600 ? 24.0 : 16.0;
        final available = math.max(0.0, constraints.maxWidth - edge * 2);
        final contentWidth = math.min(available, _maxContentWidth);
        final maxColumns = math.max(1, math.min(4, instances.length));
        final baseColumns = math.max(
          1,
          math.min(
            maxColumns,
            ((contentWidth + _gap) / (_baseWidth + _gap)).floor(),
          ),
        );
        final wrapAlignment = switch (alignment) {
          ConsoleAlignment.left => WrapAlignment.start,
          ConsoleAlignment.center => WrapAlignment.center,
          ConsoleAlignment.right => WrapAlignment.end,
        };
        final fillWidth =
            (contentWidth - _gap * (baseColumns - 1)) / baseColumns;
        final cardWidth = math.min(fillWidth * zoomPercent / 100, contentWidth);

        final content = [
          const ConsoleToolbar(),
          if (instances.isEmpty)
            const _ConsoleEmpty().padding(const EdgeInsets.only(top: 12))
          else
            [
                  for (final instance in instances)
                    ConsoleCard(
                      key: ValueKey('console-card-${instance.id}'),
                      instance: instance,
                      onOpen: () => _openOverview(ref, instance.id),
                    ).sizedBox(width: cardWidth),
                ]
                .toWrap(
                  spacing: _gap,
                  runSpacing: _gap,
                  alignment: wrapAlignment,
                )
                .padding(const EdgeInsets.only(top: 12)),
        ].column(crossAxisAlignment: CrossAxisAlignment.stretch);

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(edge, 0, edge, 24),
          child: content
              .sizedBox(width: contentWidth)
              .align(alignment: Alignment.topCenter, heightFactor: 1),
        );
      },
    );
  }

  void _openOverview(WidgetRef ref, String instanceId) {
    ref
        .read(navigationProvider.notifier)
        .open('/app/instances/${Uri.encodeComponent(instanceId)}/overview');
  }
}

class _ConsoleEmpty extends StatelessWidget {
  const _ConsoleEmpty();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ThemeSurface(
      margin: EdgeInsets.zero,
      child:
          [
                Icon(
                  Icons.dns_outlined,
                  size: 32,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(height: 8),
                Text(
                  'consoleNoInstances'.tr(),
                  style: theme.textTheme.bodyMedium!.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ]
              .column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
              )
              .center()
              .padding(const EdgeInsets.symmetric(vertical: 36)),
    );
  }
}
