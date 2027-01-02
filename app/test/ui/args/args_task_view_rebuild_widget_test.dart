import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/ui/args/common/args_field_label.dart';
import 'package:oasx/ui/args/groups/args_field_row.dart';
import 'package:oasx/ui/args/groups/args_group_card.dart';
import 'package:oasx/ui/args/groups/args_group_outline.dart';
import 'package:oasx/ui/args/tasks/args_task_view.dart';

import 'args_fixture_view_test_support.dart';

class _RebuildRecorder {
  final Map<Type, int> counts = {};
  int total = 0;

  void start() {
    total = 0;
    counts.clear();
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      total++;
      final type = element.widget.runtimeType;
      counts[type] = (counts[type] ?? 0) + 1;
    };
  }

  int count(Type type) => counts[type] ?? 0;

  void stop() => debugOnRebuildDirtyWidget = null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ArgsFixture fixture;
  setUpAll(() async {
    fixture = await loadArgsFixtureForTest();
  });

  testWidgets('scrolling across a group boundary only rebuilds the outline', (
    tester,
  ) async {
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      size: const Size(1200, 900),
    );
    final recorder = _RebuildRecorder();
    addTearDown(recorder.stop);

    final mainList = find.byKey(const ValueKey('argsTaskMainList'));
    final scrollable = tester.state<ScrollableState>(
      find.descendant(of: mainList, matching: find.byType(Scrollable)).first,
    );
    final mainRect = tester.getRect(mainList);
    final header = tester.getRect(
      find.byKey(const ValueKey('argsGroupHeader:input_area')),
    );
    final delta = header.top - mainRect.top;
    expect(delta, greaterThan(0));

    recorder.start();
    scrollable.position.jumpTo(scrollable.position.pixels + delta + 1);
    await tester.pump();
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('argsGroupOutlineActive:input_area')),
      findsOneWidget,
    );
    expect(recorder.count(ArgsTaskView), 0);
    expect(recorder.count(ArgsGroupCard), 0);
    expect(recorder.count(ArgsFieldRow), 0);
    expect(recorder.count(ArgsFieldLabel), 0);
    expect(recorder.count(TextField), 0);
    expect(recorder.count(ArgsGroupOutline), greaterThan(0));
  });

  testWidgets('resizing within a breakpoint does not rebuild rows or cards', (
    tester,
  ) async {
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      size: const Size(1000, 900),
    );
    final recorder = _RebuildRecorder();
    addTearDown(recorder.stop);

    recorder.start();
    for (final width in [1000.0, 994.0, 1008.0, 988.0]) {
      tester.view.physicalSize = Size(width, 900);
      await tester.pump();
    }

    expect(find.byType(ArgsGroupOutline), findsNothing);
    expect(recorder.count(ArgsTaskView), 0);
    expect(recorder.count(ArgsGroupCard), 0);
    expect(recorder.count(ArgsFieldRow), 0);
    expect(recorder.count(ArgsFieldLabel), 0);
    expect(recorder.count(TextField), 0);
  });

  testWidgets('outline tap scrolls to a group without rebuilding field rows', (
    tester,
  ) async {
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      size: const Size(1200, 1400),
    );
    final recorder = _RebuildRecorder();
    addTearDown(recorder.stop);

    recorder.start();
    await tester.tap(find.byKey(const ValueKey('argsGroupOutline:options')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('argsGroupOutlineActive:options')),
      findsOneWidget,
    );
    expect(recorder.count(ArgsGroupCard), 0);
    expect(recorder.count(ArgsFieldRow), 0);
    expect(recorder.count(TextField), 0);
  });
}
