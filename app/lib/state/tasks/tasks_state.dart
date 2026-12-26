import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';

enum TaskDeviceType { emulator, phone }

enum TaskDeviceBrand { mumu, onmyoji, ldplayer, unset }

enum TaskRunState { idle, running, queued, goalReferenced }

enum TaskTemplateIcon {
  play,
  replay,
  jobs,
  riskWarning,
  configure,
  plugin,
  pluginInventory,
  sidebar,
  menu,
  refresh,
}

class TaskTemplate {
  const TaskTemplate({
    required this.id,
    required this.labelKey,
    required this.icon,
    required this.scheduler,
    required this.params,
  });

  final String id;
  final String labelKey;
  final TaskTemplateIcon icon;
  final String scheduler;
  final String params;
}

class TaskInstance {
  const TaskInstance({
    required this.id,
    required this.instanceId,
    required this.templateId,
    required this.instanceName,
    required this.enabled,
    required this.scheduler,
    required this.params,
    required this.runState,
  });

  final String id;
  final String instanceId;
  final String templateId;
  final String instanceName;
  final bool enabled;
  final String scheduler;
  final String params;
  final TaskRunState runState;

  bool get isDefault => id == templateId;

  String displayName(String templateLabel) => instanceName == 'default'
      ? templateLabel
      : '$templateLabel@$instanceName';

  TaskInstance copyWith({
    String? id,
    String? instanceId,
    String? templateId,
    String? instanceName,
    bool? enabled,
    String? scheduler,
    String? params,
    TaskRunState? runState,
  }) => TaskInstance(
    id: id ?? this.id,
    instanceId: instanceId ?? this.instanceId,
    templateId: templateId ?? this.templateId,
    instanceName: instanceName ?? this.instanceName,
    enabled: enabled ?? this.enabled,
    scheduler: scheduler ?? this.scheduler,
    params: params ?? this.params,
    runState: runState ?? this.runState,
  );
}

class TaskDevice {
  const TaskDevice({
    required this.type,
    required this.name,
    required this.adbAddress,
    required this.online,
    this.brand = TaskDeviceBrand.unset,
  });

  final TaskDeviceType type;
  final String name;
  final String adbAddress;
  final bool online;
  final TaskDeviceBrand brand;
}

class TaskSchemeType {
  const TaskSchemeType({required this.id, required this.labelKey});

  final String id;
  final String labelKey;
}

class TaskGroup {
  const TaskGroup({
    required this.id,
    required this.name,
    this.taskIds = const [],
  });

  final String id;
  final String name;
  final List<String> taskIds;

  TaskGroup copyWith({String? id, String? name, List<String>? taskIds}) =>
      TaskGroup(
        id: id ?? this.id,
        name: name ?? this.name,
        taskIds: taskIds ?? this.taskIds,
      );
}

class DisplayScheme {
  const DisplayScheme({
    required this.id,
    required this.name,
    required this.typeId,
    this.groups = const [],
  });

  final String id;
  final String name;
  final String typeId;
  final List<TaskGroup> groups;

  DisplayScheme copyWith({
    String? id,
    String? name,
    String? typeId,
    List<TaskGroup>? groups,
  }) => DisplayScheme(
    id: id ?? this.id,
    name: name ?? this.name,
    typeId: typeId ?? this.typeId,
    groups: groups ?? this.groups,
  );
}

class TaskOperationResult {
  const TaskOperationResult.success({this.createdId})
    : ok = true,
      errorKey = null;

  const TaskOperationResult.failure(this.errorKey)
    : ok = false,
      createdId = null;

  final bool ok;
  final String? errorKey;
  final String? createdId;
}

class TasksInstanceState {
  const TasksInstanceState({
    required this.instanceId,
    required this.device,
    required this.templates,
    required this.instances,
    required this.schemeTypes,
    required this.schemes,
    required this.currentSchemeId,
    required this.nextInstanceId,
    required this.nextSchemeId,
    required this.nextGroupId,
  });

