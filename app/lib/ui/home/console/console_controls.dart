import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/common/component/fluid_bits.dart';
import 'package:oasx/ui/common/component/segmented_pill.dart';
import 'package:oasx/ui/common/style/style_gap.dart';
import 'package:oasx/ui/themes/theme.dart';
import 'package:oasx/ui/ui_state/console/console_view_state.dart';

class ConsoleControls extends ConsumerWidget {
  const ConsoleControls({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(l10nRevisionProvider);
    final state = ref.watch(consoleViewStateProvider);
    final controller = ref.read(consoleViewStateProvider.notifier);
    return [
      _ConsoleLayoutSwitch(
        density: state.density,
        onChanged: controller.setDensity,
      ),
      _ConsoleZoomControl(
        zoomPercent: state.zoomPercent,
        onZoomOut: state.canZoomOut ? controller.zoomOut : null,
        onZoomIn: state.canZoomIn ? controller.zoomIn : null,
        onZoomReset: controller.resetZoom,
      ),
      const _ConsoleRefreshRate(),
    ].toWrap(
      spacing: 4,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
    );
  }
}

class _ConsoleLayoutSwitch extends StatelessWidget {
  const _ConsoleLayoutSwitch({required this.density, required this.onChanged});

  final ConsoleDensity density;
  final ValueChanged<ConsoleDensity> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedPill<ConsoleDensity>(
      segments: [
        PillSegment(
          ConsoleDensity.compact,
          'consoleLayoutCompact'.tr(),
          icon: Icons.density_small,
          key: const ValueKey('console-layout-compact'),
        ),
        PillSegment(
          ConsoleDensity.standard,
          'consoleLayoutStandard'.tr(),
          icon: Icons.density_medium,
          key: const ValueKey('console-layout-standard'),
        ),
        PillSegment(
          ConsoleDensity.comfortable,
          'consoleLayoutComfortable'.tr(),
          icon: Icons.density_large,
          key: const ValueKey('console-layout-comfortable'),
        ),
      ],
      selected: density,
      onChanged: onChanged,
    ).sizedBox(width: 94);
  }
}

class _ConsoleZoomControl extends StatelessWidget {
  const _ConsoleZoomControl({
    required this.zoomPercent,
    required this.onZoomOut,
    required this.onZoomIn,
    required this.onZoomReset,
  });

  final int zoomPercent;
  final VoidCallback? onZoomOut;
  final VoidCallback? onZoomIn;
  final VoidCallback onZoomReset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return _ConsoleTrack(
      children: [
        _ConsoleIconButton(
          key: const ValueKey('console-zoom-out'),
          tooltip: 'consoleZoomOut'.tr(),
          icon: Icons.remove_rounded,
          onPressed: onZoomOut,
        ),
        Tooltip(
          message: 'consoleZoomReset'.tr(),
          child: TextButton(
            key: const ValueKey('console-zoom-reset'),
            onPressed: onZoomReset,
            style: TextButton.styleFrom(
              fixedSize: const Size(42, 30),
              minimumSize: const Size(42, 30),
              maximumSize: const Size(42, 30),
              padding: EdgeInsets.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: const StadiumBorder(),
              foregroundColor: scheme.onSurface,
            ),
            child: RollingCount(
              '$zoomPercent%',
              style: AppType.tabular(
                theme.textTheme.labelSmall!.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
        _ConsoleIconButton(
          key: const ValueKey('console-zoom-in'),
          tooltip: 'consoleZoomIn'.tr(),
          icon: Icons.add_rounded,
          onPressed: onZoomIn,
        ),
      ],
    );
  }
}

class _ConsoleRefreshRate extends StatelessWidget {
  const _ConsoleRefreshRate();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final label =
        Text(
              'consoleFramesPerSecond'.tr(),
              style: theme.textTheme.labelSmall!.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            )
            .padding(const EdgeInsets.symmetric(horizontal: 6, vertical: 6))
            .decoratedBox(
              key: const ValueKey('console-refresh-rate'),
              decoration: ShapeDecoration(
                color: scheme.surfaceContainerHighest,
                shape: const StadiumBorder(),
              ),
            );
    return Tooltip(message: 'consoleRefreshRate'.tr(), child: label);
  }
}

class _ConsoleTrack extends StatelessWidget {
  const _ConsoleTrack({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return children
        .row(mainAxisSize: MainAxisSize.min)
        .padding(const EdgeInsets.all(2))
        .decoratedBox(
          decoration: ShapeDecoration(
            color: scheme.surfaceContainerHighest,
            shape: const StadiumBorder(),
          ),
        );
  }
}

class _ConsoleIconButton extends StatelessWidget {
  const _ConsoleIconButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      style:
          IconButton.styleFrom(
            fixedSize: const Size.square(30),
            minimumSize: const Size.square(30),
            maximumSize: const Size.square(30),
            padding: EdgeInsets.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: const CircleBorder(),
          ).copyWith(
            foregroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.disabled)) {
                return scheme.onSurface.withValues(alpha: 0.38);
              }
              return scheme.onSurfaceVariant;
            }),
          ),
    );
  }
}
