import 'package:flutter/material.dart';

class ArgsButton extends StatelessWidget {
  const ArgsButton({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.enabled,
  });

  final String label;
  final Object? value;
  final ValueChanged<Object?> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final selected = value == true;
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      child: OutlinedButton.icon(
        onPressed: enabled ? () => onChanged(!selected) : null,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 32),
          visualDensity: const VisualDensity(vertical: 0.5),
          tapTargetSize: MaterialTapTargetSize.padded,
          backgroundColor: selected ? colors.secondaryContainer : null,
          foregroundColor: selected ? colors.onSecondaryContainer : null,
          disabledBackgroundColor: selected
              ? colors.onSurface.withValues(alpha: 0.12)
              : null,
          side: selected ? BorderSide.none : null,
        ),
        icon: selected ? const Icon(Icons.check_rounded, size: 16) : null,
        label: Text(label),
      ),
    );
  }
}