  final String instanceId;
  final TaskDevice device;
  final List<TaskTemplate> templates;
  final List<TaskInstance> instances;
  final List<TaskSchemeType> schemeTypes;
  final List<DisplayScheme> schemes;
  final String? currentSchemeId;
  final int nextInstanceId;
  final int nextSchemeId;
  final int nextGroupId;

  TaskTemplate? templateById(String id) {
    for (final template in templates) {
      if (template.id == id) return template;
    }
    return null;
  }

  TaskInstance? instanceById(String id) {
    for (final instance in instances) {
      if (instance.id == id) return instance;
    }
    return null;
  }

  DisplayScheme? schemeById(String id) {
    for (final scheme in schemes) {
      if (scheme.id == id) return scheme;
    }
    return null;
  }

  DisplayScheme? get currentScheme {
    if (schemes.isEmpty) return null;
    return schemeById(currentSchemeId ?? '') ?? schemes.first;
  }

  List<TaskGroup> get currentGroups => currentScheme?.groups ?? const [];

  TaskSchemeType? schemeTypeById(String id) {
    for (final type in schemeTypes) {
      if (type.id == id) return type;
    }
    return null;
  }

  List<TaskInstance> instancesInGroup(TaskGroup group) {
    final result = <TaskInstance>[];
    for (final id in group.taskIds) {
      final instance = instanceById(id);
      if (instance != null) result.add(instance);
    }
    return result;
  }

  List<TaskInstance> get ungroupedInstances {
    final grouped = <String>{};
    for (final group in currentGroups) {
      grouped.addAll(group.taskIds);
    }
    return [
      for (final instance in instances)
        if (!grouped.contains(instance.id)) instance,
    ];
  }

  String? groupIdForTask(DisplayScheme scheme, String taskId) {
    for (final group in scheme.groups) {
      if (group.taskIds.contains(taskId)) return group.id;
    }
    return null;
  }

  bool instanceNameExists({
    required String templateId,
    required String name,
    String? excludeId,
  }) {
    for (final instance in instances) {
      if (instance.id == excludeId) continue;
      if (instance.templateId == templateId && instance.instanceName == name) {
        return true;
      }
    }
    return false;
  }

  TasksInstanceState copyWith({
    String? instanceId,
    TaskDevice? device,
    List<TaskTemplate>? templates,
    List<TaskInstance>? instances,
    List<TaskSchemeType>? schemeTypes,
    List<DisplayScheme>? schemes,
    String? currentSchemeId,
    bool clearCurrentScheme = false,
    int? nextInstanceId,
    int? nextSchemeId,
    int? nextGroupId,
  }) => TasksInstanceState(
    instanceId: instanceId ?? this.instanceId,
    device: device ?? this.device,
    templates: templates ?? this.templates,
    instances: instances ?? this.instances,
    schemeTypes: schemeTypes ?? this.schemeTypes,
    schemes: schemes ?? this.schemes,
    currentSchemeId: clearCurrentScheme
        ? null
        : (currentSchemeId ?? this.currentSchemeId),
    nextInstanceId: nextInstanceId ?? this.nextInstanceId,
    nextSchemeId: nextSchemeId ?? this.nextSchemeId,
    nextGroupId: nextGroupId ?? this.nextGroupId,
  );
}

final tasksInstancesSeedProvider = Provider.family<TasksInstanceState, String>(
  (ref, instanceId) => buildTasksInstanceState(instanceId),
);

final tasksInstancesProvider =
    NotifierProvider.family<TasksInstances, TasksInstanceState, String>(
      TasksInstances.new,
    );

class TasksInstances extends Notifier<TasksInstanceState> {
  TasksInstances(this.instanceId);

  final String instanceId;

  @override
  TasksInstanceState build() =>
      ref.watch(tasksInstancesSeedProvider(instanceId));

  TaskOperationResult selectScheme(String schemeId) {
    if (state.schemeById(schemeId) == null) {
      return const TaskOperationResult.failure('taskConfigSchemeNotFound');
    }
    state = state.copyWith(currentSchemeId: schemeId);
    return const TaskOperationResult.success();
  }

