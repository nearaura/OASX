import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/state/args/groups/args_field_state.dart';

class ArgsGroupState {
  const ArgsGroupState({
    required this.schema,
    required this.fields,
    this.collapsed = false,
  });

  final ArgsGroupSchema schema;
  final Map<ArgsFieldKey, ArgsFieldState> fields;
  final bool collapsed;

  ArgsFieldState? fieldState(ArgsFieldKey key) => fields[key];

  ArgsGroupState copyWith({
    ArgsGroupSchema? schema,
    Map<ArgsFieldKey, ArgsFieldState>? fields,
    bool? collapsed,
  }) {
    return ArgsGroupState(
      schema: schema ?? this.schema,
      fields: fields ?? this.fields,
      collapsed: collapsed ?? this.collapsed,
    );
  }
}
