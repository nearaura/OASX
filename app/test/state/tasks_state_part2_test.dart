import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/tasks/tasks_state.dart';

void main() {
  late ProviderContainer container;
  late TasksInstances notifier;
  late TasksInstanceState initial;
  setUp(() {
    container = ProviderContainer.test();
    notifier = container.read(tasksInstancesProvider('oas1').notifier);
    initial = container.read(tasksInstancesProvider('oas1'));
  });
  TasksInstanceState current() =>
      container.read(tasksInstancesProvider('oas1'));

  test(
    'group operations copy without membership and keep instances on delete',
    () {
      final beforeInstances = initial.instances;
      final duplicate = notifier.duplicateGroup('default', 'default_daily');
      expect(duplicate.ok, isTrue);
      final groups = current().currentScheme!.groups;
      final insertedIndex = groups.indexWhere(
        (group) => group.id == duplicate.createdId,
      );
      expect(insertedIndex, 1);
      expect(groups[insertedIndex].taskIds, isEmpty);
      expect(current().instances, hasLength(beforeInstances.length));
      notifier.deleteGroup('default', 'default_daily');
      final after = current();
      expect(after.instances, hasLength(beforeInstances.length));
      expect(
        after.currentScheme!.groups.any((group) => group.id == 'default_daily'),
        isFalse,
      );
      for (final id in ['daily', 'daily_extra', 'restart', 'bounty']) {
        expect(after.groupIdForTask(after.currentScheme!, id), isNull);
        expect(after.ungroupedInstances.map((item) => item.id), contains(id));
      }
    },
  );

  test('group reorder supports both move by and drop-to-target semantics', () {
    notifier.moveGroupBy('default', 'default_realm', -1);
    expect(current().currentScheme!.groups.map((group) => group.id), [
      'default_daily',
      'default_realm',
      'default_soul',
    ]);
    notifier.reorderGroupTo('default', 'default_daily', 'default_soul');
    expect(current().currentScheme!.groups.map((group) => group.id), [
      'default_realm',
      'default_soul',
      'default_daily',
    ]);
    final boundary = notifier.moveGroupBy('default', 'default_daily', 1);
    expect(boundary.ok, isTrue);
    expect(current().currentScheme!.groups.map((group) => group.id), [
      'default_realm',
      'default_soul',
      'default_daily',
    ]);
  });
}
