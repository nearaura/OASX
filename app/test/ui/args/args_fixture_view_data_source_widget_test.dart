import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/args/args/args_data_source.dart';
import 'package:oasx/state/args/args/args_fake_data_source.dart';
import 'package:oasx/state/args/args/args_operation_result.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/ui/args/common/args_timing.dart';
import 'package:oasx/ui/args/groups/args_group_outline.dart';
import 'package:oasx/ui/common/feedback.dart';

import 'args_fixture_view_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const inputInt = ArgsFieldKey('input', 'input_int');
  const inputSecret = ArgsFieldKey('input', 'input_secret');

  late ArgsFixture fixture;

  setUpAll(() async {
    fixture = await loadArgsFixtureForTest();
  });

  testWidgets(
    'group reset applies the snapshot immediately and names the group',
    (tester) async {
      await pumpArgsFixtureView(
        tester,
        fixture: fixture,
        size: const Size(1000, 12000),
      );
      final field = find.byType(TextField).first;
      await tester.enterText(field, '20');
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller?.text,
        '20',
      );

      await tester.tap(find.byTooltip('重置分组').first);
      await tester.pumpAndSettle();
      expect(find.text('确认重置'), findsNothing);
      expect(find.text('已重置「输入」分组'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller?.text,
        '18',
      );
      await tester.pump(feedbackDurationMax);
      await tester.pumpAndSettle();
    },
  );

  testWidgets('field reset uses the data source result', (tester) async {
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      size: const Size(1000, 12000),
    );
    final field = find.byType(TextField).first;
    await tester.enterText(field, '20');
    await tester.pump();

    final row = find.byKey(const ValueKey(inputInt));
    await tester.tap(
      find.descendant(of: row, matching: find.byTooltip('重置字段')),
    );
    await tester.pump();
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller?.text,
      '18',
    );
    await tester.pump(feedbackDurationMax);
    await tester.pumpAndSettle();
  });

  testWidgets('invalid values show errors and are not written back', (
    tester,
  ) async {
    final source = _CountingDataSource(
      ArgsFakeDataSource.fixture(fixture, delay: Duration.zero),
    );
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      createDataSource: (_) => source,
    );
    final field = find.byType(TextField).first;
    expect(tester.widget<TextField>(field).controller?.text, '18');

    await tester.enterText(field, '-1');
    await tester.pump();
    expect(find.text('不能小于 0'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.pump(kArgsTextDebounce);
    expect(source.setCalls, 0);

    await tester.enterText(field, '200');
    await tester.pump();
    expect(find.text('不能大于 150'), findsOneWidget);
    await tester.pump(kArgsTextDebounce);
    expect(source.setCalls, 0);

    await tester.enterText(field, '20');
    await tester.pump();
    expect(find.text('不能大于 150'), findsNothing);
    await tester.pump(kArgsTextDebounce);
    await tester.pump();
    expect(source.setCalls, 1);
    await tester.pump(feedbackDurationMax);
    await tester.pumpAndSettle();
  });

  testWidgets('pending writes show no progress indicator', (tester) async {
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      createDataSource: (_) => _DelayedSetDataSource(
        ArgsFakeDataSource.fixture(fixture, delay: Duration.zero),
        setDelay: const Duration(milliseconds: 300),
      ),
    );
    final field = find.byType(TextField).first;
    await tester.enterText(field, '20');
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.pump(kArgsTextDebounce);
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller?.text,
      '20',
    );
    await tester.pump(feedbackDurationMax);
    await tester.pumpAndSettle();
  });

  testWidgets('success refreshes the control from the returned snapshot', (
    tester,
  ) async {
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      createDataSource: (_) => _ReplaceSetDataSource(
        ArgsFakeDataSource.fixture(fixture, delay: Duration.zero),
        fieldKey: inputInt,
        replacement: 25,
      ),
    );
    final field = find.byType(TextField).first;
    await tester.enterText(field, '20');
    await tester.pump();
    await tester.pump(kArgsTextDebounce);
    await tester.pump();
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller?.text,
      '25',
    );
    await tester.pump(feedbackDurationMax);
    await tester.pumpAndSettle();
  });

  testWidgets(
    'writeOnly success clears the field and never shows the server value',
    (tester) async {
      await pumpArgsFixtureView(
        tester,
        fixture: fixture,
        size: const Size(1000, 12000),
      );
      final row = find.byKey(const ValueKey(inputSecret));
      final field = find.descendant(of: row, matching: find.byType(TextField));
      await tester.enterText(field, 'newsecret');
      await tester.pump();
      expect(tester.widget<TextField>(field).controller?.text, 'newsecret');

      await tester.pump(kArgsTextDebounce);
      await tester.pump();
      await tester.pump();
      expect(tester.widget<TextField>(field).controller?.text, isEmpty);
      expect(tester.widget<TextField>(field).obscureText, isFalse);
      await tester.pump(feedbackDurationMax);
      await tester.pumpAndSettle();
    },
  );

  testWidgets('wide fixture page shows right-side outline and jumps', (
    tester,
  ) async {
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      size: const Size(1200, 1400),
    );
    expect(find.byType(ArgsGroupOutline), findsOneWidget);
    expect(find.text('11 个分组'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('argsGroupOutline:input')),
      findsOneWidget,
    );

    final header = find.byKey(const ValueKey('argsGroupHeader:input'));
    await tester.ensureVisible(header);
    await tester.tapAt(tester.getBottomLeft(header) + const Offset(20, -6));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey(inputInt)), findsNothing);

    await tester.tap(find.byKey(const ValueKey('argsGroupOutline:input')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey(inputInt)), findsOneWidget);
  });

  testWidgets('fixture page hides right-side outline below threshold', (
    tester,
  ) async {
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      size: const Size(1199, 1400),
    );
    expect(find.byType(ArgsGroupOutline), findsNothing);
    expect(find.text('11 个分组'), findsNothing);
  });

  testWidgets('outline follows absolute width across ratio and resize', (
    tester,
  ) async {
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      size: const Size(1000, 400),
    );
    expect(find.byType(ArgsGroupOutline), findsNothing);

    tester.view.physicalSize = const Size(1200, 400);
    await tester.pumpAndSettle();
    expect(find.byType(ArgsGroupOutline), findsOneWidget);

    tester.view.physicalSize = const Size(1199, 400);
    await tester.pumpAndSettle();
    expect(find.byType(ArgsGroupOutline), findsNothing);
  });
}

