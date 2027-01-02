import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/args/args/args_fixture_loader.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/ui/args/components/args_field_control.dart';
import 'package:oasx/ui/args/components/args_options.dart';
import 'package:oasx/ui/args/components/args_unknown_field.dart';
import 'package:oasx/ui/args/groups/args_field_row.dart';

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

  ArgsFieldSchema copyField(
    ArgsFieldSchema field, {
    String? type,
    String? input,
  }) {
    return ArgsFieldSchema(
      group: field.group,
      name: field.name,
      type: type ?? field.type,
      input: input ?? field.input,
      rawType: type ?? field.rawType,
      rawInput: input ?? field.rawInput,
      title: field.title,
      description: field.description,
      icon: field.icon,
      hidden: field.hidden,
      readOnly: field.readOnly,
      writeOnly: field.writeOnly,
      depends: field.depends,
      defaultValue: field.defaultValue,
      required: field.required,
      constraints: field.constraints,
      options: field.options,
      raw: {
        ...field.raw,
        if (type != null) 'type': type,
        if (input != null) 'input': input,
      },
    );
  }

  testWidgets('hidden option members are not displayed', (tester) async {
    final options = fixture.fields.firstWhere(
      (field) => field.name == 'options',
    );

    Future<void> pump({required List<Object?> value}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ArgsOptionsControl(
              field: options,
              value: value,
              onChanged: (_) {},
              enabled: true,
            ),
          ),
        ),
      );
    }

    await pump(value: ['first']);
    expect(find.text('第三项'), findsNothing);

    await pump(value: ['third']);
    expect(find.widgetWithText(FilterChip, '第三项'), findsNothing);
  });

  testWidgets('unknown control combinations fall back to a read-only field', (
    tester,
  ) async {
    final base = fixture.fields.firstWhere(
      (field) => field.name == 'input_str',
    );
    final unknown = copyField(base, type: 'Mystery', input: 'mirror');
    final control = buildArgsFieldControl(requestFor(unknown));
    expect(control, isA<ArgsUnknownField>());

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ArgsFieldRow(
            field: unknown,
            value: 'raw-value',
            onChanged: (_) {},
            enabled: true,
            error: null,
          ),
        ),
      ),
    );

    expect(find.text(unknown.title), findsOneWidget);
    expect(find.textContaining('Mystery/mirror'), findsOneWidget);
    expect(find.text('raw-value'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });
}
