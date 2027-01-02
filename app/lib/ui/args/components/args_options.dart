import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/ui/args/components/args_option_display.dart';
import 'package:oasx/ui/common/style/style_gap.dart';
import 'package:oasx/ui/themes/motion.dart';

class ArgsOptionsControl extends StatelessWidget {
  const ArgsOptionsControl({
    super.key,
    required this.field,
    required this.value,
    required this.onChanged,
    required this.enabled,
  });

  final ArgsFieldSchema field;
  final Object? value;
  final ValueChanged<Object?> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final duration = AppMotion.of(context, AppMotion.quick);
    final selected = value is List ? value as List : const [];
    final options = argsOptionsForDisplay(field);
    if (options.isEmpty) return Text('argsFieldNoOptions'.tr());
    return [
      for (final option in options)
        FilterChip(
          label: _label(option),
          showCheckmark: false,
          side: BorderSide(color: colors.outlineVariant),
          chipAnimationStyle: ChipAnimationStyle(
            selectAnimation: AnimationStyle(duration: duration),
          ),
          selected: selected.any((item) => argsValueEquals(item, option.value)),
          onSelected: enabled
              ? (checked) {
                  final nextValues = <Object?>[...selected];
                  if (checked) {
                    nextValues.add(option.value);
                  } else {
                    nextValues.removeWhere(
                      (item) => argsValueEquals(item, option.value),
                    );
                  }
                  final ordered = <Object?>[
                    for (final candidate in field.options)
                      if (nextValues.any(
                        (item) => argsValueEquals(item, candidate.value),
                      ))
                        candidate.value,
                  ];
                  onChanged(ordered);
                }
              : null,
        ),
    ].toWrap(spacing: 8, runSpacing: 8);
  }

  Widget _label(ArgsOptionSchema option) {
    final icon = argsOptionIcon(option.icon);
    final text = Text(option.title, overflow: TextOverflow.ellipsis);
    if (icon == null) return text;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        icon,
        Flexible(child: text),
      ],
    );
  }
}
