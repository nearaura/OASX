import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/args/args/args_data_source.dart';
import 'package:oasx/state/args/args/args_operation_result.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/state/args/tasks/args_task_provider.dart';

const taskKey = ArgsTaskKey('instance', 'DebugTask');
const inputInt = ArgsFieldKey('input', 'input_int');
const inputSecret = ArgsFieldKey('input', 'input_secret');
const inputStr = ArgsFieldKey('input', 'input_str');
const switchKey = ArgsFieldKey('switch', 'switch');

ArgsTaskSnapshot snapshotFrom(ArgsFixture fixture) {
  return ArgsTaskSnapshot(
    task: fixture.task,
    groups: fixture.groups,
    values: fixture.values,
  );
}

ProviderContainer containerWith(ArgsDataSource source) {
  final container = ProviderContainer(
    overrides: [argsDataSourceProvider.overrideWithValue(source)],
  );
  addTearDown(container.dispose);
  return container;
}

Future<ProviderContainer> loadWith(ArgsDataSource source) async {
  final container = containerWith(source);
  final controller = container.read(argsTaskProvider(taskKey).notifier);
  await controller.load();
  return container;
}

ArgsTaskSnapshot snapshotWith(
  ArgsTaskSnapshot base,
  Map<ArgsFieldKey, Object?> updates,
) {
  final values = _copyValues(base.values);
  for (final entry in updates.entries) {
    values.putIfAbsent(entry.key.group, () => {})[entry.key.name] = _copyValue(
      entry.value,
    );
  }
  return ArgsTaskSnapshot(task: base.task, groups: base.groups, values: values);
}

Map<String, Map<String, Object?>> _copyValues(
  Map<String, Map<String, Object?>> source,
) {
  return {
    for (final group in source.entries)
      group.key: {
        for (final field in group.value.entries)
          field.key: _copyValue(field.value),
      },
  };
}

Object? _copyValue(Object? value) {
  if (value is List) return [for (final item in value) _copyValue(item)];
  if (value is Map) {
    return {
      for (final entry in value.entries)
        entry.key.toString(): _copyValue(entry.value),
    };
  }
  return value;
}

class ControlledArgsDataSource implements ArgsDataSource {
  ControlledArgsDataSource(this.snapshot);

  ArgsTaskSnapshot snapshot;
  final List<Completer<ArgsOperationResult>> setCompleters = [];
  int setCalls = 0;

  @override
  Future<ArgsTaskSnapshot> load(ArgsTaskKey key) async => snapshot;

  @override
  Future<ArgsOperationResult> set({
    required ArgsTaskKey key,
    required ArgsFieldKey field,
    required Object? value,
  }) {
    setCalls++;
    final completer = Completer<ArgsOperationResult>();
    setCompleters.add(completer);
    return completer.future;
  }

  @override
  Future<ArgsOperationResult> setGroup({
    required ArgsTaskKey key,
    required String group,
    required Map<String, Object?> values,
  }) async => const ArgsOperationResult.failure();

  @override
  Future<ArgsOperationResult> resetField({
    required ArgsTaskKey key,
    required ArgsFieldKey field,
  }) async => const ArgsOperationResult.failure();

  @override
  Future<ArgsOperationResult> resetGroup({
    required ArgsTaskKey key,
    required String group,
  }) async => const ArgsOperationResult.failure();
}
