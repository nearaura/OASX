import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/args/args/args_schema.dart';

import 'args_fixture_view_test_support.dart';

Finder _action(String tooltip) => find.byTooltip(tooltip).first;

Finder _input(String name) => find.descendant(
  of: find.byKey(ValueKey(ArgsFieldKey('input', name))),
  matching: find.byType(TextField),
);

String? _value(WidgetTester tester, String name) =>
    tester.widget<TextField>(_input(name)).controller?.text;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ArgsFixture fixture;
  setUpAll(() async => fixture = await loadArgsFixtureForTest());

  testWidgets(
    'group header keeps actions in order and separate from collapse',
    (tester) async {
      await pumpArgsFixtureView(
        tester,
        fixture: fixture,
        size: const Size(400, 1400),
      );
      final actions = [
        _action('重置分组'),
        _action('导入分组'),
        _action('导出分组（复制 JSON）'),
        _action('折叠分组'),
      ];
      for (var i = 1; i < actions.length; i++) {
        expect(
          tester.getCenter(actions[i]).dx,
          greaterThan(tester.getCenter(actions[i - 1]).dx),
        );
      }

      await tester.tap(actions[1]);
      await tester.pumpAndSettle();
      final dialog = find.byType(Dialog);
      final json = find.descendant(
        of: dialog,
        matching: find.byType(TextField),
      );
      expect(find.text('导入「输入」分组'), findsOneWidget);
      await tester.enterText(json, '{"input_int":22}');
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(_value(tester, 'input_int'), '18');

      await tester.tap(actions.last);
      await tester.pumpAndSettle();
      expect(_input('input_int'), findsNothing);
      await tester.tap(_action('展开分组'));
      await tester.pumpAndSettle();
      expect(_input('input_int'), findsOneWidget);
    },
  );

  testWidgets('group import retains rejected JSON and applies a valid batch', (
    tester,
  ) async {
    await pumpArgsFixtureView(tester, fixture: fixture);
    await tester.tap(_action('导入分组'));
    await tester.pumpAndSettle();
    final dialog = find.byType(Dialog);
    final json = find.descendant(of: dialog, matching: find.byType(TextField));
    final confirm = find.text('确认');
    await tester.enterText(json, '[18]');
    await tester.pump();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(find.text('请输入非空的 JSON 对象。'), findsOneWidget);

    const invalid = '{"input_int":22,"input_int_exclusive":3}';
    await tester.enterText(json, invalid);
    await tester.pump();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(find.textContaining('字段 input_int_exclusive'), findsOneWidget);
    final editable = find.descendant(
      of: json,
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(editable).controller.text, invalid);
    expect(_value(tester, 'input_int'), '18');

    await tester.enterText(json, '{"input_int":22,"input_int_exclusive":2}');
    await tester.pump();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(dialog, findsNothing);
    expect(_value(tester, 'input_int'), '22');
    expect(_value(tester, 'input_int_exclusive'), '2');
    expect(find.text('已导入分组'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('group export copies only transferable fields as JSON', (
    tester,
  ) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    String? clipboard;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboard = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await pumpArgsFixtureView(tester, fixture: fixture);
    await tester.tap(_action('导出分组（复制 JSON）'));
    await tester.pumpAndSettle();
    expect(jsonDecode(clipboard!), {
      for (final field in fixture.groups.first.fields)
        if (field.canTransferInGroup)
          field.name: fixture.values['input']![field.name],
    });
    expect(clipboard, isNot(contains('input_secret')));
    expect(clipboard, isNot(contains('input_int_readonly')));
    expect(find.text('已复制'), findsOneWidget);
    expect(_input('input_int'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });
}
