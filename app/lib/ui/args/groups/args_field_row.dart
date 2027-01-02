import 'dart:math';

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/ui/args/common/args_field_label.dart';
import 'package:oasx/ui/args/common/args_layout.dart';
import 'package:oasx/ui/args/components/args_field_control.dart';

class ArgsFieldRow extends StatelessWidget {
  const ArgsFieldRow({
    super.key,
    required this.field,
    required this.value,
    required this.onChanged,
    required this.enabled,
    required this.error,
    this.onReset,
    this.onBlur,
  });

  final ArgsFieldSchema field;
  final Object? value;
  final ValueChanged<Object?> onChanged;
  final bool enabled;
  final String? error;
  final VoidCallback? onReset;
  final VoidCallback? onBlur;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final editable = enabled && !field.readOnly;
    final label = ArgsFieldLabel(field: field, onReset: onReset);
    final control = buildArgsFieldControl(
      ArgsControlRequest(
        field: field,
        value: value,
        onChanged: onChanged,
        enabled: editable,
        onBlur: onBlur,
      ),
    );
    final controlColumn = [
      control,
      if (error != null)
        Text(
          error!,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.error,
          ),
        ),
    ].column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 6);
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= kArgsFieldRowWideMinWidth;
        if (wide) {
          final controlColumnWidth = min(
            constraints.maxWidth * 0.36,
            kArgsFieldControlMaxWidth,
          );
          return [
            label.expandedFlex(),
            controlColumn.sizedBox(width: controlColumnWidth),
          ].row(
            spacing: 48,
            crossAxisAlignment: field.type == 'InputArea'
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
          );
        }
        return [
          label,
          controlColumn
              .constrained(maxWidth: kArgsFieldControlMaxWidth)
              .align(alignment: AlignmentDirectional.centerStart),
        ].column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 14);
      },
    );
  }
}
