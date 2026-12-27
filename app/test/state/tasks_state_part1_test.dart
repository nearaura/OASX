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
