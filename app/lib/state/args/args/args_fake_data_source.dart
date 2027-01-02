import 'package:oasx/state/args/args/args_data_source.dart';
import 'package:oasx/state/args/args/args_operation_result.dart';
import 'package:oasx/state/args/args/args_schema.dart';

typedef ArgsFixtureLoader = Future<ArgsFixture> Function();

class ArgsFakeDataSource implements ArgsDataSource {
  ArgsFakeDataSource.fixture(
    ArgsFixture fixture, {
    this.delay = const Duration(milliseconds: 300),
  }) : _fixture = fixture,
       _loader = null;

  ArgsFakeDataSource.loader(
    ArgsFixtureLoader loader, {
    this.delay = const Duration(milliseconds: 300),
  }) : _fixture = null,
       _loader = loader;

  final ArgsFixture? _fixture;
  final ArgsFixtureLoader? _loader;
  final Duration delay;

  ArgsFixture? _loaded;
  Map<String, Map<String, Object?>>? _values;

  Future<ArgsFixture> _ensure(ArgsTaskKey key) async {
    var fixture = _loaded;
    if (fixture == null) {
      fixture = _fixture ?? await _loader!();
      if (fixture.task != key.task) {
        throw FormatException(
          'args fixture task ${fixture.task} does not match ${key.task}',
        );
      }
      _loaded = fixture;
      _values = _copyValues(fixture.values);
    }
    if (fixture.task != key.task) {
      throw FormatException(
        'args fixture task ${fixture.task} does not match ${key.task}',
      );
    }
    return fixture;
  }

  Future<void> _wait() async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
  }

  @override
  Future<ArgsTaskSnapshot> load(ArgsTaskKey key) async {
    final fixture = await _ensure(key);
    await _wait();
    return _snapshot(fixture, _values!);
  }

  @override
  Future<ArgsOperationResult> set({
    required ArgsTaskKey key,
    required ArgsFieldKey field,
    required Object? value,
  }) async {
    final fixture = await _ensure(key);
    final schema = _findField(fixture, field);
    if (schema == null) return const ArgsOperationResult.failure();
    await _wait();
    _values![field.group]![field.name] = _copy(value);
    return ArgsOperationResult.success(snapshot: _snapshot(fixture, _values!));
  }

  @override
  Future<ArgsOperationResult> setGroup({
    required ArgsTaskKey key,
    required String group,
    required Map<String, Object?> values,
  }) async {
    final fixture = await _ensure(key);
    if (_findGroup(fixture, group) == null) {
      return const ArgsOperationResult.failure();
    }
    await _wait();
    final groupValues = _values!.putIfAbsent(group, () => {});
    for (final entry in values.entries) {
      groupValues[entry.key] = _copy(entry.value);
    }
    return ArgsOperationResult.success(snapshot: _snapshot(fixture, _values!));
  }

  @override
  Future<ArgsOperationResult> resetField({
    required ArgsTaskKey key,
    required ArgsFieldKey field,
  }) async {
    final fixture = await _ensure(key);
    final schema = _findField(fixture, field);
    if (schema == null) return const ArgsOperationResult.failure();
    await _wait();
    _values![field.group]![field.name] = _copy(schema.defaultValue);
    return ArgsOperationResult.success(snapshot: _snapshot(fixture, _values!));
  }

  @override
  Future<ArgsOperationResult> resetGroup({
    required ArgsTaskKey key,
    required String group,
  }) async {
    final fixture = await _ensure(key);
    final schema = _findGroup(fixture, group);
    if (schema == null) return const ArgsOperationResult.failure();
    await _wait();
    for (final field in schema.fields) {
      _values![group]![field.name] = _copy(field.defaultValue);
    }
    return ArgsOperationResult.success(snapshot: _snapshot(fixture, _values!));
  }

  static ArgsFieldSchema? _findField(ArgsFixture fixture, ArgsFieldKey key) {
    for (final group in fixture.groups) {
      if (group.id != key.group) continue;
      for (final field in group.fields) {
        if (field.name == key.name) return field;
      }
    }
    return null;
  }

  static ArgsGroupSchema? _findGroup(ArgsFixture fixture, String id) {
    for (final group in fixture.groups) {
      if (group.id == id) return group;
    }
    return null;
  }

  static ArgsTaskSnapshot _snapshot(
    ArgsFixture fixture,
    Map<String, Map<String, Object?>> values,
  ) {
    return ArgsTaskSnapshot(
      task: fixture.task,
      groups: fixture.groups,
      values: _copyValues(values),
    );
  }

  static Map<String, Map<String, Object?>> _copyValues(
    Map<String, Map<String, Object?>> source,
  ) {
    return {
      for (final group in source.entries)
        group.key: {
          for (final field in group.value.entries)
            field.key: _copy(field.value),
        },
    };
  }

  static Object? _copy(Object? value) {
    if (value is List) return [for (final item in value) _copy(item)];
    if (value is Map) {
      return {
        for (final entry in value.entries)
          entry.key.toString(): _copy(entry.value),
      };
    }
    return value;
  }
}
