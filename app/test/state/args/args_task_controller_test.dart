import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/args/args/args_fixture_loader.dart';
import 'package:oasx/state/args/args/args_operation_result.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/state/args/args/args_validator.dart';
import 'package:oasx/state/args/tasks/args_task_provider.dart';
import 'package:oasx/state/args/tasks/args_task_state.dart';

import 'args_task_controller_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ArgsFixture fixture;
  late ArgsTaskSnapshot snapshot;

  setUpAll(() async {
    fixture = await loadBundledArgsFixture();
    snapshot = snapshotFrom(fixture);
  });

  test('load keeps writeOnly values out of confirmed and draft', () async {
    final container = await loadWith(ControlledArgsDataSource(snapshot));
    final state = container.read(argsTaskProvider(taskKey));

    expect(state.phase, ArgsTaskPhase.ready);
    expect(state.confirmedValue(inputInt), 18);
    expect(state.draftValue(inputInt), 18);
    expect(state.confirmedValue(inputSecret), isNull);
    expect(state.draftValue(inputSecret), isNull);
    expect(state.isPending(inputInt), isFalse);
  });

  test('invalid draft is kept and does not send a request', () async {
    final source = ControlledArgsDataSource(snapshot);
    final container = await loadWith(source);
    final controller = container.read(argsTaskProvider(taskKey).notifier);

    controller.edit(inputInt, 'abc');
    var state = container.read(argsTaskProvider(taskKey));
    expect(state.draftValue(inputInt), 'abc');
    expect(state.errorFor(inputInt)?.key, 'argsErrorInvalidInteger');
    expect(state.isPending(inputInt), isFalse);

    final result = await controller.submitField(inputInt);
    state = container.read(argsTaskProvider(taskKey));
    expect(result, isNull);
    expect(source.setCalls, 0);
    expect(state.isPending(inputInt), isFalse);
    expect(state.errorFor(inputInt)?.key, 'argsErrorInvalidInteger');
  });

  test('pending starts only when a valid set is sent', () async {
    final source = ControlledArgsDataSource(snapshot);
    final container = await loadWith(source);
    final controller = container.read(argsTaskProvider(taskKey).notifier);

    controller.edit(inputInt, 20);
    final future = controller.submitField(inputInt);
    expect(
      container.read(argsTaskProvider(taskKey)).isPending(inputInt),
      isTrue,
    );
    expect(source.setCalls, 1);

    source.setCompleters.single.complete(
      ArgsOperationResult.success(
        snapshot: snapshotWith(snapshot, {inputInt: 20}),
      ),
    );
    final result = await future;
    final state = container.read(argsTaskProvider(taskKey));
    expect(result?.ok, isTrue);
    expect(state.isPending(inputInt), isFalse);
    expect(state.draftValue(inputInt), 20);
    expect(state.confirmedValue(inputInt), 20);
  });

  test(
    'writeOnly success clears the draft and keeps confirmed empty',
    () async {
      final source = ControlledArgsDataSource(snapshot);
      final container = await loadWith(source);
      final controller = container.read(argsTaskProvider(taskKey).notifier);

      controller.edit(inputSecret, 'newsecret');
      final future = controller.submitField(inputSecret);
      expect(
        container.read(argsTaskProvider(taskKey)).isPending(inputSecret),
        isTrue,
      );
      source.setCompleters.single.complete(
        ArgsOperationResult.success(
          snapshot: snapshotWith(snapshot, {inputSecret: 'new-secret'}),
        ),
      );
      await future;
      final state = container.read(argsTaskProvider(taskKey));
      expect(state.draftValue(inputSecret), isNull);
      expect(state.confirmedValue(inputSecret), isNull);
      expect(state.isPending(inputSecret), isFalse);
    },
  );

  test('a stale response keeps a newer draft', () async {
    final source = ControlledArgsDataSource(snapshot);
    final container = await loadWith(source);
    final controller = container.read(argsTaskProvider(taskKey).notifier);

    controller.edit(inputInt, 20);
    final first = controller.submitField(inputInt);
    controller.edit(inputInt, 21);
    source.setCompleters.single.complete(
      ArgsOperationResult.success(
        snapshot: snapshotWith(snapshot, {inputInt: 20}),
      ),
    );
    await first;
    final state = container.read(argsTaskProvider(taskKey));
    expect(state.draftValue(inputInt), 21);
    expect(state.confirmedValue(inputInt), 20);
    expect(state.isPending(inputInt), isFalse);
  });

  test('an old response does not clear a newer pending request', () async {
    final source = ControlledArgsDataSource(snapshot);
    final container = await loadWith(source);
    final controller = container.read(argsTaskProvider(taskKey).notifier);

    controller.edit(inputInt, 20);
    final first = controller.submitField(inputInt);
    controller.edit(inputInt, 21);
    final second = controller.submitField(inputInt);
    expect(source.setCompleters, hasLength(2));

    source.setCompleters[0].complete(
      ArgsOperationResult.success(
        snapshot: snapshotWith(snapshot, {inputInt: 20}),
      ),
    );
    await first;
    var state = container.read(argsTaskProvider(taskKey));
    expect(state.isPending(inputInt), isTrue);
    expect(state.draftValue(inputInt), 21);

    source.setCompleters[1].complete(
      ArgsOperationResult.success(
        snapshot: snapshotWith(snapshot, {inputInt: 21}),
      ),
    );
    await second;
    state = container.read(argsTaskProvider(taskKey));
    expect(state.isPending(inputInt), isFalse);
    expect(state.draftValue(inputInt), 21);
    expect(state.confirmedValue(inputInt), 21);
  });

  test('failure keeps the input and reports the server error', () async {
    final source = ControlledArgsDataSource(snapshot);
    final container = await loadWith(source);
    final controller = container.read(argsTaskProvider(taskKey).notifier);

    controller.edit(inputInt, 20);
    final future = controller.submitField(inputInt);
    source.setCompleters.single.complete(
      const ArgsOperationResult.failure(
        error: ArgsValidationError('argsErrorServerRejected'),
      ),
    );
    await future;
    final state = container.read(argsTaskProvider(taskKey));
    expect(state.draftValue(inputInt), 20);
    expect(state.confirmedValue(inputInt), 18);
    expect(state.isPending(inputInt), isFalse);
    expect(state.errorFor(inputInt)?.key, 'argsErrorServerRejected');
  });

  test('an older failure does not clear a newer pending request', () async {
    final source = ControlledArgsDataSource(snapshot);
    final container = await loadWith(source);
    final controller = container.read(argsTaskProvider(taskKey).notifier);

    controller.edit(inputInt, 20);
    final first = controller.submitField(inputInt);
    controller.edit(inputInt, 21);
    final second = controller.submitField(inputInt);

    source.setCompleters[0].complete(
      const ArgsOperationResult.failure(messageKey: 'argsOperationFailed'),
    );
    await first;
    var state = container.read(argsTaskProvider(taskKey));
    expect(state.isPending(inputInt), isTrue);
    expect(state.draftValue(inputInt), 21);
    expect(state.errorFor(inputInt), isNull);

    source.setCompleters[1].complete(
      ArgsOperationResult.success(
        snapshot: snapshotWith(snapshot, {inputInt: 21}),
      ),
    );
    await second;
    state = container.read(argsTaskProvider(taskKey));
    expect(state.isPending(inputInt), isFalse);
    expect(state.confirmedValue(inputInt), 21);
  });

  test('post_edit merges into other fields', () async {
    final source = ControlledArgsDataSource(snapshot);
    final container = await loadWith(source);
    final controller = container.read(argsTaskProvider(taskKey).notifier);

    controller.edit(inputInt, 20);
    final future = controller.submitField(inputInt);
    source.setCompleters.single.complete(
      ArgsOperationResult.success(
        snapshot: snapshotWith(snapshot, {inputInt: 20}),
        postEdit: {inputStr: 'server-edit'},
      ),
    );
    await future;
    final state = container.read(argsTaskProvider(taskKey));
    expect(state.draftValue(inputStr), 'server-edit');
    expect(state.confirmedValue(inputStr), 'server-edit');
  });
}
