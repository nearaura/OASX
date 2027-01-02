import 'package:flutter/material.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/ui/args/components/args_button.dart';
import 'package:oasx/ui/args/components/args_cron_control.dart';
import 'package:oasx/ui/args/components/args_option.dart';
import 'package:oasx/ui/args/components/args_options.dart';
import 'package:oasx/ui/args/components/args_path_control.dart';
import 'package:oasx/ui/args/components/args_slider.dart';
import 'package:oasx/ui/args/components/args_switch.dart';
import 'package:oasx/ui/args/components/args_text_input.dart';
import 'package:oasx/ui/args/components/args_time_control.dart';
import 'package:oasx/ui/args/components/args_unknown_field.dart';

typedef ArgsControlBuilder = Widget Function(ArgsControlRequest request);

class ArgsControlRequest {
  const ArgsControlRequest({
    required this.field,
    required this.value,
    required this.onChanged,
    required this.enabled,
    this.onBlur,
  });

  final ArgsFieldSchema field;
  final Object? value;
  final ValueChanged<Object?> onChanged;
  final bool enabled;
  final VoidCallback? onBlur;
}

String argsControlKey(ArgsFieldSchema field) {
  final input = field.input;
  return input == null || input.isEmpty
      ? '${field.type}/'
      : '${field.type}/$input';
}

final Map<String, ArgsControlBuilder> argsControlBuilders = {
  'Input/int': (request) => _text(request),
  'Input/float': (request) => _text(request),
  'Input/str': (request) => _text(request),
  'Input/secret_str': (request) => _text(request),
  'Input/file': _path,
  'Input/path': _path,
  'InputArea/str': (request) => _text(request, multiline: true),
  'InputArea/secret_str': (request) => _text(request, multiline: true),
  'Slider/int': (request) => ArgsSlider(
    field: request.field,
    value: request.value,
    onChanged: request.onChanged,
    enabled: request.enabled,
  ),
  'Slider/float': (request) => ArgsSlider(
    field: request.field,
    value: request.value,
    onChanged: request.onChanged,
    enabled: request.enabled,
  ),
  'Switch/': (request) => ArgsSwitch(
    label: request.field.title,
    value: request.value,
    onChanged: request.onChanged,
    enabled: request.enabled,
  ),
  'Button/': (request) => ArgsButton(
    label: request.field.title,
    value: request.value,
    onChanged: request.onChanged,
    enabled: request.enabled,
  ),
  'Option/': (request) => ArgsOptionControl(
    field: request.field,
    value: request.value,
    onChanged: request.onChanged,
    enabled: request.enabled,
  ),
  'Options/': (request) => ArgsOptionsControl(
    field: request.field,
    value: request.value,
    onChanged: request.onChanged,
    enabled: request.enabled,
  ),
  'Time/': _time,
  'TimeDelta/': _time,
  'DateTime/': _time,
  'Cron/': (request) => ArgsCronControl(
    field: request.field,
    value: request.value,
    onChanged: request.onChanged,
    enabled: request.enabled,
  ),
};

Widget buildArgsFieldControl(ArgsControlRequest request) {
  final builder = argsControlBuilders[argsControlKey(request.field)];
  if (builder == null) {
    return ArgsUnknownField(field: request.field, value: request.value);
  }
  return builder(request);
}

Widget _text(ArgsControlRequest request, {bool multiline = false}) {
  return ArgsTextInput(
    field: request.field,
    value: request.value,
    onChanged: request.onChanged,
    enabled: request.enabled,
    multiline: multiline,
    onBlur: request.onBlur,
  );
}

Widget _time(ArgsControlRequest request) => ArgsTimeControl(
  field: request.field,
  value: request.value,
  enabled: request.enabled,
  onChanged: request.onChanged,
);

Widget _path(ArgsControlRequest request) => ArgsPathControl(
  field: request.field,
  value: request.value,
  enabled: request.enabled,
  onChanged: request.onChanged,
);
