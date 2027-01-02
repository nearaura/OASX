import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/args/args/args_fixture_loader.dart';
import 'package:oasx/state/args/args/args_schema.dart';

Future<ArgsFixture> loadArgsFixtureDemo() async {
  final fixture = await loadBundledArgsFixture();
  return ArgsFixture(
    version: fixture.version,
    task: fixture.task,
    groups: [
      for (final group in fixture.groups)
        ArgsGroupSchema(
          id: group.id,
          title: group.title,
          description: group.description,
          icon: group.icon,
          fields: [for (final field in group.fields) _demoField(field)],
        ),
    ],
    values: {
      ...fixture.values,
      'option': {...?fixture.values['option'], 'option': 'high'},
      'cron': {...?fixture.values['cron'], 'cron': '0 8 * * 1,3,5'},
      'input_area': {
        ...?fixture.values['input_area'],
        'input_area': 'argsFixtureMultilineSample'.tr(),
      },
    },
    cards: fixture.cards,
  );
}

ArgsFieldSchema _demoField(ArgsFieldSchema field) {
  final raw = switch ((field.group, field.name)) {
    ('input_area', 'input_area') => {
      ...field.raw,
      'description': 'argsFixtureMultilineHelp'.tr(),
    },
    ('option', 'option') => {
      ...field.raw,
      'oneOf': [
        ...field.raw['oneOf'] as List<Object?>,
        {
          'const': 'auto',
          'title': 'argsFixtureOptionAuto'.tr(),
          'icon': ':star:',
        },
      ],
    },
    ('options', 'options') => _multiIcons(field.raw, {
      'first': ':sparkles:',
      'second': 'fire',
    }),
    ('options', 'options_bool') => _multiIcons(field.raw, {true: ':warning:'}),
    _ => null,
  };
  if (raw == null) return field;
  return ArgsFieldSchema.fromJson(
    group: field.group,
    name: field.name,
    raw: raw,
    requiredFields: {if (field.required) field.name},
    definitions: const {},
  );
}

Map<String, dynamic> _multiIcons(
  Map<String, dynamic> raw,
  Map<Object, String> icons,
) {
  final items = raw['items'] as Map<String, dynamic>;
  return {
    ...raw,
    'items': {
      ...items,
      'oneOf': _withIcons(items['oneOf'] as List<Object?>, icons),
    },
  };
}

List<Object?> _withIcons(List<Object?> members, Map<Object, String> icons) => [
  for (final member in members.cast<Map<String, dynamic>>())
    if (icons[member['const']] case final icon?)
      {...member, 'icon': icon}
    else
      member,
];
