import 'dart:convert';

import 'package:oasx/state/args/args/args_actions.dart';
import 'package:oasx/state/args/args/args_schema.dart';

const argsLegacyFixtureAssetPath =
    'assets/fixtures/args/legacy/args_legacy.json';
const argsLegacyFixtureTask = 'LegacyTask';

const _newFieldTypes = {
  'Input',
  'InputArea',
  'Slider',
  'Switch',
  'Button',
  'Option',
  'Options',
  'Time',
  'TimeDelta',
  'DateTime',
  'Cron',
};

const _legacyFieldKeys = {
  'name',
  'value',
  'type',
  'input',
  'title',
  'description',
  'enumEnum',
  'enum',
  'allOf',
  'minimum',
  'maximum',
  'defaultValue',
};

Map<String, dynamic> legacyArgsToNewFixture({
  required String task,
  required Map<String, dynamic> groups,
}) {
  if (task.isEmpty) {
    throw const FormatException('legacy task name must not be empty');
  }
  final schemaGroups = <String, dynamic>{};
  final valuesByGroup = <String, dynamic>{};
  for (final groupEntry in groups.entries) {
    final groupName = groupEntry.key;
    final groupFields = groupEntry.value;
    if (groupFields is! List) {
      throw FormatException('legacy group $groupName must be a list');
    }
    final properties = <String, dynamic>{};
    final values = <String, Object?>{};
    for (final groupField in groupFields) {
      if (groupField is! Map) {
        throw FormatException(
          'legacy group $groupName contains an invalid arg',
        );
      }
      final field = Map<String, dynamic>.from(groupField);
      final name = field['name'];
      if (name is! String || name.isEmpty) {
        throw FormatException('legacy arg in $groupName has no name');
      }
      properties[name] = _legacyFieldToJson(name, field);
      final rawType = field['type'];
      values[name] = rawType is String
          ? _legacyValue(rawType, field['value'])
          : field['value'];
    }
    schemaGroups[groupName] = {
      'type': 'object',
      'title': groupName,
      'properties': properties,
    };
    valuesByGroup[groupName] = values;
  }
  return {
    'version': 1,
    'task': task,
    'schema': {'type': 'object', 'properties': schemaGroups},
    'values': {task: valuesByGroup},
  };
}

ArgsFixture parseLegacyArgsFixture(
  String source, {
  String task = argsLegacyFixtureTask,
}) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('legacy args fixture must be an object');
  }
  return ArgsFixture.parse(
    jsonEncode(legacyArgsToNewFixture(task: task, groups: decoded)),
  );
}

Map<String, dynamic> _legacyFieldToJson(
  String name,
  Map<String, dynamic> field,
) {
  final rawType = field['type'];
  if (rawType is! String || rawType.isEmpty) {
    throw FormatException('legacy arg $name has no type');
  }
  final type = _legacyType(rawType, field['input']);
  final rawInput =
      type.input ?? (field['input'] is String ? field['input'] : null);
  final result = <String, dynamic>{
    for (final entry in field.entries)
      if (!_legacyFieldKeys.contains(entry.key)) entry.key: entry.value,
    'type': type.type,
    'title': field['title'] is String ? field['title'] : name,
  };
  if (rawInput != null) result['input'] = rawInput;
  if (field['description'] != null) {
    result['description'] = field['description'];
  }
  if (field['default'] == null && field['defaultValue'] != null) {
    result['default'] = field['defaultValue'];
  }
  if (field['minimum'] != null) result['minimum'] = field['minimum'];
  if (field['maximum'] != null) result['maximum'] = field['maximum'];
  final enumEnum = field['enumEnum'];
  if (enumEnum is List) {
    final members = [
      for (final value in enumEnum) {'const': value, 'title': '$value'},
    ];
    if (type.type == 'Options') {
      result['items'] = {'oneOf': members};
    } else if (type.type == 'Option') {
      result['oneOf'] = members;
    }
  }
  return result;
}

