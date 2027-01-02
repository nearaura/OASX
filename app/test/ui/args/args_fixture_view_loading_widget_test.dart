import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/ui/args/groups/args_field_row.dart';

import 'args_fixture_view_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ArgsFixture fixture;

  setUpAll(() async {
    fixture = await loadArgsFixtureForTest();
  });

  testWidgets('fixture page shows a loading state', (tester) async {
    final loader = Completer<ArgsFixture>();
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      loadFixture: () => loader.future,
    );
    expect(find.text('正在加载参数夹具…'), findsOneWidget);

    loader.complete(fixture);
    await tester.pumpAndSettle();
    expect(find.byType(ArgsFieldRow), findsWidgets);
  });

  testWidgets('fixture page shows an empty state', (tester) async {
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      loadFixture: () async => const ArgsFixture(
        version: 1,
        task: 'EmptyTask',
        groups: [],
        values: {},
        cards: [],
      ),
    );
    expect(find.text('没有可显示的参数。'), findsOneWidget);
  });

  testWidgets('fixture page shows an error and retries', (tester) async {
    var attempts = 0;
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      loadFixture: () async {
        attempts++;
        if (attempts == 1) throw Exception('boom');
        return fixture;
      },
    );
    expect(find.textContaining('参数夹具加载失败'), findsOneWidget);

    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.byType(ArgsFieldRow), findsWidgets);
  });
}
