import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/args/args/args_actions.dart';
import 'package:oasx/ui/args/args_legacy_compat.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/ui/args/components/args_field_control.dart';
import 'package:oasx/ui/args/components/args_unknown_field.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Map<String, Object?> legacyArg(
    String name,
    String type, {
    Object? value,
    String? description,
    List<Object?>? enumEnum,
    num? minimum,
    num? maximum,
    Object? defaultValue,
    String? input,
  }) {
    return {
      'name': name,
      'type': type,
      'value': value,
      if (description != null) 'description': description,
      'enumEnum': enumEnum ?? const [],
      if (minimum != null) 'minimum': minimum,
      if (maximum != null) 'maximum': maximum,
      if (defaultValue != null) 'defaultValue': defaultValue,
      if (input != null) 'input': input,
    };
  }

  test('legacy schema and values convert to the current fixture shape', () {
    final groups = <String, dynamic>{
      'legacy': [
        legacyArg('bool_field', 'bool', value: 'true', defaultValue: false),
        legacyArg('boolean_field', 'boolean', value: false),
        legacyArg('string_field', 'string', value: 42),
        legacyArg('str_field', 'str', value: 'world'),
        legacyArg('multi_line_field', 'multi_line', value: 'a\nb'),
        legacyArg(
          'integer_field',
          'integer',
          value: '18',
          description: 'integer help',
          minimum: 0,
          maximum: 150,
          defaultValue: 18,
        ),
        legacyArg('int_field', 'int', value: 2),
        legacyArg('number_field', 'number', value: '3.5'),
        legacyArg('float_field', 'float', value: 1.25),
        legacyArg('secret_field', 'secret_str', value: 123),
        legacyArg('file_field', 'file', value: 'a.txt'),
        legacyArg('path_field', 'path', value: 'dir'),
        legacyArg('enum_field', 'enum', value: 'a', enumEnum: ['a', 'b']),
        legacyArg('enmu_field', 'enmu', value: 'b', enumEnum: ['a', 'b']),
        legacyArg(
          'options_field',
          'options',
          value: ['x'],
          enumEnum: ['x', 'y'],
        ),
        legacyArg('date_time_field', 'date_time', value: '2026-10-08 09:00:00'),
        legacyArg('datetime_field', 'datetime', value: '2026-10-08 10:00:00'),
        legacyArg('time_delta_field', 'time_delta', value: '00 06:00:00'),
        legacyArg('timedelta_field', 'timedelta', value: '00 07:00:00'),
        legacyArg('time_field', 'time', value: '09:30:00'),
        legacyArg('new_field', 'Input', value: 'new', input: 'str'),
      ],
    };

    final converted = legacyArgsToNewFixture(
      task: 'LegacyTask',
      groups: groups,
    );
    final fixture = ArgsFixture.parse(jsonEncode(converted));
    final fields = {for (final field in fixture.fields) field.name: field};

    void expectField(String name, String type, [String? input]) {
      final field = fields[name];
      expect(field, isNotNull, reason: name);
      expect(field!.type, type, reason: name);
      expect(field.input, input, reason: name);
    }

    expectField('bool_field', 'Switch');
    expectField('boolean_field', 'Switch');
    expectField('string_field', 'Input', 'str');
    expectField('str_field', 'Input', 'str');
    expectField('multi_line_field', 'InputArea', 'str');
    expectField('integer_field', 'Input', 'int');
    expectField('int_field', 'Input', 'int');
    expectField('number_field', 'Input', 'float');
    expectField('float_field', 'Input', 'float');
    expectField('secret_field', 'Input', 'secret_str');
    expect(fields['secret_field']!.isSecret, isTrue);
    expectField('file_field', 'Input', 'file');
    expectField('path_field', 'Input', 'path');
    expectField('enum_field', 'Option');
    expectField('enmu_field', 'Option');
    expectField('options_field', 'Options');
    expectField('date_time_field', 'DateTime');
    expectField('datetime_field', 'DateTime');
    expectField('time_delta_field', 'TimeDelta');
    expectField('timedelta_field', 'TimeDelta');
    expectField('time_field', 'Time');
    expectField('new_field', 'Input', 'str');

    expect(fields['integer_field']!.description, 'integer help');
    expect(fields['integer_field']!.constraints.minimum, 0);
    expect(fields['integer_field']!.constraints.maximum, 150);
    expect(fields['integer_field']!.defaultValue, 18);
    expect(fields['integer_field']!.title, 'integer_field');
    expect(fields['integer_field']!.raw.containsKey('name'), isFalse);
    expect(fields['integer_field']!.raw.containsKey('value'), isFalse);
    expect(fields['integer_field']!.raw.containsKey('defaultValue'), isFalse);
    expect(fields['integer_field']!.raw.containsKey('enumEnum'), isFalse);

    expect(fields['enum_field']!.options.map((option) => option.value), [
      'a',
      'b',
    ]);
    expect(fields['options_field']!.options.map((option) => option.value), [
      'x',
      'y',
    ]);
    expect(fields['enum_field']!.options.map((option) => option.title), [
      'a',
      'b',
    ]);
    expect(fields['enum_field']!.raw.containsKey('enum'), isFalse);
    expect(fields['enum_field']!.raw.containsKey('oneOf'), isTrue);
    expect(fields['options_field']!.raw.containsKey('items'), isTrue);

    final values = fixture.values['legacy']!;
    expect(values['integer_field'], 18);
    expect(values['bool_field'], isTrue);
    expect(values['number_field'], 3.5);
    expect(values['string_field'], '42');
    expect(values['secret_field'], '123');
    expect(values['options_field'], ['x']);
    expect(values['new_field'], 'new');
  });

  test('core does not normalize legacy type names', () {
    final legacyTypes = <String>[
      'bool',
      'boolean',
      'string',
      'str',
      'multi_line',
      'integer',
      'int',
      'number',
      'float',
      'enum',
      'enmu',
      'options',
      'date_time',
      'datetime',
      'time_delta',
      'timedelta',
      'time',
    ];
    final schemaProperties = <String, Object?>{
      for (final type in legacyTypes)
        'field_$type': {'type': type, 'title': type},
    };
    final fixture = ArgsFixture.parse(
      jsonEncode({
        'version': 1,
        'task': 'LegacyTask',
        'schema': {
          'properties': {
            'legacy': {'type': 'object', 'properties': schemaProperties},
          },
        },
        'values': {
          'LegacyTask': {'legacy': <String, Object?>{}},
        },
      }),
    );
    final fields = {for (final field in fixture.fields) field.type: field};

    for (final type in legacyTypes) {
      final field = fields[type];
      expect(field, isNotNull, reason: type);
      expect(field!.type, type, reason: type);
      expect(
        argsControlBuilders.containsKey(argsControlKey(field)),
        isFalse,
        reason: type,
      );
      final control = buildArgsFieldControl(
        ArgsControlRequest(
          field: field,
          value: null,
          onChanged: (_) {},
          enabled: true,
        ),
      );
      expect(control, isA<ArgsUnknownField>(), reason: type);
    }
  });

  test('legacy set actions normalize values and drop script and type', () {
    final integer = legacyPutScriptArgToAction(
      task: 'DebugTask',
      group: 'group',
      argument: 'input_int',
      type: 'integer',
      value: '18',
    );
    expect(integer, {
      'op': 'set',
      'task': 'DebugTask',
      'group': 'group',
      'arg': 'input_int',
      'value': 18,
    });
    expect(integer.containsKey('type'), isFalse);
    expect(integer.containsKey('script'), isFalse);

    expect(
      legacyArgsActionToNewAction({
        'op': 'set',
        'task': 'DebugTask',
        'group': 'group',
        'argument': 'enabled',
        'type': 'boolean',
        'value': 'true',
      })['value'],
      isTrue,
    );
    expect(
      legacyArgsActionToNewAction({
        'op': 'set',
        'task': 'DebugTask',
        'group': 'group',
        'argument': 'ratio',
        'type': 'number',
        'value': '3.5',
      })['value'],
      3.5,
    );
    expect(
      legacyArgsActionToNewAction({
        'task': 'DebugTask',
        'group': 'group',
        'argument': 'name',
        'type': 'string',
        'value': 42,
      }),
      {
        'op': 'set',
        'task': 'DebugTask',
        'group': 'group',
        'arg': 'name',
        'value': '42',
      },
    );
  });

  test('legacy reset actions map to the current action JSON', () {
    expect(
      legacyArgsActionToNewAction({
        'op': 'reset',
        'task': 'DebugTask',
        'group': 'group',
        'argument': 'input_int',
      }),
      {
        'op': 'reset',
        'task': 'DebugTask',
        'group': 'group',
        'arg': 'input_int',
      },
    );
    expect(
      legacyArgsActionToNewAction({
        'op': 'group_reset',
        'task': 'DebugTask',
        'group': 'group',
      }),
      {'op': 'group_reset', 'task': 'DebugTask', 'group': 'group'},
    );
  });

  test('legacy actions reject unknown or incomplete requests', () {
    expect(
      () => legacyArgsActionToNewAction({'op': 'unknown'}),
      throwsFormatException,
    );
    expect(
      () => legacyArgsActionToNewAction({
        'op': 'set',
        'group': 'group',
        'argument': 'input_int',
        'value': 1,
      }),
      throwsFormatException,
    );
    expect(
      () => legacyArgsActionToNewAction({'op': 'card_reset', 'card': 'debug'}),
      throwsFormatException,
    );
  });

  test('bundled legacy fixture converts into the new fixture shape', () async {
    final fixture = parseLegacyArgsFixture(
      await rootBundle.loadString(argsLegacyFixtureAssetPath),
    );
    expect(fixture.task, 'LegacyTask');
    expect(fixture.groups.map((group) => group.id), [
      'Group1',
      'group2',
      'numbers',
    ]);
    final fields = {for (final field in fixture.fields) field.name: field};
    expect(fields['enable']!.type, 'Switch');
    expect(fields['priority']!.type, 'Input');
    expect(fields['priority']!.input, 'int');
    expect(fields['serial']!.input, 'str');
    expect(fields['control_method']!.type, 'Option');
    expect(fields['control_method']!.options.map((option) => option.value), [
      'adb',
      'uiautomator2',
      'minitouch',
      'window_message',
    ]);
    expect(fields['number']!.input, 'float');
  });
}
