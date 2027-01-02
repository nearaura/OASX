import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/console/console_instance.dart';
import 'package:oasx/ui/common/component/status_chip.dart';
import 'package:oasx/ui/common/style/style_gap.dart';
import 'package:oasx/ui/common/surfaces/theme_surface.dart';
import 'package:oasx/ui/home/console/console_preview.dart';
import 'package:oasx/ui/themes/interaction/pressable.dart';
import 'package:oasx/ui/themes/theme.dart';

class ConsoleCard extends StatefulWidget {
  const ConsoleCard({super.key, required this.instance, required this.onOpen});

  final ConsoleInstance instance;
  final VoidCallback onOpen;

  @override
  State<ConsoleCard> createState() => _ConsoleCardState();
}

class _ConsoleCardState extends State<ConsoleCard> {
  bool _hovered = false;

  void _setHovered(bool value) {
    if (_hovered == value) return;
    setState(() => _hovered = value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = OasxThemeStyle.of(context);
    final instance = widget.instance;
    final content =
        [
          ConsolePreview(instance: instance).aspectRatio(aspectRatio: 16 / 9),
          [
                _ConsoleCardHeader(instance: instance),
                const SizedBox(height: 8),
                _ConsoleMeta(instance: instance),
              ]
              .column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                spacing: 0,
              )
              .padding(const EdgeInsets.fromLTRB(12, 10, 12, 12)),
        ].column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
        );

    final card = ThemeSurface(
      margin: EdgeInsets.zero,
      child: style.clipFor(style.cardRadius, content),
    );
    final hoverBorder = DecoratedBox(
      decoration: ShapeDecoration(
        shape: style.cardShape(theme.colorScheme.primary, 1.5),
      ),
    );

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => _setHovered(true),
      onExit: (_) => _setHovered(false),
      child: Pressable(
        onTap: widget.onOpen,
        semanticLabel: 'consoleOpenInstance'.tr().replaceAll(
          '{instance}',
          instance.id,
        ),
        child: AnimatedScale(
          scale: _hovered ? 1.015 : 1,
          duration: AppMotion.of(context, AppMotion.quick),
          curve: AppMotion.std,
          child: [
            card,
            AnimatedOpacity(
              key: ValueKey('console-hover-overlay-${instance.id}'),
              opacity: _hovered ? 1 : 0,
              duration: AppMotion.of(context, AppMotion.press),
              child: IgnorePointer(child: hoverBorder),
            ).positioned(left: 0, top: 0, right: 0, bottom: 0),
          ].stack(),
        ),
      ),
    );
  }
}

class _ConsoleCardHeader extends StatelessWidget {
  const _ConsoleCardHeader({required this.instance});

  final ConsoleInstance instance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final task = instance.currentTaskKey?.tr() ?? '—';
    final queue = instance.connected ? '${instance.queueCount}' : '—';
    return [
      _ConsoleDeviceAvatar(instance: instance),
      const SizedBox(width: 10),
      [
            Text(
              instance.id,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium!.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              task,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall!.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ]
          .column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
          )
          .expandedFlex(),
      const SizedBox(width: 8),
      [
        StatusChip(
          tone: instance.connected ? StatusTone.ok : StatusTone.idle,
          label: instance.connected
              ? 'consoleConnected'.tr()
              : 'consoleDisconnected'.tr(),
        ),
        const SizedBox(height: 3),
        Text(
          '${'consoleQueue'.tr()} $queue',
          maxLines: 1,
          style: AppType.tabular(
            theme.textTheme.labelSmall!.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      ].column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
      ),
    ].row(crossAxisAlignment: CrossAxisAlignment.center);
  }
}

class _ConsoleDeviceAvatar extends StatelessWidget {
  const _ConsoleDeviceAvatar({required this.instance});

  final ConsoleInstance instance;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CircleAvatar(
      key: ValueKey('console-device-avatar-${instance.id}'),
      radius: 16,
      backgroundColor: scheme.primaryContainer,
      child: Icon(
        Icons.smartphone_rounded,
        size: 17,
        color: scheme.onPrimaryContainer,
      ),
    );
  }
}

class _ConsoleMeta extends StatelessWidget {
  const _ConsoleMeta({required this.instance});

  final ConsoleInstance instance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final style = theme.textTheme.bodySmall!.copyWith(
      color: scheme.onSurfaceVariant,
    );
    return [
      [
        Text(
          instance.device,
          key: ValueKey('console-meta-device-${instance.id}'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style,
        ).flex(),
        Text(' · ', style: style),
        Text(
          instance.deviceAddress,
          key: ValueKey('console-meta-address-${instance.id}'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style,
        ).flex(),
      ].row(mainAxisSize: MainAxisSize.min).expandedFlex(),
      Text(
        ' · ${instance.region}',
        key: ValueKey('console-meta-region-${instance.id}'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.right,
        style: style,
      ),
    ].row(crossAxisAlignment: CrossAxisAlignment.center);
  }
}