  TaskOperationResult createScheme({
    required String name,
    required String typeId,
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return const TaskOperationResult.failure('taskConfigNameRequired');
    }
    if (state.schemeTypeById(typeId) == null) {
      return const TaskOperationResult.failure('taskConfigSchemeTypeNotFound');
    }
    final id = 'scheme_${state.nextSchemeId}';
    final scheme = DisplayScheme(id: id, name: trimmed, typeId: typeId);
    state = state.copyWith(
      schemes: [...state.schemes, scheme],
      currentSchemeId: id,
      nextSchemeId: state.nextSchemeId + 1,
    );
    return TaskOperationResult.success(createdId: id);
  }

  TaskOperationResult duplicateScheme(String schemeId) {
    final source = state.schemeById(schemeId);
    if (source == null) {
      return const TaskOperationResult.failure('taskConfigSchemeNotFound');
    }
    var nextSchemeId = state.nextSchemeId;
    var nextGroupId = state.nextGroupId;
    final id = 'scheme_$nextSchemeId';
    nextSchemeId++;
    final groups = [
      for (final group in source.groups)
        group.copyWith(id: 'group_${nextGroupId++}'),
    ];
    final scheme = DisplayScheme(
      id: id,
      name: _uniqueSchemeName('${source.name.tr()} ${'commonCopy'.tr()}'),
      typeId: source.typeId,
      groups: groups,
    );
    state = state.copyWith(
      schemes: [...state.schemes, scheme],
      currentSchemeId: id,
      nextSchemeId: nextSchemeId,
      nextGroupId: nextGroupId,
    );
    return TaskOperationResult.success(createdId: id);
  }

