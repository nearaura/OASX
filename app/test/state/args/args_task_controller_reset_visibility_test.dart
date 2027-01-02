import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/args/args/args_fake_data_source.dart';
import 'package:oasx/state/args/args/args_fixture_loader.dart';
import 'package:oasx/state/args/args/args_operation_result.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/state/args/tasks/args_task_provider.dart';

import 'args_task_controller_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ArgsFixture fixture;
  late ArgsTaskSnapshot snapshot;

  setUpAll(() async {
    fixture = await loadBundledArgsFixture();
    snapshot = snapshotFrom(fixture);
  });

  test(
    'group reset applies the snapshot returned by the data source',
    () async {
      final container = await loadWith(
        ArgsFakeDataSource.fixture(fixture, delay: Duration.zero),
      );
      final controller = container.read(argsTaskProvider(taskKey).notifier);

      controller.edit(inputInt, 20);
      final result = await controller.resetGroup('input');
      final state = container.read(argsTaskProvider(taskKey));
      expect(result.ok, isTrue);
      expect(state.draftValue(inputInt), 18);
      expect(state.confirmedValue(inputInt), 18);
    },
  );

  test(
    'batch import validates all entries before changing the group',
    () async {
      final container = await loadWith(
        ArgsFakeDataSource.fixture(fixture, delay: Duration.zero),
      );
      final controller = container.read(argsTaskProvider(taskKey).notifier);
      for (final invalid in [
        {'input_int': 20, 'input_int_exclusive': 3},
        {'input_int': 20, 'input_int_readonly': 9},
        {'input_int': 20, 'input_float': 1.0},
        {'input_int': 20, 'input_secret': 'test-secret'},
        {'input_int': 20, 'from_another_group': true},
        {'input_int': '20'},
      ]) {
        final rejected = await controller.importGroup('input', invalid);
        expect(rejected.outcome, ArgsOperationOutcome.validationFailure);
        expect(controller.exportGroup('input')['input_int'], 18);
      }
    },
  );

  test(
    'batch import preserves other drafts and accepts valid group JSON',
    () async {
      final container = await loadWith(
        ArgsFakeDataSource.fixture(fixture, delay: Duration.zero),
      );
      final controller = container.read(argsTaskProvider(taskKey).notifier);
      const inputStr = ArgsFieldKey('input', 'input_str');
      const area = ArgsFieldKey('input_area', 'input_area');
      controller.edit(area, 'not yet saved');
      controller.edit(inputStr, 'draft');
      expect(controller.exportGroup('input')['input_str'], 'hello');

      final result = await controller.importGroup('input', {
        'input_int': 20,
        'input_int_exclusive': 2,
      });
      final state = container.read(argsTaskProvider(taskKey));
      expect(result.ok, isTrue);
      expect(state.confirmedValue(inputInt), 20);
      expect(controller.exportGroup('input')['input_int_exclusive'], 2);
      expect(state.draftValue(inputStr), 'draft');
      expect(state.draftValue(area), 'not yet saved');
      expect((await controller.submitField(area))?.ok, isTrue);
    },
  );

  test('failed reset keeps current values', () async {
    final source = ControlledArgsDataSource(snapshot);
    final container = await loadWith(source);
    final controller = container.read(argsTaskProvider(taskKey).notifier);

    controller.edit(inputInt, 20);
    final result = await controller.resetGroup('input');
    final state = container.read(argsTaskProvider(taskKey));
    expect(result.ok, isFalse);
    expect(state.draftValue(inputInt), 20);
    expect(state.confirmedValue(inputInt), 18);
  });

  test('visibility follows drafts and keeps hidden values', () async {
    final container = await loadWith(ControlledArgsDataSource(snapshot));
    final controller = container.read(argsTaskProvider(taskKey).notifier);
    var state = container.read(argsTaskProvider(taskKey));
    final switchDepends = state.fieldSchema(
      const ArgsFieldKey('switch', 'switch_depends'),
    )!;
    final optionDepends = state.fieldSchema(
      const ArgsFieldKey('option', 'option_depends'),
    )!;

    expect(state.isFieldVisible(switchDepends), isTrue);
    expect(state.isFieldVisible(optionDepends), isFalse);

    controller.edit(switchKey, false);
    state = container.read(argsTaskProvider(taskKey));
    expect(state.isFieldVisible(switchDepends), isFalse);
    expect(
      state.draftValue(const ArgsFieldKey('switch', 'switch_depends')),
      isFalse,
    );
    expect(
      state.draftValue(const ArgsFieldKey('option', 'option_depends')),
      'low',
    );
    expect(state.isFieldVisible(optionDepends), isFalse);
  });
}
