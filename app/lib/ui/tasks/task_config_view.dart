import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/appearance_state.dart';
import 'package:oasx/state/instance_state.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/state/tasks/tasks_state.dart';
import 'package:oasx/themes/submenu_icon_style.dart';
import 'package:oasx/ui/common/feedback.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/common/style/style_gap.dart';
import 'package:oasx/ui/common/surfaces/theme_surface.dart';
import 'package:oasx/ui/common/task_icons.dart';
import 'package:oasx/ui/tasks/task_config_dialogs.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:oasx/ui/themes/semantic_colors.dart';

const _ungroupedId = '__ungrouped__';

enum _TaskDragKind { group, instance }

class _TaskDragData {
  const _TaskDragData.group(this.id, this.schemeId)
    : kind = _TaskDragKind.group;

  const _TaskDragData.instance(this.id)
    : kind = _TaskDragKind.instance,
      schemeId = '';

  final _TaskDragKind kind;
  final String id;
  final String schemeId;
}

@RoutePage(name: 'TaskConfigRoute')
class TaskConfigView extends ConsumerStatefulWidget {
  const TaskConfigView({super.key});

  static const path = 'instances/:instanceId/taskconfigview';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      id: 'taskconfig',
      label: 'taskConfigTitle',
      title: 'taskConfigTitle',
    ),
  };

  @override
  ConsumerState<TaskConfigView> createState() => _TaskConfigViewState();
}

class _TaskConfigViewState extends ConsumerState<TaskConfigView> {
  final _collapsedGroups = <String>{};
  final _instanceName = TextEditingController();
  String? _editingInstanceId;
  String? _instanceNameError;

  String get _instanceId =>
      context.routeData.params.optString('instanceId') ?? '';

  @override
  void dispose() {
    _instanceName.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(l10nRevisionProvider);
    final instanceId = _instanceId;
    final state = ref.watch(tasksInstancesProvider(instanceId));
    final iconStyle = ref.watch(
      appearanceProvider.select((settings) => settings.submenuIconStyle),
    );
    if (!instanceTasks.containsKey(instanceId) || state.templates.isEmpty) {
      return Text('overviewInstanceNotFound'.tr()).center();
    }
    final scheme = state.currentScheme;
    return Material(
      type: MaterialType.transparency,
      child:
          [
                TextButton.icon(
                  key: const ValueKey('task-config-return'),
                  onPressed: _returnOverview,
                  icon: const Icon(AppIcons.back, size: 18),
                  label: Text('taskConfigReturnOverview'.tr()),
                ).align(alignment: Alignment.centerLeft),
                if (scheme != null) ...[
                  ThemeSurface(
                    margin: EdgeInsets.zero,
                    child: _buildSchemeBar(state, scheme),
                  ),
                  10.0.gapVertical,
                ],
                if (scheme == null)
                  _buildEmptyScheme().expandedFlex()
                else
                  ThemeSurface(
                    margin: EdgeInsets.zero,
                    child: [
                      _buildToolbar(state),
                      const Divider(height: 1),
                      _buildTree(state, scheme, iconStyle).expandedFlex(),
                    ].column(crossAxisAlignment: CrossAxisAlignment.stretch),
                  ).expandedFlex(),
              ]
              .column(crossAxisAlignment: CrossAxisAlignment.stretch)
              .padding(const EdgeInsets.fromLTRB(10, 6, 10, 10)),
    );
  }

