import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/args/args/args_fixture_loader.dart';
import 'package:oasx/state/args/args/args_schema.dart';

ArgsFixture _coverageFixture() {
  return ArgsFixture.parse(r'''
{
  "version": 1,
  "task": "CoverageTask",
  "schema": {
    "type": "object",
    "properties": {
      "group": {
        "type": "object",
        "title": "覆盖组",
        "properties": {
          "input_int": {"type": "Input", "input": "int", "default": 18},
          "switch": {"type": "Switch", "default": true},
          "list_time": {
            "type": "array",
            "title": "时间数组",
            "items": {"type": "string"}
          },
          "nested_obj": {
            "type": "object",
            "title": "嵌套对象",
            "properties": {
              "nested_switch": {"type": "Switch", "default": true}
            }
          }
        }
      },
      "extra": {
        "type": "object",
        "title": "额外组",
        "properties": {
          "cross_group_depends": {
            "type": "Switch",
            "depends": [
              {"field": "group.input_int", "op": "gte", "value": 10},
              {"field": "task.group.group.switch", "op": "eq", "value": true}
            ]
          }
        }
      },
      "targets": {
        "type": "array",
        "title": "目标实例",
        "items": {
          "type": "object",
          "properties": {
            "target_name": {"type": "Input", "input": "str"},
            "target_enabled": {"type": "Switch", "default": true},
            "target_count": {"type": "Input", "input": "int", "default": 1}
          }
        }
      }
    }
  },
  "values": {
    "CoverageTask": {
      "group": {
        "input_int": 18,
        "switch": true,
        "list_time": ["09:00:00"],
        "nested_obj": {"nested_switch": true}
      },
      "extra": {"cross_group_depends": false},
      "targets@0": {
        "target_name": "first",
        "target_enabled": true,
        "target_count": 1
      },
      "targets@1": {
        "target_name": "second",
        "target_enabled": false,
        "target_count": 2
      }
    }
  }
}
''');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ArgsFixture fixture;

  setUpAll(() async {
    fixture = await loadBundledArgsFixture();
  });

  test('bundled fixture contains the expected component groups and fields', () {
    expect(argsSchemaAssetPath, 'assets/fixtures/args/solana/args_schema.json');
    expect(argsDataAssetPath, 'assets/fixtures/args/solana/args_data.json');
    expect(fixture.task, 'DebugTask');
    expect(fixture.groups.length, 11);
    expect(fixture.fieldCount, 43);
    final groups = {for (final group in fixture.groups) group.id: group};
    expect(groups.keys, [
      'input',
      'input_area',
      'slider',
      'time',
      'time_delta',
      'date_time',
      'cron',
      'switch',
      'button',
      'option',
      'options',
    ]);
    expect(groups['input']!.title, '输入');
    expect(groups['input']!.fields.length, 10);
    expect(groups['input_area']!.title, '多行输入');
    expect(groups['input_area']!.fields.length, 2);
    expect(groups['slider']!.title, '滑块');
    expect(groups['slider']!.fields.length, 6);
    expect(groups['time']!.title, '时间');
    expect(groups['time']!.fields.length, 3);
    expect(groups['time_delta']!.title, '时间间隔');
    expect(groups['time_delta']!.fields.length, 3);
    expect(groups['date_time']!.title, '日期时间');
    expect(groups['date_time']!.fields.length, 2);
    expect(groups['cron']!.title, 'Cron');
    expect(groups['cron']!.fields.length, 2);
    expect(groups['switch']!.title, '开关');
    expect(groups['switch']!.fields.length, 3);
    expect(groups['button']!.title, '按钮');
    expect(groups['button']!.fields.length, 2);
    expect(groups['option']!.title, '单选');
    expect(groups['option']!.fields.length, 6);
    expect(groups['options']!.title, '多选');
    expect(groups['options']!.fields.length, 4);

    expect(fixture.cards, hasLength(1));
    final card = fixture.cards.single;
    expect(card.id, 'debug');
    expect(card.title, '调试卡片');
    expect(card.description, isNotEmpty);
    expect(card.tasks, ['DebugTask']);
  });

  test('fixture source parsing identifies schema and data failures', () async {
    final schema = await rootBundle.loadString(argsSchemaAssetPath);
    final data = await rootBundle.loadString(argsDataAssetPath);
    expect(
      () => parseArgsFixtureSources('{', data),
      throwsA(
        predicate(
          (error) => error.toString().contains('args schema is not valid JSON'),
        ),
      ),
    );
    expect(
      () => parseArgsFixtureSources(schema, '['),
      throwsA(
        predicate(
          (error) => error.toString().contains('args data is not valid JSON'),
        ),
      ),
    );
  });

  test('fixture covers registered controls and reserved structural fields', () {
    final combinations = {
      for (final field in fixture.fields) '${field.type}/${field.input ?? ''}',
    };
    expect(combinations, {
      'Input/int',
      'Input/float',
      'Input/str',
      'Input/secret_str',
      'Input/file',
      'Input/path',
      'InputArea/str',
      'InputArea/secret_str',
      'Slider/int',
      'Slider/float',
      'Switch/',
      'Button/',
      'Option/',
      'Options/',
      'Time/',
      'TimeDelta/',
      'DateTime/',
      'Cron/',
    });
  });

  test('structural coverage parses array, object and dynamic groups', () {
    final coverage = _coverageFixture();
    final fields = {for (final field in coverage.fields) field.name: field};
    expect(fields['list_time']!.type, 'array');
    expect(fields['nested_obj']!.type, 'object');
    expect(
      fields['cross_group_depends']!.depends.map((item) => item.field).toList(),
      ['group.input_int', 'task.group.group.switch'],
    );

    final first = coverage.groups.firstWhere(
      (group) => group.id == 'targets@0',
    );
    final second = coverage.groups.firstWhere(
      (group) => group.id == 'targets@1',
    );
    expect(first.title, '目标实例 #1');
    expect(second.title, '目标实例 #2');
    expect(first.fields.map((field) => field.name).toList(), [
      'target_name',
      'target_enabled',
      'target_count',
    ]);
    expect(first.fields.every((field) => field.group == 'targets@0'), isTrue);
    expect(coverage.values['targets@0']!['target_name'], 'first');
    expect(coverage.values['targets@1']!['target_enabled'], isFalse);
    expect(coverage.values.containsKey('targets'), isFalse);
  });

  test('fixture carries constraints, long descriptions and metadata', () {
    final fields = {for (final field in fixture.fields) field.name: field};
    final inputInt = fields['input_int']!;
    expect(inputInt.constraints.minimum, 0);
    expect(inputInt.constraints.maximum, 150);
    expect(inputInt.required, isFalse);
    expect(inputInt.title, isNotEmpty);

    final intExclusive = fields['input_int_exclusive']!;
    expect(intExclusive.constraints.exclusiveMinimum, -5);
    expect(intExclusive.constraints.exclusiveMaximum, 5);
    expect(intExclusive.constraints.multipleOf, 2);

    final floatExclusive = fields['input_float_exclusive']!;
    expect(floatExclusive.constraints.exclusiveMinimum, -1.5);
    expect(floatExclusive.constraints.exclusiveMaximum, 1.5);
    expect(floatExclusive.constraints.multipleOf, 0.25);

    final inputStr = fields['input_str']!;
    expect(inputStr.constraints.minLength, 2);
    expect(inputStr.constraints.maxLength, 64);
    expect(inputStr.constraints.pattern, r'^[a-z0-9_]+$');

    final longDescription = fields['input_area']!.description!;
    expect(longDescription.length, greaterThan(80));

    expect(fields['input_float']!.hidden, isTrue);
    expect(fields['input_float']!.readOnly, isFalse);
    expect(fields['input_float']!.writeOnly, isFalse);
    expect(fields['input_int_readonly']!.readOnly, isTrue);
    expect(fields['input_area_secret']!.hidden, isTrue);
    expect(fields['input_area_secret']!.writeOnly, isTrue);
    expect(fields['input_area_secret']!.isSecret, isTrue);
    expect(fields['switch_depends']!.depends, hasLength(1));
    expect(fields['switch_depends']!.depends.single.field, 'switch');
    expect(fields['switch_depends']!.depends.single.op, 'eq');
    expect(fields['switch_depends']!.depends.single.value, isTrue);
    expect(fields['option_depends']!.depends, hasLength(1));
    expect(fields['option_depends']!.depends.single.field, 'option');
    expect(fields['option_depends']!.depends.single.op, 'eq');
    expect(fields['option_depends']!.depends.single.value, 'medium');

    final freeText = fields['input_str_free']!;
    expect(freeText.raw['x-showcase'], 'unknown-field');
    expect(freeText.raw['type'], 'Input');
    expect(freeText.raw['input'], 'str');
  });

  test('fixture option members keep their raw types and metadata', () {
    final fields = {for (final field in fixture.fields) field.name: field};
    final option = fields['option']!;
    expect(option.options.map((option) => option.value).toList(), [
      'high',
      'medium',
      'low',
    ]);
    expect(
      option.options
          .where((option) => option.hidden)
          .map((option) => option.value)
          .toList(),
      ['medium'],
    );
    expect(option.options.every((option) => option.readOnly), isTrue);
    final medium = option.options.firstWhere(
      (option) => option.value == 'medium',
    );
    expect(medium.title, isNotEmpty);
    expect(medium.description, isNotNull);
    expect(medium.alias, isNull);
    final high = option.options.firstWhere((option) => option.value == 'high');
    expect(high.alias, 'priority_high');
    expect(high.icon, 'fire');

    final optionInt = fields['option_int']!;
    expect(optionInt.options.map((option) => option.value).toList(), [1, 2, 3]);
    expect(
      optionInt.options.map((option) => option.value.runtimeType).toSet(),
      {int},
    );
    final optionFloat = fields['option_float']!;
    expect(optionFloat.options.map((option) => option.value).toList(), [
      0.0,
      0.5,
      1.0,
    ]);
    expect(
      optionFloat.options.map((option) => option.value.runtimeType).toSet(),
      {double},
    );
    final optionBool = fields['option_bool']!;
    expect(optionBool.options.map((option) => option.value).toList(), [
      false,
      true,
    ]);

    final optionsInt = fields['options_int']!;
    expect(optionsInt.options.map((option) => option.value).toList(), [1, 2]);
    final optionsFloat = fields['options_float']!;
    expect(optionsFloat.options.map((option) => option.value).toList(), [
      0.25,
      0.5,
      0.75,
    ]);
    final optionsBool = fields['options_bool']!;
    expect(optionsBool.options.map((option) => option.value).toList(), [
      false,
      true,
    ]);
  });

  test('fixture values preserve task, groups and raw types', () {
    expect(
      fixture.values.keys,
      containsAll([
        'input',
        'input_area',
        'slider',
        'time',
        'time_delta',
        'date_time',
        'cron',
        'switch',
        'button',
        'option',
        'options',
      ]),
    );
    final input = fixture.values['input']!;
    expect(input['input_int'], 18);
    expect(input['input_float'], 3.14);
    expect(input['input_secret'], 'secret');
    final option = fixture.values['option']!;
    expect(option['option'], 'medium');
    final options = fixture.values['options']!;
    expect(options['options'], ['first']);
    expect(fixture.values['time']!['time'], '09:30:00');
    expect(
      fixture.values['time_delta']!['time_delta_negative'],
      '-01 02:03:04',
    );
    expect(fixture.values['date_time']!['date_time'], '2026-10-08 09:00:00');
    expect(fixture.values['cron']!['cron'], '*/5 * * * *');
  });

  test('fixture parser rejects malformed payloads', () {
    expect(() => ArgsFixture.parse('[]'), throwsFormatException);
    expect(
      () =>
          ArgsFixture.parse('{"version":2,"task":"x","schema":{},"values":{}}'),
      throwsFormatException,
    );
    expect(
      () => ArgsFixture.parse(
        '{"version":1,"task":"x","schema":{"properties":{}},"values":{}}',
      ),
      throwsFormatException,
    );
    expect(
      () => ArgsFixture.parse(
        '{"version":1,"task":"x","schema":{"properties":{}},"values":{"x":{"targets@bad":{}}}}',
      ),
      throwsFormatException,
    );
  });
}
