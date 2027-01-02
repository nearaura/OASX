import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/state/args/args/args_validator.dart';
import 'package:oasx/state/args/groups/args_field_state.dart';
import 'package:oasx/state/args/groups/args_group_state.dart';

enum ArgsTaskPhase { loading, ready, empty, error }

class ArgsTaskState {
  const ArgsTaskState({
    required this.key,
    required this.phase,
    this.groups = const [],
    this.error,
    this.nextRevision = 0,
    this.appliedResponseVersion = 0,
  });

  const ArgsTaskState.loading({required this.key})
    : phase = ArgsTaskPhase.loading,
      groups = const [],
      error = null,
      nextRevision = 0,
      appliedResponseVersion = 0;

  const ArgsTaskState.failed({required this.key, required this.error})
    : phase = ArgsTaskPhase.error,
      groups = const [],
      nextRevision = 0,
      appliedResponseVersion = 0;

  final ArgsTaskKey key;
  final ArgsTaskPhase phase;
  final List<ArgsGroupState> groups;
  final Object? error;
  final int nextRevision;
  final int appliedResponseVersion;

  int get fieldCount =>
      groups.fold(0, (count, group) => count + group.fields.length);

  ArgsGroupState? groupState(String id) {
    for (final group in groups) {
      if (group.schema.id == id) return group;
    }
    return null;
  }

  ArgsFieldState? fieldState(ArgsFieldKey key) {
    return groupState(key.group)?.fields[key];
  }

  ArgsFieldSchema? fieldSchema(ArgsFieldKey key) {
    final group = groupState(key.group);
    if (group == null) return null;
    for (final field in group.schema.fields) {
      if (field.name == key.name) return field;
    }
    return null;
  }

  Object? confirmedValue(ArgsFieldKey key) => fieldState(key)?.confirmed;

  Object? draftValue(ArgsFieldKey key) => fieldState(key)?.draft;

  bool isPending(ArgsFieldKey key) => fieldState(key)?.isPending ?? false;

  ArgsValidationError? errorFor(ArgsFieldKey key) => fieldState(key)?.error;

  bool isFieldVisible(ArgsFieldSchema field) {
    if (field.hidden) return false;
    if (field.depends.isEmpty) return true;
    for (final condition in field.depends) {
      if (!_conditionSatisfied(field, condition)) return false;
    }
    return true;
  }

  bool _conditionSatisfied(
    ArgsFieldSchema field,
    ArgsDependsCondition condition,
  ) {
    if (condition.isInvalid) return true;
    final target = _resolveDependTarget(field, condition.field);
    if (target == null) return true;
    final targetState = fieldState(target);
    if (targetState == null) return true;
    final actual = targetState.draft;
    final expected = condition.value;
    switch (condition.op) {
      case 'eq':
        return argsValueEquals(actual, expected);
      case 'ne':
        return !argsValueEquals(actual, expected);
      case 'gt':
        final compared = _compare(actual, expected);
        return compared != null && compared > 0;
      case 'gte':
        final compared = _compare(actual, expected);
        return compared != null && compared >= 0;
      case 'lt':
        final compared = _compare(actual, expected);
        return compared != null && compared < 0;
      case 'lte':
        final compared = _compare(actual, expected);
        return compared != null && compared <= 0;
      case 'in':
        return _containsValue(expected, actual);
      case 'not_in':
        return !_containsValue(expected, actual);
      case 'contains':
        return _containsActual(actual, expected);
      case 'not_contains':
        return !_containsActual(actual, expected);
      default:
        return true;
    }
  }

  ArgsFieldKey? _resolveDependTarget(ArgsFieldSchema field, String path) {
    final parts = path.split('.');
    if (parts.any((part) => part.isEmpty)) return null;
    if (parts.length == 1) {
      return ArgsFieldKey(field.group, parts[0]);
    }
    if (parts.length == 2) {
      if (parts.any((part) => part.contains('@'))) return null;
      return ArgsFieldKey(parts[0], parts[1]);
    }
    if (parts.length == 4 && parts[0] == 'task' && parts[1] == 'group') {
      if (parts.any((part) => part.contains('@'))) return null;
      return ArgsFieldKey(parts[2], parts[3]);
    }
    return null;
  }

  static int? _compare(Object? actual, Object? expected) {
    if (actual is num && expected is num) {
      return actual.compareTo(expected);
    }
    return null;
  }

  static bool _containsValue(Object? container, Object? value) {
    if (container is Iterable) {
      for (final item in container) {
        if (argsValueEquals(item, value)) return true;
      }
    }
    return false;
  }

  static bool _containsActual(Object? actual, Object? value) {
    if (actual is String && value is String) return actual.contains(value);
    if (actual is Iterable) {
      for (final item in actual) {
        if (argsValueEquals(item, value)) return true;
      }
    }
    return false;
  }

  ArgsTaskState copyWith({
    ArgsTaskPhase? phase,
    List<ArgsGroupState>? groups,
    Object? error = _unset,
    int? nextRevision,
    int? appliedResponseVersion,
  }) {
    return ArgsTaskState(
      key: key,
      phase: phase ?? this.phase,
      groups: groups ?? this.groups,
      error: identical(error, _unset) ? this.error : error,
      nextRevision: nextRevision ?? this.nextRevision,
      appliedResponseVersion:
          appliedResponseVersion ?? this.appliedResponseVersion,
    );
  }
}

const _unset = Object();
