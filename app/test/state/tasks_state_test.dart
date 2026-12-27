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
    'fixture contains every instance in every scheme, grouped or ungrouped',
    () {
      expect(initial.templates, hasLength(12));
      expect(initial.instances, hasLength(15));
      expect(initial.device.type, TaskDeviceType.emulator);
      expect(initial.device.online, isTrue);
      expect(initial.currentScheme?.id, 'default');
      expect(initial.currentScheme?.groups.map((group) => group.id), [
        'default_daily',
        'default_soul',
        'default_realm',
      ]);
      final allIds = initial.instances.map((instance) => instance.id).toSet();
      for (final scheme in initial.schemes) {
        final groupedIds = [
          for (final group in scheme.groups) ...group.taskIds,
        ];
        expect(
          groupedIds.toSet(),
          hasLength(groupedIds.length),
          reason: '${scheme.id} must not assign an instance to two groups',
        );
        notifier.selectScheme(scheme.id);
        final visible = {
          ...groupedIds,
          ...current().ungroupedInstances.map((instance) => instance.id),
        };
        expect(
          visible,
          allIds,
          reason: '${scheme.id} must show every instance',
        );
      }
    },
  );

  test('default labels omit @default and fixture state ships extras', () {
    final cat = initial.instanceById('cat')!;
    expect(cat.isDefault, isTrue);
    expect(cat.displayName('Cat'), 'Cat');
    expect(initial.instanceById('cat')!.enabled, isFalse);
    final extra = initial.instanceById('daily_extra')!;
    expect(extra.isDefault, isFalse);
    expect(extra.displayName('日常任务'), '日常任务@extra');
    expect(extra.enabled, isTrue);
  });

  test(
    'scheme creation starts empty and copying keeps assignments with new ids',
    () {
      final beforeInstances = initial.instances;
      final created = notifier.createScheme(name: '新方案', typeId: 'standard');
      expect(created.ok, isTrue);
      final createdScheme = current().schemeById(created.createdId!)!;
      expect(createdScheme.groups, isEmpty);
      expect(current().currentSchemeId, createdScheme.id);
      expect(
        current().ungroupedInstances.map((instance) => instance.id).toSet(),
        beforeInstances.map((instance) => instance.id).toSet(),
      );
      final source = current().schemeById('default')!;
      final copiedResult = notifier.duplicateScheme('default');
      final copied = current().schemeById(copiedResult.createdId!)!;
      expect(copied.groups, hasLength(source.groups.length));
      expect(
        copied.groups.map((group) => group.taskIds).toList(),
        source.groups.map((group) => group.taskIds).toList(),
      );
      expect(
        copied.groups
            .map((group) => group.id)
            .toSet()
            .intersection(source.groups.map((group) => group.id).toSet()),
        isEmpty,
      );
      expect(current().instances, hasLength(beforeInstances.length));
      expect(current().currentSchemeId, copied.id);
      notifier.renameGroup(copied.id, copied.groups.first.id, '改过的分组');
      final sourceAfter = current().schemeById('default')!;
      expect(sourceAfter.groups.first.name, source.groups.first.name);
    },
  );

  test('scheme rename and switch update only the selected scheme', () {
    final renamed = notifier.renameScheme('default', '主方案');
    expect(renamed.ok, isTrue);
    expect(current().schemeById('default')!.name, '主方案');
    final switched = notifier.selectScheme('raid');
    expect(switched.ok, isTrue);
    expect(current().currentSchemeId, 'raid');
    expect(current().schemeById('default')!.name, '主方案');
    expect(current().currentScheme!.name, 'taskSchemeRaid');
  });

  test('scheme and group names may repeat within the same OAS instance', () {
    final firstScheme = notifier.createScheme(name: '重复方案', typeId: 'standard');
    final secondScheme = notifier.createScheme(
      name: '重复方案',
      typeId: 'standard',
    );
    expect(firstScheme.ok, isTrue);
    expect(secondScheme.ok, isTrue);
    final schemeId = current().currentSchemeId!;
    final firstGroup = notifier.createGroup(schemeId, '重复分组');
    final secondGroup = notifier.createGroup(schemeId, '重复分组');
    expect(firstGroup.ok, isTrue);
    expect(secondGroup.ok, isTrue);
    expect(
      current().schemes.where((scheme) => scheme.name == '重复方案'),
      hasLength(2),
    );
    expect(
      current().currentScheme!.groups.where((group) => group.name == '重复分组'),
      hasLength(2),
    );
  });

  test(
    'default scheme and default instance deletion are decided by backend',
    () {
      final schemeResult = notifier.deleteScheme('default');
      expect(schemeResult.ok, isFalse);
      expect(schemeResult.errorKey, 'taskConfigDefaultSchemeUndeletable');
      expect(current().schemeById('default'), isNotNull);
      final instanceResult = notifier.deleteInstance('daily');
      expect(instanceResult.ok, isFalse);
      expect(instanceResult.errorKey, 'taskConfigDefaultInstanceUndeletable');
      expect(current().instanceById('daily'), isNotNull);
    },
  );

  test('scheme deletion falls back to the first remaining or empty', () {
    notifier.selectScheme('compact');
    final result = notifier.deleteScheme('compact');
    expect(result.ok, isTrue);
    expect(current().currentSchemeId, 'default');
    expect(current().schemes.map((scheme) => scheme.id), ['default', 'raid']);
    final base = buildTasksInstanceState('oas1');
    final compactOnly = base.copyWith(
      schemes: [base.schemeById('compact')!],
      currentSchemeId: 'compact',
    );
    final emptyContainer = ProviderContainer.test(
      overrides: [
        tasksInstancesSeedProvider('solo').overrideWithValue(compactOnly),
      ],
    );
    final emptyNotifier = emptyContainer.read(
      tasksInstancesProvider('solo').notifier,
    );
    final deleted = emptyNotifier.deleteScheme('compact');
    expect(deleted.ok, isTrue);
    final after = emptyContainer.read(tasksInstancesProvider('solo'));
    expect(after.schemes, isEmpty);
    expect(after.currentScheme, isNull);
    expect(after.instances, isNotEmpty);
  });
}
