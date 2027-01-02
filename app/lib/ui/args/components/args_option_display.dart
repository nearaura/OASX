import 'package:flutter/material.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/ui/args/common/args_icon.dart';

List<ArgsOptionSchema> argsOptionsForDisplay(ArgsFieldSchema field) {
  return [
    for (final option in field.options)
      if (!option.hidden) option,
  ];
}

Widget? argsOptionIcon(String? name) {
  final emoji = switch (name) {
    ':fire:' => '\u{1F525}',
    ':star:' => '\u{2B50}',
    ':sparkles:' => '\u{2728}',
    ':warning:' => '\u{26A0}\u{FE0F}',
    _ => null,
  };
  final icon = argsFieldIcon(name);
  return switch ((icon, emoji)) {
    (final data?, _) => Icon(data, size: 16),
    (_, final glyph?) => ExcludeSemantics(
      child: Text(glyph, style: const TextStyle(fontSize: 14)),
    ),
    _ => null,
  };
}
