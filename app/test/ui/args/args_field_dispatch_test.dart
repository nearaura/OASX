import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/args/args/args_fixture_loader.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/ui/args/components/args_button.dart';
import 'package:oasx/ui/args/components/args_cron_control.dart';
import 'package:oasx/ui/args/components/args_field_control.dart';
import 'package:oasx/ui/args/components/args_option.dart';
import 'package:oasx/ui/args/components/args_options.dart';
import 'package:oasx/ui/args/components/args_path_control.dart';
import 'package:oasx/ui/args/components/args_slider.dart';
import 'package:oasx/ui/args/components/args_switch.dart';
import 'package:oasx/ui/args/components/args_text_input.dart';
import 'package:oasx/ui/args/components/args_time_control.dart';
import 'package:oasx/ui/args/components/args_unknown_field.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ArgsFixture fixture;

  setUpAll(() async {
    fixture = await loadBundledArgsFixture();
  });

  ArgsControlRequest requestFor(ArgsFieldSchema field) {
    return ArgsControlRequest(
      field: field,
      value: null,
      onChanged: (_) {},
      enabled: true,
    );
  }

  test('dispatch registry matches every fixture control combination', () {
    final combinations = {
      for (final field in fixture.fields) argsControlKey(field),
    };
    expect(argsControlBuilders.keys.toSet(), combinations);
    expect(argsControlBuilders.length, 18);
  });

  test('unknown fixture combinations fall back to the reserved field view', () {
    const unknown = ArgsFieldSchema(
      group: 'coverage',
      name: 'list_time',
      type: 'array',
      input: null,
      rawType: 'array',
      rawInput: null,
      title: '时间数组',
      description: null,
      icon: null,
      hidden: false,
      readOnly: false,
      writeOnly: false,
      depends: [],
      defaultValue: null,
      required: false,
      constraints: ArgsConstraints(),
      options: [],
      raw: {'type': 'array'},
    );

    expect(buildArgsFieldControl(requestFor(unknown)), isA<ArgsUnknownField>());
  });

  test('each fixture combination builds a control or read-only fallback', () {
    const textCombinations = {
      'Input/int',
      'Input/float',
      'Input/str',
      'Input/secret_str',
      'InputArea/str',
      'InputArea/secret_str',
    };
    const sliderCombinations = {'Slider/int', 'Slider/float'};

    for (final field in fixture.fields) {
      final combination = argsControlKey(field);
      final widget = buildArgsFieldControl(requestFor(field));
      if (textCombinations.contains(combination)) {
        expect(widget, isA<ArgsTextInput>(), reason: combination);
        final textWidget = widget as ArgsTextInput;
        expect(
          textWidget.multiline,
          field.type == 'InputArea',
          reason: combination,
        );
      } else if (combination == 'Input/file' || combination == 'Input/path') {
        expect(widget, isA<ArgsPathControl>(), reason: combination);
      } else if (combination == 'Cron/') {
        expect(widget, isA<ArgsCronControl>(), reason: combination);
      } else if (sliderCombinations.contains(combination)) {
        expect(widget, isA<ArgsSlider>(), reason: combination);
      } else if (combination == 'Time/' ||
          combination == 'TimeDelta/' ||
          combination == 'DateTime/') {
        expect(widget, isA<ArgsTimeControl>(), reason: combination);
      } else if (combination == 'Switch/') {
        expect(widget, isA<ArgsSwitch>(), reason: combination);
      } else if (combination == 'Button/') {
        expect(widget, isA<ArgsButton>(), reason: combination);
      } else if (combination == 'Option/') {
        expect(widget, isA<ArgsOptionControl>(), reason: combination);
      } else if (combination == 'Options/') {
        expect(widget, isA<ArgsOptionsControl>(), reason: combination);
      } else {
        fail('No expectation for $combination');
      }
    }
  });
}
