import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/ui/args/common/args_field_description.dart';
import 'package:oasx/ui/args/common/args_icon.dart';

class ArgsFieldLabel extends StatelessWidget {
  const ArgsFieldLabel({super.key, required this.field, this.onReset});

  final ArgsFieldSchema field;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final icon = argsFieldIcon(field.icon);
    final resetButton = onReset == null
        ? null
        : IconButton(
            onPressed: onReset,
            tooltip: 'argsFieldReset'.tr(),
            icon: Icon(
              Icons.restore_rounded,
              size: 14,
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.55),
            ),
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
          );
    return [
      [
        if (icon != null)
          Icon(
            icon,
            size: 18,
            color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
          ),
        Text(field.title, style: theme.textTheme.titleSmall).flex(),
        if (resetButton != null) resetButton,
      ].row(mainAxisSize: MainAxisSize.min, spacing: 4),
      if (field.description case final description?)
        ArgsFieldDescription(text: description),
    ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2);
  }
}
