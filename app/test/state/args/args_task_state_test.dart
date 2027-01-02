import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/state/args/groups/args_field_state.dart';
import 'package:oasx/state/args/groups/args_group_state.dart';
import 'package:oasx/state/args/tasks/args_task_state.dart';

void main() {
  ArgsFieldSchema field(String group, String name, Map<String, dynamic> raw) {
    return ArgsFieldSchema.fromJson(
      group: group,
      name: name,
      raw: raw,
      requiredFields: const {},
      definitions: const {},
    );
  }

  ArgsTaskState stateOf(
    Map<String, List<ArgsFieldSchema>> groups,
    Map<String, Map<String, Object?>> values,
  ) {
    return ArgsTaskState(
      key: const ArgsTaskKey('instance', 'Task'),
      phase: ArgsTaskPhase.ready,
      groups: [
        for (final entry in groups.entries)
          ArgsGroupState(
            schema: ArgsGroupSchema(
              id: entry.key,
              title: entry.key,
              description: null,
              icon: null,
              fields: entry.value,
            ),
            fields: {
              for (final item in entry.value)
                item.key: ArgsFieldState(
                  confirmed: values[entry.key]?[item.name],
                  draft: values[entry.key]?[item.name],
                ),
            },
          ),
      ],
    );
  }

  test('multiple conditions are combined with AND', () {
    final mode = field('group', 'mode', {'type': 'Switch', 'title': 'mode'});
    final count = field('group', 'count', {
      'type': 'Input',
      'input': 'int',
      'title': 'count',
    });
    final dependent = field('group', 'dependent', {
      'type': 'Switch',
      'title': 'dependent',
      'depends': [
        {'field': 'mode', 'op': 'eq', 'value': true},
        {'field': 'count', 'op': 'gte', 'value': 3},
      ],
    });

    var state = stateOf(
      {
        'group': [mode, count, dependent],
      },
      {
        'group': {'mode': true, 'count': 2},
      },
    );
    expect(state.isFieldVisible(dependent), isFalse);

    state = stateOf(
      {
        'group': [mode, count, dependent],
      },
      {
        'group': {'mode': true, 'count': 3},
      },
    );
    expect(state.isFieldVisible(dependent), isTrue);
  });

  test('cross-group and task-scoped paths resolve in the current task', () {
    final mode = field('base', 'mode', {'type': 'Switch', 'title': 'mode'});
    final cross = field('other', 'cross', {
      'type': 'Switch',
      'title': 'cross',
      'depends': [
        {'field': 'base.mode', 'op': 'eq', 'value': true},
      ],
    });
    final scoped = field('other', 'scoped', {
      'type': 'Switch',
      'title': 'scoped',
      'depends': [
        {'field': 'task.group.base.mode', 'op': 'eq', 'value': true},
      ],
    });

    var state = stateOf(
      {
        'base': [mode],
        'other': [cross, scoped],
      },
      {
        'base': {'mode': true},
      },
    );
    expect(state.isFieldVisible(cross), isTrue);
    expect(state.isFieldVisible(scoped), isTrue);

    state = stateOf(
      {
        'base': [mode],
        'other': [cross, scoped],
      },
      {
        'base': {'mode': false},
      },
    );
    expect(state.isFieldVisible(cross), isFalse);
    expect(state.isFieldVisible(scoped), isFalse);
  });

  test('unknown operators, paths and malformed conditions stay visible', () {
    final mode = field('group', 'mode', {'type': 'Switch', 'title': 'mode'});
    final unknownOp = field('group', 'unknown_op', {
      'type': 'Switch',
      'title': 'unknown_op',
      'depends': [
        {'field': 'mode', 'op': 'xor', 'value': true},
      ],
    });
    final unknownPath = field('group', 'unknown_path', {
      'type': 'Switch',
      'title': 'unknown_path',
      'depends': [
        {'field': 'a.b.c', 'op': 'eq', 'value': true},
      ],
    });
    final malformed = field('group', 'malformed', {
      'type': 'Switch',
      'title': 'malformed',
      'depends': [
        {'field': 'mode'},
      ],
    });
    final dynamicPath = field('targets@0', 'dynamic_path', {
      'type': 'Switch',
      'title': 'dynamic_path',
      'depends': [
        {'field': 'task.group.targets@0.mode', 'op': 'eq', 'value': true},
      ],
    });

    final state = stateOf(
      {
        'group': [mode, unknownOp, unknownPath, malformed],
        'targets@0': [dynamicPath],
      },
      {
        'group': {'mode': false},
        'targets@0': {},
      },
    );
    expect(state.isFieldVisible(unknownOp), isTrue);
    expect(state.isFieldVisible(unknownPath), isTrue);
    expect(state.isFieldVisible(malformed), isTrue);
    expect(state.isFieldVisible(dynamicPath), isTrue);
  });

  test('hide takes priority over a satisfied depends condition', () {
    final mode = field('group', 'mode', {'type': 'Switch', 'title': 'mode'});
    final hidden = field('group', 'hidden', {
      'type': 'Switch',
      'title': 'hidden',
      'hide': true,
      'depends': [
        {'field': 'mode', 'op': 'eq', 'value': true},
      ],
    });
    final state = stateOf(
      {
        'group': [mode, hidden],
      },
      {
        'group': {'mode': true},
      },
    );
    expect(state.isFieldVisible(hidden), isFalse);
  });

  test('visibility does not cascade through hidden fields', () {
    final a = field('group', 'a', {'type': 'Switch', 'title': 'a'});
    final b = field('group', 'b', {
      'type': 'Switch',
      'title': 'b',
      'depends': [
        {'field': 'a', 'op': 'eq', 'value': true},
      ],
    });
    final c = field('group', 'c', {
      'type': 'Switch',
      'title': 'c',
      'depends': [
        {'field': 'b', 'op': 'eq', 'value': true},
      ],
    });
    final state = stateOf(
      {
        'group': [a, b, c],
      },
      {
        'group': {'a': false, 'b': true},
      },
    );
    expect(state.isFieldVisible(b), isFalse);
    expect(state.isFieldVisible(c), isTrue);
  });
}
