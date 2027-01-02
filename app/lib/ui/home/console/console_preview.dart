import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/console/console_instance.dart';
import 'package:oasx/ui/common/component/status_chip.dart';

class ConsolePreview extends StatelessWidget {
  const ConsolePreview({super.key, required this.instance});

  final ConsoleInstance instance;

  static const _scrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xB3000000),
      Color(0x00000000),
      Color(0x00000000),
      Color(0x99000000),
    ],
    stops: [0, 0.28, 0.62, 1],
  );

  @override
  Widget build(BuildContext context) {
    if (!instance.connected) return const _ConsoleNoSignal();

    final theme = Theme.of(context);
    final overlayStyle = theme.textTheme.labelSmall!.copyWith(
      color: Colors.white,
      fontWeight: FontWeight.w700,
      shadows: const [Shadow(color: Colors.black54, blurRadius: 4)],
    );
    final time = instance.lastFrameAt;
    return [
      Image.asset(
        'assets/images/default-background.jpg',
        fit: BoxFit.cover,
        alignment: instance.previewAlignment,
      ),
      const DecoratedBox(decoration: BoxDecoration(gradient: _scrim)),
      [
        const StatusDot(tone: StatusTone.ok, size: 6),
        const SizedBox(width: 6),
        Text('overviewLiveView'.tr(), style: overlayStyle),
      ].row(mainAxisSize: MainAxisSize.min).positioned(left: 10, top: 8),
      if (time != null)
        [
          const Icon(Icons.schedule, size: 12, color: Colors.white),
          const SizedBox(width: 4),
          Text(time, style: overlayStyle),
        ].row(mainAxisSize: MainAxisSize.min).positioned(right: 10, bottom: 8),
    ].stack(fit: StackFit.expand);
  }
}

class _ConsoleNoSignal extends StatelessWidget {
  const _ConsoleNoSignal();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return [
          Icon(
            Icons.videocam_off_outlined,
            size: 32,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          Text(
            'overviewNoSignal'.tr(),
            style: theme.textTheme.labelMedium!.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ]
        .column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
        )
        .center()
        .decoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [scheme.surfaceContainerHighest, scheme.surfaceContainer],
            ),
          ),
        );
  }
}
