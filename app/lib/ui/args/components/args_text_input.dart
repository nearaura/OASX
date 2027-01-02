import 'package:flutter/material.dart';
import 'package:oasx/state/args/args/args_schema.dart';

class ArgsTextInput extends StatefulWidget {
  const ArgsTextInput({
    super.key,
    required this.field,
    required this.value,
    required this.onChanged,
    required this.enabled,
    this.multiline = false,
    this.onBlur,
  });

  final ArgsFieldSchema field;
  final Object? value;
  final ValueChanged<Object?> onChanged;
  final bool enabled;
  final bool multiline;
  final VoidCallback? onBlur;

  @override
  State<ArgsTextInput> createState() => _ArgsTextInputState();
}

class _ArgsTextInputState extends State<ArgsTextInput> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  bool _hadFocus = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _formatValue(widget.value));
    _focusNode = FocusNode()..addListener(_handleFocus);
  }

  void _handleFocus() {
    final hasFocus = _focusNode.hasFocus;
    if (_hadFocus && !hasFocus) widget.onBlur?.call();
    _hadFocus = hasFocus;
  }

  @override
  void didUpdateWidget(ArgsTextInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.field.key != oldWidget.field.key) {
      _controller.text = _formatValue(widget.value);
      return;
    }
    if (widget.value != oldWidget.value) {
      final text = _formatValue(widget.value);
      if (!_textMatchesValue(_controller.text, widget.value)) {
        _controller.text = text;
      }
    }
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_handleFocus)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    final field = widget.field;
    Object? value;
    if (field.isInteger) {
      final trimmed = text.trim();
      value = trimmed.isEmpty ? null : int.tryParse(trimmed) ?? text;
    } else if (field.isFloat) {
      final trimmed = text.trim();
      value = trimmed.isEmpty ? null : double.tryParse(trimmed) ?? text;
    } else {
      value = text;
    }
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    final field = widget.field;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final border = UnderlineInputBorder(
      borderSide: BorderSide(color: colors.outlineVariant),
    );
    return TextField(
      focusNode: _focusNode,
      controller: _controller,
      enabled: widget.enabled,
      maxLines: widget.multiline ? null : 1,
      minLines: widget.multiline ? 2 : null,
      keyboardType: field.isInteger || field.isFloat
          ? TextInputType.numberWithOptions(
              signed: true,
              decimal: field.isFloat,
            )
          : widget.multiline
          ? TextInputType.multiline
          : TextInputType.text,
      autocorrect: false,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: widget.enabled ? null : colors.onSurfaceVariant,
      ),
      onChanged: _onChanged,
      decoration: InputDecoration(
        isDense: true,
        filled: false,
        contentPadding: const EdgeInsets.symmetric(vertical: 8),
        border: border,
        enabledBorder: border,
        focusedBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: colors.primary, width: 2),
        ),
        disabledBorder: border,
      ),
    );
  }

  String _formatValue(Object? value) => value?.toString() ?? '';

  bool _textMatchesValue(String text, Object? value) {
    if (widget.field.isInteger) {
      final parsed = int.tryParse(text.trim());
      return parsed != null && value is num && parsed == value;
    }
    if (widget.field.isFloat) {
      final parsed = double.tryParse(text.trim());
      return parsed != null && value is num && parsed == value;
    }
    return text == (value?.toString() ?? '');
  }
}