  TaskOperationResult renameScheme(String schemeId, String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return const TaskOperationResult.failure('taskConfigNameRequired');
    }
    final scheme = state.schemeById(schemeId);
    if (scheme == null) {
      return const TaskOperationResult.failure('taskConfigSchemeNotFound');
    }
    state = state.copyWith(
      schemes: [
        for (final item in state.schemes)
          if (item.id == schemeId) item.copyWith(name: trimmed) else item,
      ],
    );
    return const TaskOperationResult.success();
  }

  TaskOperationResult deleteScheme(String schemeId) {
    final scheme = state.schemeById(schemeId);
    if (scheme == null) {
      return const TaskOperationResult.failure('taskConfigSchemeNotFound');
    }
    if (schemeId == 'default') {
      return const TaskOperationResult.failure(
        'taskConfigDefaultSchemeUndeletable',
      );
    }
    final remaining = [
      for (final item in state.schemes)
        if (item.id != schemeId) item,
    ];
    final current = state.currentScheme;
    final currentRemoved = current?.id == schemeId;
    state = currentRemoved
        ? state.copyWith(
            schemes: remaining,
            currentSchemeId: remaining.isEmpty ? null : remaining.first.id,
            clearCurrentScheme: remaining.isEmpty,
          )
        : state.copyWith(schemes: remaining);
    return const TaskOperationResult.success();
  }

  TaskOperationResult createGroup(String schemeId, String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return const TaskOperationResult.failure('taskConfigNameRequired');
    }
    final scheme = state.schemeById(schemeId);
    if (scheme == null) {
      return const TaskOperationResult.failure('taskConfigSchemeNotFound');
    }
    final id = 'group_${state.nextGroupId}';
    final group = TaskGroup(id: id, name: trimmed);
    _replaceScheme(
      scheme.copyWith(groups: [...scheme.groups, group]),
      nextGroupId: state.nextGroupId + 1,
    );
    return TaskOperationResult.success(createdId: id);
  }

  TaskOperationResult duplicateGroup(String schemeId, String groupId) {
    final scheme = state.schemeById(schemeId);
    TaskGroup? source;
    if (scheme != null) {
      for (final group in scheme.groups) {
        if (group.id == groupId) {
          source = group;
          break;
        }
      }
    }
    if (scheme == null || source == null) {
      return const TaskOperationResult.failure('taskConfigGroupNotFound');
    }
    final id = 'group_${state.nextGroupId}';
    final group = TaskGroup(
      id: id,
      name: _uniqueGroupName(
        scheme.groups.map((item) => item.name),
        '${source.name.tr()} ${'commonCopy'.tr()}',
      ),
    );
    final index = scheme.groups.indexWhere((item) => item.id == groupId);
    final groups = [...scheme.groups]..insert(index + 1, group);
    _replaceScheme(
      scheme.copyWith(groups: groups),
      nextGroupId: state.nextGroupId + 1,
    );
    return TaskOperationResult.success(createdId: id);
  }

  TaskOperationResult renameGroup(
    String schemeId,
    String groupId,
    String name,
  ) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return const TaskOperationResult.failure('taskConfigNameRequired');
    }
    final scheme = state.schemeById(schemeId);
    if (scheme == null || !scheme.groups.any((group) => group.id == groupId)) {
      return const TaskOperationResult.failure('taskConfigGroupNotFound');
    }
    _replaceScheme(
      scheme.copyWith(
        groups: [
          for (final group in scheme.groups)
            if (group.id == groupId) group.copyWith(name: trimmed) else group,
        ],
      ),
    );
    return const TaskOperationResult.success();
  }

  TaskOperationResult deleteGroup(String schemeId, String groupId) {
    final scheme = state.schemeById(schemeId);
    if (scheme == null || !scheme.groups.any((group) => group.id == groupId)) {
      return const TaskOperationResult.failure('taskConfigGroupNotFound');
    }
    _replaceScheme(
      scheme.copyWith(
        groups: [
          for (final group in scheme.groups)
            if (group.id != groupId) group,
        ],
      ),
    );
    return const TaskOperationResult.success();
  }

  TaskOperationResult reorderGroups(
    String schemeId,
    int oldIndex,
    int newIndex,
  ) {
    final scheme = state.schemeById(schemeId);
    if (scheme == null) {
      return const TaskOperationResult.failure('taskConfigSchemeNotFound');
    }
    if (oldIndex < 0 ||
        oldIndex >= scheme.groups.length ||
        newIndex < 0 ||
        newIndex >= scheme.groups.length) {
      return const TaskOperationResult.failure('taskConfigGroupOrderInvalid');
    }
    if (oldIndex == newIndex) return const TaskOperationResult.success();
    final groups = [...scheme.groups];
    final group = groups.removeAt(oldIndex);
    groups.insert(newIndex, group);
    _replaceScheme(scheme.copyWith(groups: groups));
    return const TaskOperationResult.success();
  }

  TaskOperationResult moveGroupBy(String schemeId, String groupId, int delta) {
    final scheme = state.schemeById(schemeId);
    final index = scheme?.groups.indexWhere((group) => group.id == groupId);
    if (scheme == null || index == null || index < 0) {
      return const TaskOperationResult.failure('taskConfigGroupNotFound');
    }
    final target = index + delta;
    if (target < 0 || target >= scheme.groups.length) {
      return const TaskOperationResult.success();
    }
    return reorderGroups(schemeId, index, target);
  }

  TaskOperationResult reorderGroupTo(
    String schemeId,
    String groupId,
    String targetGroupId,
  ) {
    final scheme = state.schemeById(schemeId);
    if (scheme == null) {
      return const TaskOperationResult.failure('taskConfigSchemeNotFound');
    }
    final oldIndex = scheme.groups.indexWhere((group) => group.id == groupId);
    final newIndex = scheme.groups.indexWhere(
      (group) => group.id == targetGroupId,
    );
    if (oldIndex < 0 || newIndex < 0) {
      return const TaskOperationResult.failure('taskConfigGroupNotFound');
    }
    if (oldIndex == newIndex) return const TaskOperationResult.success();
    return reorderGroups(schemeId, oldIndex, newIndex);
  }

  TaskOperationResult createInstance({
    required String templateId,
    required String instanceName,
  }) {
    final trimmed = instanceName.trim();
    if (trimmed.isEmpty) {
      return const TaskOperationResult.failure('taskConfigNameRequired');
    }
    final template = state.templateById(templateId);
    if (template == null) {
      return const TaskOperationResult.failure('taskConfigTemplateNotFound');
    }
    if (state.instanceNameExists(templateId: templateId, name: trimmed)) {
      return const TaskOperationResult.failure(
        'taskConfigDuplicateInstanceName',
      );
    }
    final id = 'task_${state.nextInstanceId}';
    final instance = TaskInstance(
      id: id,
      instanceId: state.instanceId,
      templateId: templateId,
      instanceName: trimmed,
      enabled: false,
      scheduler: template.scheduler,
      params: template.params,
      runState: TaskRunState.idle,
    );
    state = state.copyWith(
      instances: [...state.instances, instance],
      nextInstanceId: state.nextInstanceId + 1,
    );
    return TaskOperationResult.success(createdId: id);
  }

  TaskOperationResult renameInstance(String taskId, String instanceName) {
    final trimmed = instanceName.trim();
    if (trimmed.isEmpty) {
      return const TaskOperationResult.failure('taskConfigNameRequired');
    }
    final instance = state.instanceById(taskId);
    if (instance == null) {
      return const TaskOperationResult.failure('taskConfigTaskNotFound');
    }
    if (state.instanceNameExists(
      templateId: instance.templateId,
      name: trimmed,
      excludeId: taskId,
    )) {
      return const TaskOperationResult.failure(
        'taskConfigDuplicateInstanceName',
      );
    }
    state = state.copyWith(
      instances: [
        for (final item in state.instances)
          if (item.id == taskId) item.copyWith(instanceName: trimmed) else item,
      ],
    );
    return const TaskOperationResult.success();
  }

  TaskOperationResult duplicateInstance(String taskId) {
    final source = state.instanceById(taskId);
    if (source == null) {
      return const TaskOperationResult.failure('taskConfigTaskNotFound');
    }
    final id = 'task_${state.nextInstanceId}';
    final instance = source.copyWith(
      id: id,
      instanceName: _uniqueInstanceName(
        source.templateId,
        '${source.instanceName}_copy',
      ),
      enabled: false,
      runState: TaskRunState.idle,
    );
    state = state.copyWith(
      instances: [...state.instances, instance],
      nextInstanceId: state.nextInstanceId + 1,
    );
    return TaskOperationResult.success(createdId: id);
  }

  TaskOperationResult deleteInstance(String taskId) {
    final instance = state.instanceById(taskId);
    if (instance == null) {
      return const TaskOperationResult.failure('taskConfigTaskNotFound');
    }
    if (instance.isDefault) {
      return const TaskOperationResult.failure(
        'taskConfigDefaultInstanceUndeletable',
      );
    }
    final schemes = [
      for (final scheme in state.schemes)
        scheme.copyWith(
          groups: [
            for (final group in scheme.groups)
              group.copyWith(
                taskIds: [
                  for (final id in group.taskIds)
                    if (id != taskId) id,
                ],
              ),
          ],
        ),
    ];
    state = state.copyWith(
      instances: [
        for (final item in state.instances)
          if (item.id != taskId) item,
      ],
      schemes: schemes,
    );
    return const TaskOperationResult.success();
  }

  TaskOperationResult setInstanceEnabled(String taskId, bool enabled) {
    final instance = state.instanceById(taskId);
    if (instance == null) {
      return const TaskOperationResult.failure('taskConfigTaskNotFound');
    }
    state = state.copyWith(
      instances: [
        for (final item in state.instances)
          if (item.id == taskId) item.copyWith(enabled: enabled) else item,
      ],
    );
    return const TaskOperationResult.success();
  }

  TaskOperationResult moveInstance(String taskId, String? groupId) {
    final scheme = state.currentScheme;
    if (scheme == null) {
      return const TaskOperationResult.failure('taskConfigSchemeNotFound');
    }
    if (state.instanceById(taskId) == null) {
      return const TaskOperationResult.failure('taskConfigTaskNotFound');
    }
    final currentGroupId = state.groupIdForTask(scheme, taskId);
    if (currentGroupId == groupId) {
      return const TaskOperationResult.success();
    }
    if (groupId != null && !scheme.groups.any((group) => group.id == groupId)) {
      return const TaskOperationResult.failure('taskConfigGroupNotFound');
    }
    final groups = [
      for (final group in scheme.groups)
        group.copyWith(
          taskIds: [
            for (final id in group.taskIds)
              if (id != taskId) id,
          ],
        ),
    ];
    if (groupId != null) {
      final index = groups.indexWhere((group) => group.id == groupId);
      groups[index] = groups[index].copyWith(
        taskIds: [...groups[index].taskIds, taskId],
      );
    }
    _replaceScheme(scheme.copyWith(groups: groups));
    return const TaskOperationResult.success();
  }

  TaskOperationResult updateInstanceConfig(
    String taskId, {
    String? scheduler,
    String? params,
  }) {
    final instance = state.instanceById(taskId);
    if (instance == null) {
      return const TaskOperationResult.failure('taskConfigTaskNotFound');
    }
    state = state.copyWith(
      instances: [
        for (final item in state.instances)
          if (item.id == taskId)
            item.copyWith(scheduler: scheduler, params: params)
          else
            item,
      ],
    );
    return const TaskOperationResult.success();
  }

  void _replaceScheme(DisplayScheme scheme, {int? nextGroupId}) {
    state = state.copyWith(
      schemes: [
        for (final item in state.schemes)
          if (item.id == scheme.id) scheme else item,
      ],
      nextGroupId: nextGroupId,
    );
  }

  String _uniqueSchemeName(String base) =>
      _uniqueName(state.schemes.map((scheme) => scheme.name), base);

  String _uniqueGroupName(Iterable<String> existing, String base) =>
      _uniqueName(existing, base);

  String _uniqueName(Iterable<String> existing, String base) {
    final taken = existing.map((name) => name.tr()).toSet();
    if (!taken.contains(base)) return base;
    var index = 2;
    while (taken.contains('$base $index')) {
      index++;
    }
    return '$base $index';
  }

  String _uniqueInstanceName(String templateId, String base) {
    final taken = {
      for (final instance in state.instances)
        if (instance.templateId == templateId) instance.instanceName,
    };
    if (!taken.contains(base)) return base;
    var index = 2;
    while (taken.contains('$base$index')) {
      index++;
    }
    return '$base$index';
  }
}