  Widget _buildSchemeBar(TasksInstanceState state, DisplayScheme scheme) {
    final theme = Theme.of(context);
    final type = state.schemeTypeById(scheme.typeId);
    final typeLabel =
        type?.labelKey.tr() ?? 'taskConfigSchemeTypeNotFound'.tr();
    return [
          PopupMenuButton<String>(
            key: const ValueKey('task-scheme-selector'),
            tooltip: 'taskConfigSelectScheme'.tr(),
            onSelected: _selectScheme,
            itemBuilder: (context) => [
              for (final item in state.schemes)
                PopupMenuItem<String>(
                  value: item.id,
                  child: Text(item.name.tr()),
                ),
            ],
            child:
                [
                      Text(
                        scheme.name.tr(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ).flex(),
                      4.0.gapHorizontal,
                      const Icon(AppIcons.expand, size: 18),
                    ]
                    .row(mainAxisSize: MainAxisSize.min)
                    .constrainedBox(
                      constraints: const BoxConstraints(maxWidth: 210),
                    )
                    .padding(
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    ),
          ),
          Text(
                typeLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSecondaryContainer,
                ),
              )
              .padding(const EdgeInsets.symmetric(horizontal: 8, vertical: 4))
              .container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
          PopupMenuButton<String>(
            key: const ValueKey('task-scheme-more'),
            tooltip: 'commonMore'.tr(),
            icon: const Icon(AppIcons.more),
            onSelected: (value) =>
                unawaited(_handleSchemeAction(scheme, value)),
            itemBuilder: (context) => [
              PopupMenuItem<String>(
                value: 'copy',
                child: Text('taskConfigSchemeCopy'.tr()),
              ),
              PopupMenuItem<String>(
                value: 'rename',
                child: Text('taskConfigSchemeRename'.tr()),
              ),
              PopupMenuItem<String>(
                value: 'delete',
                child: Text('taskConfigSchemeDelete'.tr()),
              ),
            ],
          ),
          TextButton.icon(
            key: const ValueKey('task-scheme-add'),
            onPressed: () => unawaited(_addScheme()),
            icon: const Icon(AppIcons.add, size: 18),
            label: Text('taskConfigAddScheme'.tr()),
          ),
        ]
        .toWrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
        )
        .padding(const EdgeInsets.fromLTRB(8, 4, 8, 4));
  }

  Widget _buildToolbar(TasksInstanceState state) =>
      [
            TextButton.icon(
              key: const ValueKey('task-add-instance'),
              onPressed: state.templates.isEmpty
                  ? null
                  : () => unawaited(_addInstance()),
              icon: const Icon(AppIcons.add, size: 18),
              label: Text('taskConfigAddInstance'.tr()),
            ),
            TextButton.icon(
              key: const ValueKey('task-add-group'),
              onPressed: () => unawaited(_addGroup()),
              icon: const Icon(AppIcons.add, size: 18),
              label: Text('taskConfigAddGroup'.tr()),
            ),
          ]
          .row(mainAxisSize: MainAxisSize.min)
          .padding(const EdgeInsets.fromLTRB(8, 4, 8, 4));

  Widget _buildEmptyScheme() => ThemeSurface(
    margin: EdgeInsets.zero,
    child:
        [
              Icon(
                AppIcons.folder,
                size: 32,
                color: OasxColors.of(context).textTertiary,
              ),
              12.0.gapVertical,
              Text(
                'taskConfigNoSchemeTitle'.tr(),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              6.0.gapVertical,
              Text(
                'taskConfigNoSchemeBody'.tr(),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: OasxColors.of(context).textTertiary),
              ),
              16.0.gapVertical,
              FilledButton.icon(
                key: const ValueKey('task-scheme-create-empty'),
                onPressed: () => unawaited(_addScheme()),
                icon: const Icon(AppIcons.add, size: 18),
                label: Text('taskConfigAddScheme'.tr()),
              ),
            ]
            .column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
            )
            .center()
            .padding(const EdgeInsets.all(24)),
  );

  Widget _buildTree(
    TasksInstanceState state,
    DisplayScheme scheme,
    SubmenuIconStyle iconStyle,
  ) {
    final groups = scheme.groups;
    return ListView(
      key: const ValueKey('task-config-tree'),
      padding: EdgeInsets.zero,
      children: [
        if (groups.isEmpty)
          Text(
            'taskConfigNoGroups'.tr(),
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: OasxColors.of(context).textTertiary),
          ).padding(const EdgeInsets.fromLTRB(12, 10, 12, 6)),
        for (var index = 0; index < groups.length; index++)
          _buildGroupCard(state, scheme, groups[index], index, iconStyle),
        _buildUngroupedCard(state, scheme, iconStyle),
      ],
    );
  }

  Widget _buildGroupCard(
    TasksInstanceState state,
    DisplayScheme scheme,
    TaskGroup group,
    int index,
    SubmenuIconStyle iconStyle,
  ) {
    final theme = Theme.of(context);
    final expanded = !_collapsedGroups.contains(group.id);
    final header = _buildGroupHeader(state, scheme, group, index, expanded);
    return DragTarget<_TaskDragData>(
      key: ValueKey('task-group-drop-${group.id}'),
      onWillAcceptWithDetails: (details) =>
          details.data.kind == _TaskDragKind.instance,
      onAcceptWithDetails: (details) =>
          _moveInstance(details.data.id, group.id),
      builder: (context, candidate, rejected) {
        final highlighted = candidate.isNotEmpty;
        return [
              header,
              if (expanded)
                for (final instance in state.instancesInGroup(group))
                  _buildInstanceRow(state, scheme, instance, iconStyle),
              const Divider(height: 1),
            ]
            .column(crossAxisAlignment: CrossAxisAlignment.stretch)
            .container(
              color: highlighted
                  ? theme.colorScheme.primary.withValues(alpha: 0.08)
                  : null,
            );
      },
    );
  }

  Widget _buildGroupHeader(
    TasksInstanceState state,
    DisplayScheme scheme,
    TaskGroup group,
    int index,
    bool expanded,
  ) {
    final theme = Theme.of(context);
    final name = group.name.tr();
    final titleRow = [
      IconButton(
        key: ValueKey('task-group-toggle-${group.id}'),
        onPressed: () => _toggleGroup(group.id),
        style: IconButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size(32, 32),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        icon: RotatedBox(
          quarterTurns: expanded ? 2 : 0,
          child: const Icon(AppIcons.expand, size: 18),
        ),
      ),
      TextButton(
        key: ValueKey('task-group-name-${group.id}'),
        onPressed: () => _toggleGroup(group.id),
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          minimumSize: const Size(0, 32),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          alignment: Alignment.centerLeft,
        ),
        child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
      ).expandedFlex(),
      Tooltip(
        message: 'taskConfigDragGroupHandle'.tr(),
        child: Draggable<_TaskDragData>(
          key: ValueKey('task-group-drag-${group.id}'),
          data: _TaskDragData.group(group.id, scheme.id),
          feedback: _TaskDragFeedback(label: name),
          childWhenDragging: const Icon(
            AppIcons.dragHandle,
            size: 18,
          ).opacity(0.35),
          child: const Icon(AppIcons.dragHandle, size: 18),
        ).center().sizedBox(width: 28, height: 36),
      ),
    ].row(crossAxisAlignment: CrossAxisAlignment.center);

    final actionsRow =
        [
          TextButton(
            key: ValueKey('task-group-up-${group.id}'),
            onPressed: index > 0 ? () => _moveGroupBy(scheme, group, -1) : null,
            child: Text('commonMoveUp'.tr()),
          ),
          TextButton(
            key: ValueKey('task-group-down-${group.id}'),
            onPressed: index < scheme.groups.length - 1
                ? () => _moveGroupBy(scheme, group, 1)
                : null,
            child: Text('commonMoveDown'.tr()),
          ),
          PopupMenuButton<String>(
            key: ValueKey('task-group-more-${group.id}'),
            tooltip: 'commonMore'.tr(),
            icon: const Icon(AppIcons.more),
            onSelected: (value) =>
                unawaited(_handleGroupAction(scheme, group, value)),
            itemBuilder: (context) => [
              PopupMenuItem<String>(
                value: 'rename',
                child: Text('taskConfigGroupRename'.tr()),
              ),
              PopupMenuItem<String>(
                value: 'copy',
                child: Text('taskConfigGroupCopy'.tr()),
              ),
              PopupMenuItem<String>(
                value: 'delete',
                child: Text('taskConfigGroupDelete'.tr()),
              ),
            ],
          ),
        ].row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
        );

    final content = LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 520) {
          return [
            titleRow,
            actionsRow.align(alignment: Alignment.centerRight),
          ].column(crossAxisAlignment: CrossAxisAlignment.stretch);
        }
        return [
          titleRow.expandedFlex(),
          actionsRow,
        ].row(crossAxisAlignment: CrossAxisAlignment.center);
      },
    );

    return DragTarget<_TaskDragData>(
      key: ValueKey('task-group-target-${group.id}'),
      onWillAcceptWithDetails: (details) =>
          details.data.kind == _TaskDragKind.group &&
          details.data.id != group.id,
      onAcceptWithDetails: (details) =>
          _reorderGroupTo(scheme.id, details.data.id, group.id),
      builder: (context, candidate, rejected) {
        final hovering = candidate.isNotEmpty;
        return content
            .padding(const EdgeInsets.fromLTRB(8, 2, 4, 2))
            .container(
              decoration: hovering
                  ? BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: theme.colorScheme.primary,
                          width: 2,
                        ),
                      ),
                    )
                  : null,
            );
      },
    );
  }

  Widget _buildUngroupedCard(
    TasksInstanceState state,
    DisplayScheme scheme,
    SubmenuIconStyle iconStyle,
  ) {
    final theme = Theme.of(context);
    final expanded = !_collapsedGroups.contains(_ungroupedId);
    final instances = state.ungroupedInstances;
    return DragTarget<_TaskDragData>(
      key: const ValueKey('task-group-drop-ungrouped'),
      onWillAcceptWithDetails: (details) =>
          details.data.kind == _TaskDragKind.instance,
      onAcceptWithDetails: (details) => _moveInstance(details.data.id, null),
      builder: (context, candidate, rejected) {
        final highlighted = candidate.isNotEmpty;
        return [
              [
                    IconButton(
                      key: const ValueKey('task-group-toggle-$_ungroupedId'),
                      onPressed: () => _toggleGroup(_ungroupedId),
                      style: IconButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(32, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: RotatedBox(
                        quarterTurns: expanded ? 2 : 0,
                        child: const Icon(AppIcons.expand, size: 18),
                      ),
                    ),
                    TextButton(
                      key: const ValueKey('task-group-name-$_ungroupedId'),
                      onPressed: () => _toggleGroup(_ungroupedId),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        alignment: Alignment.centerLeft,
                      ),
                      child: Text(
                        'taskConfigUngrouped'.tr(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ).expandedFlex(),
                  ]
                  .row(crossAxisAlignment: CrossAxisAlignment.center)
                  .padding(const EdgeInsets.fromLTRB(8, 2, 4, 2)),
              if (expanded)
                for (final instance in instances)
                  _buildInstanceRow(state, scheme, instance, iconStyle),
            ]
            .column(crossAxisAlignment: CrossAxisAlignment.stretch)
            .container(
              color: highlighted
                  ? theme.colorScheme.primary.withValues(alpha: 0.08)
                  : null,
            );
      },
    );
  }

  Widget _buildInstanceRow(
    TasksInstanceState state,
    DisplayScheme scheme,
    TaskInstance instance,
    SubmenuIconStyle iconStyle,
  ) {
    final template = state.templateById(instance.templateId);
    if (template == null) return const SizedBox.shrink();
    final label = instance.displayName(template.labelKey.tr());
    final icon = AppIcons.resolve(
      taskTemplateIcon(template.icon),
      iconStyle == SubmenuIconStyle.native
          ? SubmenuIconStyle.semiBold
          : iconStyle,
    );
    final iconAsset = taskTemplateNativeAsset(template.id);
    final iconWidget = _taskInstanceIcon(
      icon,
      iconAsset,
      iconStyle,
      instance.enabled,
    );
    final colors = OasxColors.of(context);
    if (_editingInstanceId == instance.id) {
      return [
            if (iconStyle != SubmenuIconStyle.none) ...[
              _taskInstanceIcon(icon, iconAsset, iconStyle, false),
              8.0.gapHorizontal,
            ],
            TextField(
              key: ValueKey('task-instance-name-${instance.id}'),
              controller: _instanceName,
              autofocus: true,
              onChanged: (value) => _validateInstanceName(instance, value),
              onSubmitted: (_) => _saveInstanceRename(instance),
              decoration: InputDecoration(
                hintText: 'taskConfigInstanceNameHint'.tr(),
                errorText: _instanceNameError?.tr(),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 8,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ).expandedFlex(),
            IconButton(
              key: ValueKey('task-instance-save-${instance.id}'),
              tooltip: 'commonSave'.tr(),
              onPressed:
                  _instanceNameError == null &&
                      _instanceName.text.trim().isNotEmpty
                  ? () => _saveInstanceRename(instance)
                  : null,
              icon: const Icon(AppIcons.selected, size: 18),
            ),
            IconButton(
              key: ValueKey('task-instance-cancel-${instance.id}'),
              tooltip: 'commonCancel'.tr(),
              onPressed: _cancelInstanceRename,
              icon: const Icon(AppIcons.close, size: 18),
            ),
          ]
          .row(crossAxisAlignment: CrossAxisAlignment.center)
          .padding(const EdgeInsets.only(left: 32, right: 4))
          .container(key: ValueKey('task-instance-edit-${instance.id}'));
    }
    return [
          Tooltip(
            message: 'taskConfigDragInstanceHandle'.tr(),
            child: Draggable<_TaskDragData>(
              key: ValueKey('task-instance-drag-${instance.id}'),
              data: _TaskDragData.instance(instance.id),
              feedback: _TaskDragFeedback(label: label),
              childWhenDragging: const Icon(
                AppIcons.dragHandle,
                size: 18,
              ).opacity(0.35),
              child: const Icon(AppIcons.dragHandle, size: 18),
            ).center().sizedBox(width: 28, height: 36),
          ),
          4.0.gapHorizontal,
          if (iconStyle != SubmenuIconStyle.none) ...[
            iconWidget,
            8.0.gapHorizontal,
          ],
          TextButton(
            key: ValueKey('task-instance-settings-${instance.id}'),
            onPressed: () => _openInstanceSettings(instance),
            style: TextButton.styleFrom(
              foregroundColor: instance.enabled ? null : colors.textDisabled,
              padding: const EdgeInsets.symmetric(horizontal: 2),
              minimumSize: const Size(0, 36),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              alignment: Alignment.centerLeft,
            ),
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ).expandedFlex(),
          4.0.gapHorizontal,
          Tooltip(
            message:
                (instance.enabled
                        ? 'taskConfigDisableInstance'
                        : 'taskConfigEnableInstance')
                    .tr(),
            child: Switch(
              key: ValueKey('task-instance-switch-${instance.id}'),
              value: instance.enabled,
              onChanged: (value) => _toggleInstance(instance, value),
            ),
          ),
          PopupMenuButton<String>(
            key: ValueKey('task-instance-more-${instance.id}'),
            tooltip: 'commonMore'.tr(),
            icon: const Icon(AppIcons.more),
            onSelected: (value) => _handleInstanceMenu(instance, value),
            itemBuilder: (context) => [
              PopupMenuItem<String>(
                value: 'edit',
                child: Text('taskConfigInstanceEdit'.tr()),
              ),
              PopupMenuItem<String>(
                value: 'rename',
                child: Text('taskConfigInstanceRename'.tr()),
              ),
              PopupMenuItem<String>(
                value: 'copy',
                child: Text('taskConfigInstanceCopy'.tr()),
              ),
              const PopupMenuDivider(),
              PopupMenuItem<String>(
                enabled: false,
                child: Text('commonMoveTo'.tr()),
              ),
              for (final target in scheme.groups)
                PopupMenuItem<String>(
                  value: 'move:${target.id}',
                  enabled:
                      target.id != state.groupIdForTask(scheme, instance.id),
                  child: Text(target.name.tr()),
                ),
              PopupMenuItem<String>(
                value: 'move:',
                enabled: state.groupIdForTask(scheme, instance.id) != null,
                child: Text('taskConfigUngrouped'.tr()),
              ),
              const PopupMenuDivider(),
              PopupMenuItem<String>(
                value: 'delete',
                child: Text('taskConfigInstanceDelete'.tr()),
              ),
            ],
          ),
        ]
        .row(crossAxisAlignment: CrossAxisAlignment.center)
        .padding(const EdgeInsets.only(left: 32, right: 4))
        .container(key: ValueKey('task-instance-row-${instance.id}'));
  }

  Widget _taskInstanceIcon(
    IconData icon,
    String? assetPath,
    SubmenuIconStyle style,
    bool enabled,
  ) {
    final color = enabled ? null : OasxColors.of(context).textDisabled;
    if (style == SubmenuIconStyle.native && assetPath != null) {
      return Image.asset(assetPath, width: 18, height: 18, fit: BoxFit.contain);
    }
    return Icon(icon, size: 18, color: color);
  }

  Future<void> _addScheme() async {
    final state = ref.read(tasksInstancesProvider(_instanceId));
    if (state.schemeTypes.isEmpty) return;
    final draft = await showTaskSchemeDialog(
      context,
      state: state,
      titleKey: 'taskConfigAddScheme',
      confirmKey: 'commonCreate',
    );
    if (!mounted || draft == null) return;
    _showResult(
      ref
          .read(tasksInstancesProvider(_instanceId).notifier)
          .createScheme(name: draft.name, typeId: draft.typeId),
      'taskConfigSchemeCreated',
    );
  }

  Future<void> _handleSchemeAction(DisplayScheme scheme, String action) async {
    final notifier = ref.read(tasksInstancesProvider(_instanceId).notifier);
    if (action == 'copy') {
      _showResult(
        notifier.duplicateScheme(scheme.id),
        'taskConfigSchemeCopied',
      );
      return;
    }
    if (action == 'rename') {
      final state = ref.read(tasksInstancesProvider(_instanceId));
      final draft = await showTaskSchemeDialog(
        context,
        state: state,
        initial: scheme,
        titleKey: 'taskConfigSchemeRename',
        confirmKey: 'commonSave',
      );
      if (!mounted || draft == null) return;
      _showResult(
        ref
            .read(tasksInstancesProvider(_instanceId).notifier)
            .renameScheme(scheme.id, draft.name),
        'taskConfigSchemeRenamed',
      );
      return;
    }
    if (action == 'delete') {
      final confirmed = await showTaskDeleteDialog(
        context,
        title: 'taskConfigDeleteSchemeConfirm'.tr().replaceAll(
          '{name}',
          scheme.name.tr(),
        ),
        body: 'taskConfigDeleteSchemeBody'.tr(),
      );
      if (!mounted || !confirmed) return;
      _showResult(
        ref
            .read(tasksInstancesProvider(_instanceId).notifier)
            .deleteScheme(scheme.id),
        'taskConfigSchemeDeleted',
      );
    }
  }

  void _selectScheme(String schemeId) {
    if (_editingInstanceId != null) setState(_clearRename);
    _showFailure(
      ref
          .read(tasksInstancesProvider(_instanceId).notifier)
          .selectScheme(schemeId),
    );
  }

  Future<void> _addGroup() async {
    final state = ref.read(tasksInstancesProvider(_instanceId));
    final scheme = state.currentScheme;
    if (scheme == null) return;
    final name = await showTaskNameDialog(
      context,
      titleKey: 'taskConfigAddGroup',
      labelKey: 'taskConfigGroupName',
      hintKey: 'taskConfigGroupNameHint',
      confirmKey: 'commonCreate',
      initialValue: suggestTaskGroupName(state, scheme.id),
    );
    if (!mounted || name == null) return;
    _showResult(
      ref
          .read(tasksInstancesProvider(_instanceId).notifier)
          .createGroup(scheme.id, name),
      'taskConfigGroupCreated',
    );
  }

  Future<void> _handleGroupAction(
    DisplayScheme scheme,
    TaskGroup group,
    String action,
  ) async {
    if (action == 'copy') {
      _showResult(
        ref
            .read(tasksInstancesProvider(_instanceId).notifier)
            .duplicateGroup(scheme.id, group.id),
        'taskConfigGroupCopied',
      );
      return;
    }
    if (action == 'rename') {
      final name = await showTaskNameDialog(
        context,
        titleKey: 'taskConfigGroupRename',
        labelKey: 'taskConfigGroupName',
        hintKey: 'taskConfigGroupNameHint',
        confirmKey: 'commonSave',
        initialValue: group.name.tr(),
      );
      if (!mounted || name == null) return;
      _showResult(
        ref
            .read(tasksInstancesProvider(_instanceId).notifier)
            .renameGroup(scheme.id, group.id, name),
        'taskConfigGroupRenamed',
      );
      return;
    }
    if (action == 'delete') {
      final confirmed = await showTaskDeleteDialog(
        context,
        title: 'taskConfigDeleteGroupConfirm'.tr().replaceAll(
          '{name}',
          group.name.tr(),
        ),
        body: 'taskConfigDeleteGroupBody'.tr(),
      );
      if (!mounted || !confirmed) return;
      _showResult(
        ref
            .read(tasksInstancesProvider(_instanceId).notifier)
            .deleteGroup(scheme.id, group.id),
        'taskConfigGroupDeleted',
      );
    }
  }

  void _moveGroupBy(DisplayScheme scheme, TaskGroup group, int delta) {
    _showFailure(
      ref
          .read(tasksInstancesProvider(_instanceId).notifier)
          .moveGroupBy(scheme.id, group.id, delta),
    );
  }

  void _reorderGroupTo(String schemeId, String groupId, String targetGroupId) {
    _showFailure(
      ref
          .read(tasksInstancesProvider(_instanceId).notifier)
          .reorderGroupTo(schemeId, groupId, targetGroupId),
    );
  }

  void _toggleGroup(String groupId) {
    setState(() {
      if (!_collapsedGroups.add(groupId)) _collapsedGroups.remove(groupId);
    });
  }

  Future<void> _addInstance() async {
    final state = ref.read(tasksInstancesProvider(_instanceId));
    if (state.currentScheme == null || state.templates.isEmpty) return;
    final draft = await showTaskInstanceDialog(context, state: state);
    if (!mounted || draft == null) return;
    _showResult(
      ref
          .read(tasksInstancesProvider(_instanceId).notifier)
          .createInstance(
            templateId: draft.templateId,
            instanceName: draft.name,
          ),
      'taskConfigInstanceCreated',
    );
  }

  void _beginInstanceRename(TaskInstance instance) {
    setState(() {
      _editingInstanceId = instance.id;
      _instanceName.text = instance.instanceName;
      _instanceName.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _instanceName.text.length,
      );
      _instanceNameError = null;
    });
  }

  void _validateInstanceName(TaskInstance instance, String value) {
    final trimmed = value.trim();
    final state = ref.read(tasksInstancesProvider(_instanceId));
    final error = trimmed.isEmpty
        ? 'taskConfigNameRequired'
        : state.instanceNameExists(
            templateId: instance.templateId,
            name: trimmed,
            excludeId: instance.id,
          )
        ? 'taskConfigDuplicateInstanceName'
        : null;
    if (_instanceNameError != error) {
      setState(() => _instanceNameError = error);
    }
  }

  void _saveInstanceRename(TaskInstance instance) {
    final name = _instanceName.text.trim();
    if (name.isEmpty) {
      _validateInstanceName(instance, name);
      return;
    }
    final result = ref
        .read(tasksInstancesProvider(_instanceId).notifier)
        .renameInstance(instance.id, name);
    if (!result.ok) {
      _showResult(result, '');
      return;
    }
    setState(_clearRename);
    _showResult(result, 'taskConfigInstanceRenamed');
  }

  void _cancelInstanceRename() {
    setState(_clearRename);
  }

  void _clearRename() {
    _editingInstanceId = null;
    _instanceNameError = null;
    _instanceName.clear();
  }

  void _toggleInstance(TaskInstance instance, bool value) {
    _showFailure(
      ref
          .read(tasksInstancesProvider(_instanceId).notifier)
          .setInstanceEnabled(instance.id, value),
    );
  }

  void _moveInstance(String taskId, String? groupId) {
    _showFailure(
      ref
          .read(tasksInstancesProvider(_instanceId).notifier)
          .moveInstance(taskId, groupId),
    );
  }

  void _handleInstanceMenu(TaskInstance instance, String value) {
    if (value == 'edit') {
      _openInstanceSettings(instance);
      return;
    }
    if (value == 'rename') {
      _beginInstanceRename(instance);
      return;
    }
    if (value == 'copy') {
      _showResult(
        ref
            .read(tasksInstancesProvider(_instanceId).notifier)
            .duplicateInstance(instance.id),
        'taskConfigInstanceCopied',
      );
      return;
    }
    if (value == 'delete') {
      unawaited(_deleteInstance(instance));
      return;
    }
    if (value.startsWith('move:')) {
      final target = value.substring(5);
      _moveInstance(instance.id, target.isEmpty ? null : target);
    }
  }

  Future<void> _deleteInstance(TaskInstance instance) async {
    final state = ref.read(tasksInstancesProvider(_instanceId));
    final template = state.templateById(instance.templateId);
    final label = template == null
        ? instance.instanceName
        : instance.displayName(template.labelKey.tr());
    final risks = <String>[
      if (instance.runState == TaskRunState.running)
        'taskConfigDeleteRiskRunning'.tr(),
      if (instance.runState == TaskRunState.queued)
        'taskConfigDeleteRiskQueued'.tr(),
      if (instance.runState == TaskRunState.goalReferenced)
        'taskConfigDeleteRiskGoal'.tr(),
    ];
    final confirmed = await showTaskDeleteDialog(
      context,
      title: 'taskConfigDeleteInstanceConfirm'.tr().replaceAll('{name}', label),
      body: 'taskConfigDeleteInstanceBody'.tr(),
      risks: risks,
    );
    if (!mounted || !confirmed) return;
    _showResult(
      ref
          .read(tasksInstancesProvider(_instanceId).notifier)
          .deleteInstance(instance.id),
      'taskConfigInstanceDeleted',
    );
  }

  void _openInstanceSettings(TaskInstance instance) {
    ref
        .read(navigationProvider.notifier)
        .open(
          '/app/instances/${Uri.encodeComponent(_instanceId)}/argsview/${Uri.encodeComponent(instance.id)}',
        );
  }

  void _returnOverview() {
    ref
        .read(navigationProvider.notifier)
        .open('/app/instances/${Uri.encodeComponent(_instanceId)}/overview');
  }

  void _showResult(TaskOperationResult result, String successKey) {
    if (!mounted) return;
    if (result.ok) {
      showFeedback(context, successKey.tr());
    } else {
      _showFailure(result);
    }
  }

  void _showFailure(TaskOperationResult result) {
    if (result.ok || !mounted) return;
    showFeedback(context, (result.errorKey ?? 'feedbackSaved').tr());
  }
}

class _TaskDragFeedback extends StatelessWidget {
  const _TaskDragFeedback({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHigh,
      elevation: 4,
      borderRadius: BorderRadius.circular(8),
      child: Text(
        label,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurface,
        ),
      ).padding(const EdgeInsets.symmetric(horizontal: 10, vertical: 6)),
    );
  }
}
