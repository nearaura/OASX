import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/common/component/fluid_bits.dart';
import 'package:oasx/ui/common/component/segmented_pill.dart';
import 'package:oasx/ui/common/style/style_gap.dart';
import 'package:oasx/ui/themes/theme.dart';
import 'package:oasx/ui/ui_state/home/console_view_state.dart';

class ConsoleControls extends ConsumerWidget {
  const ConsoleControls({super.key, this.equalWidth = false});

  final bool equalWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(l10nRevisionProvider);
    final state = ref.watch(consoleViewStateProvider);
    final controller = ref.read(consoleViewStateProvider.notifier);
    final layoutSwitch = _ConsoleLayoutSwitch(
      alignment: state.alignment,
      onChanged: controller.setAlignment,
      expand: equalWidth,
    );
    final zoomControl = _ConsoleZoomControl(
      zoomPercent: state.zoomPercent,
      onZoomOut: state.canZoomOut ? controller.zoomOut : null,
      onZoomIn: state.canZoomIn ? controller.zoomIn : null,
      onZoomReset: controller.resetZoom,
    );
    final refreshRate = _ConsoleRefreshRate(fillWidth: equalWidth);
    if (equalWidth) {
      return [
        layoutSwitch.expandedFlex(),
        const SizedBox(width: 4),
        zoomControl.expandedFlex(),
        const SizedBox(width: 4),
        refreshRate.expandedFlex(),
      ].row(crossAxisAlignment: CrossAxisAlignment.center);
    }
    return [layoutSwitch, zoomControl, refreshRate].toWrap(
      spacing: 4,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
    );
  }
}

class _ConsoleLayoutSwitch extends StatelessWidget {
  const _ConsoleLayoutSwitch({
    required this.alignment,
    required this.onChanged,
    required this.expand,
  });

  final ConsoleAlignment alignment;
  final ValueChanged<ConsoleAlignment> onChanged;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    return SegmentedPill<ConsoleAlignment>(
      key: const ValueKey('console-layout-switch'),
      segments: [
        PillSegment(
          ConsoleAlignment.left,
          'consoleAlignLeft'.tr(),
          icon: Icons.format_align_left,
          key: const ValueKey('console-layout-left'),
        ),
        PillSegment(
          ConsoleAlignment.center,
          'consoleAlignCenter'.tr(),
          icon: Icons.format_align_center,
          key: const ValueKey('console-layout-center'),
        ),
        PillSegment(
          ConsoleAlignment.right,
          'consoleAlignRight'.tr(),
          icon: Icons.format_align_right,
          key: const ValueKey('console-layout-right'),
        ),
      ],
      selected: alignment,
      onChanged: onChanged,
      expand: expand,
    );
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
      key: const ValueKey('console-zoom-control'),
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
  const _ConsoleRefreshRate({this.fillWidth = false});

  final bool fillWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final label =
        Text(
              'consoleFramesPerSecond'.tr(),
              textAlign: TextAlign.center,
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
    return Tooltip(
      message: 'consoleRefreshRate'.tr(),
      child: fillWidth ? label.sizedBox(width: double.infinity) : label,
    );
  }
}

class _ConsoleTrack extends StatelessWidget {
  const _ConsoleTrack({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return children
        .row(mainAxisSize: MainAxisSize.min)
        .fittedBox(fit: BoxFit.scaleDown)
        .sizedBox(height: 30)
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