class _CountingDataSource implements ArgsDataSource {
  _CountingDataSource(this.inner);

  final ArgsDataSource inner;
  int setCalls = 0;

  @override
  Future<ArgsTaskSnapshot> load(ArgsTaskKey key) => inner.load(key);

  @override
  Future<ArgsOperationResult> set({
    required ArgsTaskKey key,
    required ArgsFieldKey field,
    required Object? value,
  }) {
    setCalls++;
    return inner.set(key: key, field: field, value: value);
  }

  @override
  Future<ArgsOperationResult> setGroup({
    required ArgsTaskKey key,
    required String group,
    required Map<String, Object?> values,
  }) => inner.setGroup(key: key, group: group, values: values);

  @override
  Future<ArgsOperationResult> resetField({
    required ArgsTaskKey key,
    required ArgsFieldKey field,
  }) => inner.resetField(key: key, field: field);

  @override
  Future<ArgsOperationResult> resetGroup({
    required ArgsTaskKey key,
    required String group,
  }) => inner.resetGroup(key: key, group: group);
}

class _DelayedSetDataSource implements ArgsDataSource {
  _DelayedSetDataSource(this.inner, {required this.setDelay});

  final ArgsDataSource inner;
  final Duration setDelay;

  @override
  Future<ArgsTaskSnapshot> load(ArgsTaskKey key) => inner.load(key);

  @override
  Future<ArgsOperationResult> set({
    required ArgsTaskKey key,
    required ArgsFieldKey field,
    required Object? value,
  }) async {
    await Future<void>.delayed(setDelay);
    return inner.set(key: key, field: field, value: value);
  }

  @override
  Future<ArgsOperationResult> setGroup({
    required ArgsTaskKey key,
    required String group,
    required Map<String, Object?> values,
  }) => inner.setGroup(key: key, group: group, values: values);

  @override
  Future<ArgsOperationResult> resetField({
    required ArgsTaskKey key,
    required ArgsFieldKey field,
  }) => inner.resetField(key: key, field: field);

  @override
  Future<ArgsOperationResult> resetGroup({
    required ArgsTaskKey key,
    required String group,
  }) => inner.resetGroup(key: key, group: group);
}

class _ReplaceSetDataSource implements ArgsDataSource {
  _ReplaceSetDataSource(
    this.inner, {
    required this.fieldKey,
    required this.replacement,
  });

  final ArgsDataSource inner;
  final ArgsFieldKey fieldKey;
  final Object? replacement;

  @override
  Future<ArgsTaskSnapshot> load(ArgsTaskKey key) => inner.load(key);

  @override
  Future<ArgsOperationResult> set({
    required ArgsTaskKey key,
    required ArgsFieldKey field,
    required Object? value,
  }) async {
    final result = await inner.set(key: key, field: field, value: value);
    final snapshot = result.snapshot;
    if (snapshot == null) return result;
    final values = {
      for (final group in snapshot.values.entries)
        group.key: Map<String, Object?>.from(group.value),
    };
    values.putIfAbsent(fieldKey.group, () => {})[fieldKey.name] = replacement;
    return ArgsOperationResult.success(
      snapshot: ArgsTaskSnapshot(
        task: snapshot.task,
        groups: snapshot.groups,
        values: values,
      ),
    );
  }

  @override
  Future<ArgsOperationResult> setGroup({
    required ArgsTaskKey key,
    required String group,
    required Map<String, Object?> values,
  }) => inner.setGroup(key: key, group: group, values: values);

  @override
  Future<ArgsOperationResult> resetField({
    required ArgsTaskKey key,
    required ArgsFieldKey field,
  }) => inner.resetField(key: key, field: field);

  @override
  Future<ArgsOperationResult> resetGroup({
    required ArgsTaskKey key,
    required String group,
  }) => inner.resetGroup(key: key, group: group);
}