({String type, String? input}) _legacyType(String rawType, Object? rawInput) {
  if (_newFieldTypes.contains(rawType)) {
    return (type: rawType, input: rawInput is String ? rawInput : null);
  }
  switch (rawType) {
    case 'bool':
    case 'boolean':
      return (type: 'Switch', input: null);
    case 'str':
    case 'string':
      return (type: 'Input', input: 'str');
    case 'text':
    case 'multi_line':
      return (type: 'InputArea', input: 'str');
    case 'int':
    case 'integer':
      return (type: 'Input', input: 'int');
    case 'double':
    case 'float':
    case 'number':
      return (type: 'Input', input: 'float');
    case 'secret_str':
    case 'file':
    case 'path':
      return (type: 'Input', input: rawType);
    case 'enum':
    case 'enmu':
      return (type: 'Option', input: null);
    case 'multi_enum':
    case 'options':
      return (type: 'Options', input: null);
    case 'date_time':
    case 'datetime':
      return (type: 'DateTime', input: null);
    case 'time_delta':
    case 'timedelta':
      return (type: 'TimeDelta', input: null);
    case 'time':
      return (type: 'Time', input: null);
    default:
      return (type: rawType, input: rawInput is String ? rawInput : null);
  }
}

Map<String, Object?> legacyPutScriptArgToAction({
  required String task,
  required String group,
  required String argument,
  required String type,
  required Object? value,
}) {
  return legacyArgsActionToNewAction({
    'op': 'set',
    'task': task,
    'group': group,
    'argument': argument,
    'type': type,
    'value': value,
  });
}

Map<String, Object?> legacyArgsActionToNewAction(Map<String, dynamic> legacy) {
  final rawOp = legacy['op'] ?? legacy['action'];
  final op = rawOp is String
      ? rawOp.toLowerCase()
      : legacy.containsKey('value')
      ? 'set'
      : '';
  switch (op) {
    case 'set':
      return argsSetAction(
        task: _requiredString(legacy, 'task'),
        group: _requiredString(legacy, 'group'),
        arg: _requiredString(legacy, 'argument', fallbackKey: 'arg'),
        value: _legacyValue(_legacyActionType(legacy), legacy['value']),
      );
    case 'reset':
      return argsResetFieldAction(
        task: _requiredString(legacy, 'task'),
        group: _requiredString(legacy, 'group'),
        arg: _requiredString(legacy, 'argument', fallbackKey: 'arg'),
      );
    case 'group_reset':
      return argsResetGroupAction(
        task: _requiredString(legacy, 'task'),
        group: _requiredString(legacy, 'group'),
      );
    default:
      throw FormatException('unsupported legacy args action: $op');
  }
}

String _requiredString(
  Map<String, dynamic> legacy,
  String key, {
  String? fallbackKey,
}) {
  final value = legacy[key];
  if (value is String && value.isNotEmpty) return value;
  if (fallbackKey != null) {
    final fallback = legacy[fallbackKey];
    if (fallback is String && fallback.isNotEmpty) return fallback;
  }
  throw FormatException('legacy args action is missing $key');
}

String? _legacyActionType(Map<String, dynamic> legacy) {
  final value = legacy['type'] ?? legacy['types'];
  return value is String ? value : null;
}

Object? _legacyValue(String? type, Object? value) {
  if (value == null) return null;
  switch (type) {
    case 'bool':
    case 'boolean':
      if (value is bool) return value;
      if (value is num) return value != 0;
      if (value is String) {
        final normalized = value.toLowerCase();
        if (normalized == 'true' || normalized == '1') return true;
        if (normalized == 'false' || normalized == '0') return false;
      }
      return value;
    case 'int':
    case 'integer':
      if (value is int) return value;
      if (value is num && value == value.truncateToDouble()) {
        return value.toInt();
      }
      if (value is String) return int.tryParse(value) ?? value;
      return value;
    case 'double':
    case 'float':
    case 'number':
      if (value is double) return value;
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? value;
      return value;
    case 'str':
    case 'string':
    case 'text':
    case 'multi_line':
    case 'secret_str':
    case 'file':
    case 'path':
    case 'enum':
    case 'enmu':
    case 'date_time':
    case 'datetime':
    case 'time_delta':
    case 'timedelta':
    case 'time':
      return value is String ? value : value.toString();
    default:
      return value;
  }
}