TasksInstanceState buildTasksInstanceState(String instanceId) {
  final isOas1 = instanceId == 'oas1';
  final isOas2 = instanceId == 'oas2';
  if (!isOas1 && !isOas2) {
    return TasksInstanceState(
      instanceId: instanceId,
      device: const TaskDevice(
        type: TaskDeviceType.phone,
        name: '',
        adbAddress: '',
        online: false,
      ),
      templates: const [],
      instances: const [],
      schemeTypes: const [],
      schemes: const [],
      currentSchemeId: null,
      nextInstanceId: 1,
      nextSchemeId: 1,
      nextGroupId: 1,
    );
  }

  final templates = <TaskTemplate>[
    const TaskTemplate(
      id: 'restart',
      labelKey: 'taskRestart',
      icon: TaskTemplateIcon.replay,
      scheduler: 'cron: 0 4 * * *',
      params: '{"preset":"restart"}',
    ),
    const TaskTemplate(
      id: 'patrol',
      labelKey: 'taskPatrol',
      icon: TaskTemplateIcon.jobs,
      scheduler: 'cron: 0 5 * * *',
      params: '{"preset":"patrol"}',
    ),
    const TaskTemplate(
      id: 'bounty',
      labelKey: 'taskBounty',
      icon: TaskTemplateIcon.riskWarning,
      scheduler: 'cron: 0 6 * * *',
      params: '{"preset":"bounty"}',
    ),
    const TaskTemplate(
      id: 'cat',
      labelKey: 'taskCat',
      icon: TaskTemplateIcon.play,
      scheduler: 'cron: 0 7 * * *',
      params: '{"preset":"cat"}',
    ),
    const TaskTemplate(
      id: 'daily',
      labelKey: 'taskDaily',
      icon: TaskTemplateIcon.jobs,
      scheduler: 'cron: 0 8 * * *',
      params: '{"preset":"daily"}',
    ),
    const TaskTemplate(
      id: 'realm',
      labelKey: 'taskRealm',
      icon: TaskTemplateIcon.plugin,
      scheduler: 'cron: 0 9 * * *',
      params: '{"preset":"realm"}',
    ),
    const TaskTemplate(
      id: 'realmGift',
      labelKey: 'taskRealmGift',
      icon: TaskTemplateIcon.pluginInventory,
      scheduler: 'cron: 0 9 * * *',
      params: '{"preset":"realmGift"}',
    ),
    const TaskTemplate(
      id: 'encounter',
      labelKey: 'taskEncounter',
      icon: TaskTemplateIcon.replay,
      scheduler: 'cron: 0 17 * * *',
      params: '{"preset":"encounter"}',
    ),
    const TaskTemplate(
      id: 'hunt',
      labelKey: 'taskHunt',
      icon: TaskTemplateIcon.sidebar,
      scheduler: 'cron: 0 18 * * *',
      params: '{"preset":"hunt"}',
    ),
    const TaskTemplate(
      id: 'breakthrough',
      labelKey: 'taskBreakthrough',
      icon: TaskTemplateIcon.configure,
      scheduler: 'cron: 0 19 * * *',
      params: '{"preset":"breakthrough"}',
    ),
    const TaskTemplate(
      id: 'guild',
      labelKey: 'taskGuild',
      icon: TaskTemplateIcon.menu,
      scheduler: 'cron: 0 20 * * *',
      params: '{"preset":"guild"}',
    ),
    const TaskTemplate(
      id: 'explore',
      labelKey: 'taskExplore',
      icon: TaskTemplateIcon.refresh,
      scheduler: 'cron: 0 21 * * *',
      params: '{"preset":"explore"}',
    ),
  ];
  final availableTemplates = isOas1
      ? templates
      : [
          const TaskTemplate(
            id: 'daily',
            labelKey: 'taskDaily',
            icon: TaskTemplateIcon.jobs,
            scheduler: 'cron: 0 8 * * *',
            params: '{"preset":"daily"}',
          ),
          const TaskTemplate(
            id: 'dispatch',
            labelKey: 'taskDispatch',
            icon: TaskTemplateIcon.pluginInventory,
            scheduler: 'cron: 0 10 * * *',
            params: '{"preset":"dispatch"}',
          ),
        ];

  final instances = <TaskInstance>[];
  for (final template in availableTemplates) {
    instances.add(
      TaskInstance(
        id: template.id,
        instanceId: instanceId,
        templateId: template.id,
        instanceName: 'default',
        enabled: isOas1
            ? template.id != 'cat' && template.id != 'hunt'
            : template.id != 'dispatch',
        scheduler: template.scheduler,
        params: template.params,
        runState: switch ((instanceId, template.id)) {
          ('oas1', 'restart') || ('oas2', 'daily') => TaskRunState.running,
          ('oas1', 'bounty') || ('oas2', 'dispatch') => TaskRunState.queued,
          _ => TaskRunState.idle,
        },
      ),
    );
  }
  if (isOas1) {
    instances.addAll([
      const TaskInstance(
        id: 'daily_extra',
        instanceId: 'oas1',
        templateId: 'daily',
        instanceName: 'extra',
        enabled: true,
        scheduler: 'cron: 0 12 * * *',
        params: '{"preset":"daily","variant":"extra"}',
        runState: TaskRunState.idle,
      ),
      const TaskInstance(
        id: 'patrol_xx1',
        instanceId: 'oas1',
        templateId: 'patrol',
        instanceName: 'xx1',
        enabled: true,
        scheduler: 'cron: 30 5 * * *',
        params: '{"preset":"patrol","variant":"xx1"}',
        runState: TaskRunState.goalReferenced,
      ),
      const TaskInstance(
        id: 'patrol_xx2',
        instanceId: 'oas1',
        templateId: 'patrol',
        instanceName: 'xx2',
        enabled: false,
        scheduler: 'cron: 30 5 * * *',
        params: '{"preset":"patrol","variant":"xx2"}',
        runState: TaskRunState.idle,
      ),
    ]);
  } else if (isOas2) {
    instances.add(
      const TaskInstance(
        id: 'daily_extra',
        instanceId: 'oas2',
        templateId: 'daily',
        instanceName: 'extra',
        enabled: false,
        scheduler: 'cron: 0 12 * * *',
        params: '{"preset":"daily","variant":"extra"}',
        runState: TaskRunState.idle,
      ),
    );
  }

  const schemeTypes = [
    TaskSchemeType(id: 'standard', labelKey: 'taskSchemeTypeStandard'),
    TaskSchemeType(id: 'compact', labelKey: 'taskSchemeTypeCompact'),
    TaskSchemeType(id: 'raid', labelKey: 'taskSchemeTypeRaid'),
  ];

  final schemes = isOas1
      ? const [
          DisplayScheme(
            id: 'default',
            name: 'taskSchemeDefault',
            typeId: 'standard',
            groups: [
              TaskGroup(
                id: 'default_daily',
                name: 'taskGroupDaily',
                taskIds: ['daily', 'daily_extra', 'restart', 'bounty'],
              ),
              TaskGroup(
                id: 'default_soul',
                name: 'taskGroupSoul',
                taskIds: ['patrol', 'patrol_xx1', 'patrol_xx2'],
              ),
              TaskGroup(
                id: 'default_realm',
                name: 'taskGroupRealm',
                taskIds: ['realm', 'realmGift', 'explore', 'guild'],
              ),
            ],
          ),
          DisplayScheme(
            id: 'compact',
            name: 'taskSchemeCompact',
            typeId: 'compact',
            groups: [
              TaskGroup(
                id: 'compact_common',
                name: 'taskGroupCommon',
                taskIds: ['daily', 'patrol', 'restart'],
              ),
              TaskGroup(
                id: 'compact_realm',
                name: 'taskGroupRealm',
                taskIds: ['realm', 'explore'],
              ),
            ],
          ),
          DisplayScheme(
            id: 'raid',
            name: 'taskSchemeRaid',
            typeId: 'raid',
            groups: [
              TaskGroup(
                id: 'raid_group',
                name: 'taskGroupRaid',
                taskIds: ['hunt', 'breakthrough', 'guild'],
              ),
            ],
          ),
        ]
      : const [
          DisplayScheme(
            id: 'default',
            name: 'taskSchemeDefault',
            typeId: 'standard',
            groups: [
              TaskGroup(
                id: 'oas2_daily',
                name: 'taskGroupDaily',
                taskIds: ['daily', 'daily_extra'],
              ),
            ],
          ),
          DisplayScheme(
            id: 'compact',
            name: 'taskSchemeCompact',
            typeId: 'compact',
            groups: [
              TaskGroup(
                id: 'oas2_common',
                name: 'taskGroupCommon',
                taskIds: ['daily', 'dispatch'],
              ),
            ],
          ),
        ];

  return TasksInstanceState(
    instanceId: instanceId,
    device: isOas1
        ? const TaskDevice(
            type: TaskDeviceType.emulator,
            name: 'LDPlayer',
            adbAddress: '127.0.0.1:5555',
            online: true,
            brand: TaskDeviceBrand.ldplayer,
          )
        : const TaskDevice(
            type: TaskDeviceType.phone,
            name: 'Pixel 9',
            adbAddress: '192.168.1.24:5555',
            online: false,
          ),
    templates: availableTemplates,
    instances: instances,
    schemeTypes: schemeTypes,
    schemes: schemes,
    currentSchemeId: 'default',
    nextInstanceId: 1,
    nextSchemeId: 1,
    nextGroupId: 1,
  );
}
