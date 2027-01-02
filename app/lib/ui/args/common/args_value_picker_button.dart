import 'package:flutter/material.dart';
import 'package:oasx/ui/themes/motion.dart';
import 'package:oasx/ui/themes/typography.dart';

class ArgsValuePickerButton extends StatefulWidget {
  const ArgsValuePickerButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.tabularDigits = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool tabularDigits;

  @override
  State<ArgsValuePickerButton> createState() => _ArgsValuePickerButtonState();
}

class _ArgsValuePickerButtonState extends State<ArgsValuePickerButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final highlighted = widget.onPressed != null && _hovered;
    final textStyle = theme.textTheme.bodyLarge!;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton(
        onPressed: widget.onPressed,
        onHover: (hovered) => setState(() => _hovered = hovered),
        style: TextButton.styleFrom(
          foregroundColor: highlighted
              ? theme.colorScheme.primary
              : theme.colorScheme.onSurface,
          textStyle: widget.tabularDigits
              ? AppType.tabular(textStyle)
              : textStyle,
          padding: const EdgeInsetsDirectional.only(end: 12),
          alignment: AlignmentDirectional.centerStart,
          enabledMouseCursor: SystemMouseCursors.click,
        ),
        child: AnimatedScale(
          scale: highlighted ? 1.07 : 1,
          alignment: AlignmentDirectional.centerStart.resolve(
            Directionality.of(context),
          ),
          duration: AppMotion.of(context, AppMotion.quick),
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}
