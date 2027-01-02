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
        'input_area': '''
01 · 先检查当前任务状态
02 · 确认运行环境
03 · 查看可用选项
04 · 保存需要保留的设置
05 · 这是一条用来演示自动换行的长记录，继续输入时编辑框会跟随文字增加高度，不需要在输入框内部滚动来查看或修改后续内容。
06 · 选择运行时段
07 · 完成后查看日志
08 · 记录结果
09 · 多行示例结束''',
      },
    },
    cards: fixture.cards,
  );
}

ArgsFieldSchema _demoField(ArgsFieldSchema field) {
  final raw = switch ((field.group, field.name)) {
    ('input_area', 'input_area') => {
      ...field.raw,
      'description':
          '可输入多行内容。文字过长时会自动换行，编辑框随内容增高。'
          '右侧样例包含九条记录，可直接查看和编辑全部内容，无需在输入框里单独滚动。'
          '收窄窗口后可以展开这段说明，并查看样例里的自动换行。',
    },
    ('option', 'option') => {
      ...field.raw,
      'oneOf': [
        ...field.raw['oneOf'] as List<Object?>,
        {'const': 'auto', 'title': '自动', 'icon': ':star:'},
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
