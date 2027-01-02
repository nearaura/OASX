import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/args/args/args_schema.dart';

class ArgsUnknownField extends StatelessWidget {
  const ArgsUnknownField({super.key, required this.field, required this.value});

  final ArgsFieldSchema field;
  final Object? value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rawType = field.rawType ?? field.type;
    final rawInput = field.rawInput ?? field.input;
    final type = rawInput == null || rawInput.isEmpty
        ? rawType
        : '$rawType/$rawInput';
    return [
      Text(
        'argsFixtureUnknownControl'.tr().replaceAll('{type}', type),
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.error,
        ),
      ),
      Text(value?.toString() ?? '—', style: theme.textTheme.bodyMedium),
    ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 4);
  }
}
