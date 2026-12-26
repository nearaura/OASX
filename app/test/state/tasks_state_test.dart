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

  test(
    'instance creation and copying start disabled, ungrouped, and independent',
    () {
      final created = notifier.createInstance(
        templateId: 'daily',
        instanceName: 'new',
      );
      final id = created.createdId!;
      final instance = current().instanceById(id)!;
      expect(instance.enabled, isFalse);
      expect(instance.instanceName, 'new');
      expect(current().groupIdForTask(current().currentScheme!, id), isNull);
      expect(current().ungroupedInstances.map((item) => item.id), contains(id));

      final duplicateName = notifier.createInstance(
        templateId: 'daily',
        instanceName: 'new',
      );
      expect(duplicateName.ok, isFalse);
      expect(duplicateName.errorKey, 'taskConfigDuplicateInstanceName');

      final sameNameOtherTemplate = notifier.createInstance(
        templateId: 'restart',
        instanceName: 'new',
      );
      expect(sameNameOtherTemplate.ok, isTrue);

      final copied = notifier.duplicateInstance(id);
      final copy = current().instanceById(copied.createdId!)!;
      expect(copy.id, isNot(instance.id));
      expect(copy.enabled, isFalse);
      expect(copy.templateId, instance.templateId);
      expect(copy.scheduler, instance.scheduler);
      expect(copy.params, instance.params);
      expect(copy.instanceName, isNot(instance.instanceName));

      final sourceScheduler = instance.scheduler;
      final updated = notifier.updateInstanceConfig(
        copied.createdId!,
        scheduler: 'changed',
        params: 'changed',
      );
      expect(updated.ok, isTrue);
      expect(current().instanceById(id)!.scheduler, sourceScheduler);
      expect(current().instanceById(copied.createdId!)!.scheduler, 'changed');

      final conflictRename = notifier.renameInstance(copied.createdId!, 'new');
      expect(conflictRename.ok, isFalse);
      expect(conflictRename.errorKey, 'taskConfigDuplicateInstanceName');
      final renamed = notifier.renameInstance(copied.createdId!, 'renamed');
      expect(renamed.ok, isTrue);
      expect(
        current().instanceById(copied.createdId!)!.instanceName,
        'renamed',
      );
    },
  );

  test('moving instances keeps a single membership and supports ungrouped', () {
    notifier.moveInstance('daily', 'default_soul');
    var scheme = current().currentScheme!;
    expect(current().groupIdForTask(scheme, 'daily'), 'default_soul');
    expect(
      scheme.groups.where((group) => group.taskIds.contains('daily')),
      hasLength(1),
    );
    expect(
      scheme.groups.firstWhere((group) => group.id == 'default_daily').taskIds,
      isNot(contains('daily')),
    );

    notifier.moveInstance('daily', null);
    scheme = current().currentScheme!;
    expect(current().groupIdForTask(scheme, 'daily'), isNull);
    expect(
      current().ungroupedInstances.map((item) => item.id),
      contains('daily'),
    );

    notifier.moveInstance('daily', 'default_daily');
    expect(
      current().groupIdForTask(current().currentScheme!, 'daily'),
      'default_daily',
    );
  });

  test('deleting an instance removes references from every scheme', () {
    final created = notifier.createInstance(
      templateId: 'daily',
      instanceName: 'new',
    );
    final id = created.createdId!;
    notifier.moveInstance(id, 'default_daily');
    notifier.selectScheme('compact');
    notifier.moveInstance(id, 'compact_common');
    notifier.selectScheme('raid');

    final result = notifier.deleteInstance(id);
    expect(result.ok, isTrue);
    final after = current();
    expect(after.instanceById(id), isNull);
    for (final scheme in after.schemes) {
      for (final group in scheme.groups) {
        expect(group.taskIds, isNot(contains(id)));
      }
    }
  });

  test('scheme state is remembered per OAS instance', () {
    notifier.selectScheme('compact');
    expect(current().currentSchemeId, 'compact');

    final other = container.read(tasksInstancesProvider('oas2'));
    expect(other.currentSchemeId, 'default');
    expect(other.device.type, TaskDeviceType.phone);
    expect(other.device.online, isFalse);
  });

  test('scheme type and lookup failures are explicit', () {
    final badType = notifier.createScheme(name: '坏类型', typeId: 'missing');
    expect(badType.ok, isFalse);
    expect(badType.errorKey, 'taskConfigSchemeTypeNotFound');
    expect(current().schemes.map((scheme) => scheme.id), [
      'default',
      'compact',
      'raid',
    ]);

    final missingScheme = notifier.renameScheme('missing', 'x');
    expect(missingScheme.errorKey, 'taskConfigSchemeNotFound');
    final missingGroup = notifier.renameGroup('default', 'missing', 'x');
    expect(missingGroup.errorKey, 'taskConfigGroupNotFound');
    final missingInstance = notifier.renameInstance('missing', 'x');
    expect(missingInstance.errorKey, 'taskConfigTaskNotFound');
  });
}
