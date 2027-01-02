import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/ui/args/groups/args_group_outline.dart';

import 'args_fixture_view_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ArgsFixture fixture;

  setUpAll(() async {
    fixture = await loadArgsFixtureForTest();
  });

  testWidgets('outline follows main scroll position', (tester) async {
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      size: const Size(1200, 2000),
    );
    expect(
      find.byKey(const ValueKey('argsGroupOutlineActive:input')),
      findsOneWidget,
    );

    final mainList = find.byKey(const ValueKey('argsTaskMainList'));
    final header = find.byKey(const ValueKey('argsGroupHeader:input_area'));
    final mainRect = tester.getRect(mainList);
    final delta = tester.getRect(header).top - mainRect.top;

    await tester.dragFrom(
      Offset(mainRect.left + 8, mainRect.center.dy),
      Offset(0, -delta),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('argsGroupOutlineActive:input_area')),
      findsOneWidget,
    );

    await tester.dragFrom(
      Offset(mainRect.left + 8, mainRect.center.dy),
      Offset(0, delta),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('argsGroupOutlineActive:input')),
      findsOneWidget,
    );
  });

  testWidgets('outline tap scrolls to a deep group and highlights it', (
    tester,
  ) async {
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      size: const Size(1200, 1400),
    );
    final header = find.byKey(const ValueKey('argsGroupHeader:options'));
    final before = tester.getRect(header).top;

    await tester.tap(find.byKey(const ValueKey('argsGroupOutline:options')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('argsGroupOutlineActive:options')),
      findsOneWidget,
    );
    final mainRect = tester.getRect(
      find.byKey(const ValueKey('argsTaskMainList')),
    );
    final after = tester.getRect(header);
    expect(after.top, lessThan(before - 100));
    expect(after.top, greaterThanOrEqualTo(mainRect.top));
    expect(after.top, lessThan(mainRect.bottom));
  });

  testWidgets('active outline item stays visible after main content scrolls', (
    tester,
  ) async {
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      size: const Size(1200, 400),
    );
    final mainList = find.byKey(const ValueKey('argsTaskMainList'));
    final mainRect = tester.getRect(mainList);
    final outlineRect = tester.getRect(find.byType(ArgsGroupOutline));
    final optionsItem = find.byKey(const ValueKey('argsGroupOutline:options'));
    expect(tester.getRect(optionsItem).top, greaterThan(outlineRect.bottom));

    await tester.dragFrom(
      Offset(mainRect.left + 8, mainRect.center.dy),
      const Offset(0, -10000),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('argsGroupOutlineActive:options')),
      findsOneWidget,
    );
    final activeRect = tester.getRect(optionsItem);
    expect(activeRect.top, greaterThanOrEqualTo(outlineRect.top));
    expect(activeRect.bottom, lessThanOrEqualTo(outlineRect.bottom));
  });
}
