import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/args/args/args_fixture_loader.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/state/args/args/args_validator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ArgsFixture fixture;

  setUpAll(() async {
    fixture = await loadBundledArgsFixture();
  });

  ArgsFieldSchema field(String name) {
    return fixture.fields.firstWhere((field) => field.name == name);
  }

  ArgsFieldSchema copy(
    ArgsFieldSchema field, {
    String? type,
    String? input,
    ArgsConstraints? constraints,
    bool? required,
  }) {
    return ArgsFieldSchema(
      group: field.group,
      name: field.name,
      type: type ?? field.type,
      input: input ?? field.input,
      rawType: field.rawType,
      rawInput: field.rawInput,
      title: field.title,
      description: field.description,
      icon: field.icon,
      hidden: field.hidden,
      readOnly: field.readOnly,
      writeOnly: field.writeOnly,
      depends: field.depends,
      defaultValue: field.defaultValue,
      required: required ?? field.required,
      constraints: constraints ?? field.constraints,
      options: field.options,
      raw: {
        ...field.raw,
        if (type != null) 'type': type,
        if (input != null) 'input': input,
      },
    );
  }

  String? key(ArgsFieldSchema field, Object? value) =>
      ArgsValidator.validate(field, value)?.key;

  test('inclusive numeric bounds and multipleOf are enforced', () {
    final inputInt = field('input_int');
    expect(key(inputInt, 0), isNull);
    expect(key(inputInt, 150), isNull);
    expect(key(inputInt, -1), 'argsErrorMinimum');
    expect(key(inputInt, 151), 'argsErrorMaximum');
    expect(key(inputInt, 2.0), isNull);
    expect(key(inputInt, 2.5), 'argsErrorInvalidInteger');
    expect(key(inputInt, 'abc'), 'argsErrorInvalidInteger');

    final inputIntExclusive = field('input_int_exclusive');
    expect(key(inputIntExclusive, -5), 'argsErrorExclusiveMinimum');
    expect(key(inputIntExclusive, -4), isNull);
    expect(key(inputIntExclusive, 4), isNull);
    expect(key(inputIntExclusive, 5), 'argsErrorExclusiveMaximum');
    expect(key(inputIntExclusive, 0), isNull);
    expect(key(inputIntExclusive, 2), isNull);
    expect(key(inputIntExclusive, 1), 'argsErrorMultipleOf');
    expect(key(inputIntExclusive, -2), isNull);
    expect(key(inputIntExclusive, -1), 'argsErrorMultipleOf');
  });

  test('float bounds, exclusive bounds and fractional steps are enforced', () {
    final inputFloat = field('input_float');
    expect(key(inputFloat, 0.0), isNull);
    expect(key(inputFloat, 1.5), isNull);
    expect(key(inputFloat, -0.1), 'argsErrorMinimum');

    final inputFloatExclusive = field('input_float_exclusive');
    expect(key(inputFloatExclusive, -1.5), 'argsErrorExclusiveMinimum');
    expect(key(inputFloatExclusive, 1.5), 'argsErrorExclusiveMaximum');
    expect(key(inputFloatExclusive, 0.5), isNull);
    expect(key(inputFloatExclusive, 0.2), 'argsErrorMultipleOf');
    expect(key(inputFloatExclusive, -0.75), isNull);

    final sliderFloat = field('slider_float');
    expect(key(sliderFloat, 0.0), isNull);
    expect(key(sliderFloat, 1.0), isNull);
    expect(key(sliderFloat, 0.3), isNull);
    expect(key(sliderFloat, 0.15), 'argsErrorMultipleOf');
    expect(key(sliderFloat, -0.1), 'argsErrorMinimum');
    expect(key(sliderFloat, 1.1), 'argsErrorMaximum');

    final sliderFloatOpen = field('slider_float_open');
    expect(key(sliderFloatOpen, -1.0), 'argsErrorExclusiveMinimum');
    expect(key(sliderFloatOpen, 1.0), 'argsErrorExclusiveMaximum');
    expect(key(sliderFloatOpen, -0.75), isNull);
    expect(key(sliderFloatOpen, 0.75), isNull);
    expect(key(sliderFloatOpen, 0.5), isNull);
    expect(key(sliderFloatOpen, 0.6), 'argsErrorMultipleOf');
  });

  test('integer slider boundaries and negative ranges are enforced', () {
    final sliderIntOpen = field('slider_int_open');
    expect(key(sliderIntOpen, 0), 'argsErrorExclusiveMinimum');
    expect(key(sliderIntOpen, 5), isNull);
    expect(key(sliderIntOpen, 50), isNull);
    expect(key(sliderIntOpen, 95), isNull);
    expect(key(sliderIntOpen, 100), 'argsErrorExclusiveMaximum');
    expect(key(sliderIntOpen, 52), 'argsErrorMultipleOf');

    final sliderIntNegative = field('slider_int_negative');
    expect(key(sliderIntNegative, -10), isNull);
    expect(key(sliderIntNegative, 10), isNull);
    expect(key(sliderIntNegative, -11), 'argsErrorMinimum');
    expect(key(sliderIntNegative, 11), 'argsErrorMaximum');
    expect(key(sliderIntNegative, -5), isNull);
  });

  test('string length and pattern constraints are enforced', () {
    final inputStr = field('input_str');
    expect(key(inputStr, 'ab'), isNull);
    expect(key(inputStr, 'hello_1'), isNull);
    expect(key(inputStr, 'a'), 'argsErrorMinLength');
    expect(key(inputStr, 'ABC'), 'argsErrorPattern');
    expect(key(inputStr, 'a' * 65), 'argsErrorMaxLength');
    expect(key(inputStr, 3), 'argsErrorInvalidValue');

    final inputSecret = field('input_secret');
    expect(key(inputSecret, 'secret'), isNull);
    expect(key(inputSecret, 'sec'), 'argsErrorMinLength');
    expect(key(inputSecret, 'secret!'), 'argsErrorPattern');

    final inputFile = field('input_file');
    expect(key(inputFile, 'config/settings.json'), isNull);
    expect(key(inputFile, ''), 'argsErrorMinLength');
    expect(key(inputFile, 'a' * 261), 'argsErrorMaxLength');

    final unicodeField = copy(
      inputStr,
      constraints: const ArgsConstraints(minLength: 2, maxLength: 2),
    );
    expect(key(unicodeField, '😀😀'), isNull);
    expect(key(unicodeField, '😀'), 'argsErrorMinLength');
    expect(key(unicodeField, '😀😀😀'), 'argsErrorMaxLength');
  });

  test('invalid regex patterns do not crash local validation', () {
    final inputStr = field('input_str');
    final invalidPattern = copy(
      inputStr,
      constraints: const ArgsConstraints(pattern: '['),
    );
    expect(key(invalidPattern, 'abc'), isNull);
  });

  test(
    'required fields reject missing values and optional fields allow them',
    () {
      final inputInt = field('input_int');
      final inputStr = field('input_str');
      final options = field('options');
      final toggle = field('switch');

      expect(key(inputInt, null), isNull);
      expect(key(inputStr, null), isNull);
      expect(key(inputStr, ''), 'argsErrorMinLength');
      expect(key(options, null), isNull);
      expect(key(options, []), isNull);
      expect(key(toggle, null), isNull);

      expect(key(copy(inputInt, required: true), null), 'argsErrorRequired');
      expect(key(copy(inputStr, required: true), ''), 'argsErrorRequired');
      expect(key(copy(options, required: true), []), 'argsErrorRequired');
      expect(key(copy(toggle, required: true), null), 'argsErrorRequired');
      expect(key(copy(inputStr, required: true), 'ab'), isNull);
    },
  );

  test('option and multi-option membership keeps raw value types', () {
    final option = field('option');
    expect(key(option, 'high'), isNull);
    expect(key(option, 'medium'), isNull);
    expect(key(option, 'unknown'), 'argsErrorInvalidOption');
    expect(key(option, 1), 'argsErrorInvalidOption');

    final optionInt = field('option_int');
    expect(key(optionInt, 1), isNull);
    expect(key(optionInt, 2), isNull);
    expect(key(optionInt, 1.0), 'argsErrorInvalidOption');
    expect(key(optionInt, 4), 'argsErrorInvalidOption');

    final optionFloat = field('option_float');
    expect(key(optionFloat, 0.5), isNull);
    expect(key(optionFloat, 1.0), isNull);
    expect(key(optionFloat, 1), 'argsErrorInvalidOption');

    final optionBool = field('option_bool');
    expect(key(optionBool, true), isNull);
    expect(key(optionBool, false), isNull);
    expect(key(optionBool, 'true'), 'argsErrorInvalidOption');

    final options = field('options');
    expect(key(options, ['first']), isNull);
    expect(key(options, ['first', 'second', 'third']), isNull);
    expect(key(options, ['first', 'missing']), 'argsErrorInvalidOption');
    expect(key(options, 'first'), 'argsErrorInvalidValue');

    final optionsBool = field('options_bool');
    expect(key(optionsBool, []), isNull);
    expect(key(optionsBool, [true, false]), isNull);
    expect(key(optionsBool, [1]), 'argsErrorInvalidOption');
  });

  test('time, time delta, date time and cron formats are validated', () {
    final time = field('time');
    expect(key(time, '09:30:00'), isNull);
    expect(key(time, '23:59:59'), isNull);
    expect(key(time, '09:30'), isNull);
    expect(key(time, '24:00:00'), 'argsErrorInvalidTime');
    expect(key(time, '9:30:00'), 'argsErrorInvalidTime');
    expect(key(time, 930), 'argsErrorInvalidValue');

    final timeDelta = field('time_delta');
    expect(key(timeDelta, '00 01:00:00'), isNull);
    expect(key(timeDelta, '-01 02:03:04'), isNull);
    expect(key(timeDelta, '01:00:00'), 'argsErrorInvalidTimeDelta');
    expect(key(timeDelta, '00 24:00:00'), 'argsErrorInvalidTimeDelta');

    final dateTime = field('date_time');
    expect(key(dateTime, '2026-10-08 09:00:00'), isNull);
    expect(key(dateTime, '2024-02-29 00:00:00'), isNull);
    expect(key(dateTime, '2026-02-29 00:00:00'), 'argsErrorInvalidDateTime');
    expect(key(dateTime, '2026-13-01 00:00:00'), 'argsErrorInvalidDateTime');
    expect(key(dateTime, '2026-10-08 24:00:00'), 'argsErrorInvalidDateTime');

    final cron = field('cron');
    expect(key(cron, '*/5 * * * *'), isNull);
    expect(key(cron, '*/15 8-18 1,15 * 1-5'), isNull);
    expect(key(cron, '* * * *'), 'argsErrorInvalidCron');
    expect(key(cron, '* * * * * *'), 'argsErrorInvalidCron');
    expect(key(cron, '* * * * ?'), 'argsErrorInvalidCron');
  });

  test('unknown field types defer to the server', () {
    final unknown = copy(field('input_str'), type: 'Mystery', input: 'thing');
    expect(key(unknown, 'anything'), isNull);
  });
}
