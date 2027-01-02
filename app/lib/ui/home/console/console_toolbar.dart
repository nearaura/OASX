import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/console/console_state.dart';
import 'package:oasx/ui/common/component/fluid_bits.dart';
import 'package:oasx/ui/common/component/status_chip.dart';
import 'package:oasx/ui/common/style/style_gap.dart';
import 'package:oasx/ui/common/surfaces/theme_surface.dart';
import 'package:oasx/ui/home/console/console_controls.dart';
import 'package:oasx/ui/themes/theme.dart';

class ConsoleToolbar extends ConsumerWidget {
  const ConsoleToolbar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(l10nRevisionProvider);
    final summary = ref.watch(consoleSummaryProvider);
    return ThemeSurface(
      key: const ValueKey('console-toolbar'),
      margin: EdgeInsets.zero,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stats = _ConsoleStats(summary: summary);
          final wide = constraints.maxWidth >= 560;
          final controls = ConsoleControls(equalWidth: !wide);
          final content =
              (wide
                      ? [
                          stats,
                          const Spacer(),
                          controls,
                        ].row(crossAxisAlignment: CrossAxisAlignment.center)
                      : [stats, const SizedBox(height: 6), controls].column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                        ))
                  .padding(
                    EdgeInsets.symmetric(
                      horizontal: wide ? 12 : 8,
                      vertical: wide ? 0 : 6,
                    ),
                  );
          return wide ? content.sizedBox(height: 48) : content;
        },
      ),
    );
  }
}

class _ConsoleStats extends StatelessWidget {
  const _ConsoleStats({required this.summary});

  final ConsoleSummary summary;

  @override
  Widget build(BuildContext context) {
    return [
      _ConsoleStat(
        key: const ValueKey('console-summary-total'),
        value: summary.total,
        label: 'consoleInstances'.tr(),
      ),
      _ConsoleStat(
        key: const ValueKey('console-summary-connected'),
        value: summary.connected,
        label: 'consoleConnected'.tr(),
        tone: StatusTone.ok,
      ),
      _ConsoleStat(
        key: const ValueKey('console-summary-disconnected'),
        value: summary.disconnected,
        label: 'consoleDisconnected'.tr(),
        tone: StatusTone.idle,
      ),
    ].toWrap(
      spacing: 12,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
    );
  }
}

class _ConsoleStat extends StatelessWidget {
  const _ConsoleStat({
    super.key,
    required this.value,
    required this.label,
    this.tone,
  });

  final int value;
  final String label;
  final StatusTone? tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return [
      if (tone case final tone?) ...[
        StatusDot(tone: tone, size: 6),
        const SizedBox(width: 5),
      ],
      RollingCount(
        '$value',
        style: AppType.tabular(
          theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      const SizedBox(width: 4),
      Text(
        label,
        style: theme.textTheme.labelMedium!.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
    ].row(mainAxisSize: MainAxisSize.min);
  }
}
