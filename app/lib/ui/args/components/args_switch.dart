import 'package:flutter/material.dart';

class ArgsSwitch extends StatelessWidget {
  const ArgsSwitch({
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
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Transform.scale(
        scale: 0.68,
        alignment: AlignmentDirectional.centerStart,
        transformHitTests: false,
        child: Semantics(
          label: label,
          child: Switch(
            value: value == true,
            onChanged: enabled ? (next) => onChanged(next) : null,
          ),
        ),
      ),
    );
  }
}
