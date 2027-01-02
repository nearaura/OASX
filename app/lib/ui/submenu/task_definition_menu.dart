import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/appearance_state.dart';
import 'package:oasx/state/tasks/tasks_state.dart';
import 'package:oasx/ui/common/component/sidebar_reveal.dart';
import 'package:oasx/ui/common/task_icons.dart';
import 'package:oasx/ui/submenu/tree_node.dart';
import 'package:oasx/ui/submenu/tree_view.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:oasx/ui/themes/semantic_colors.dart';
import 'package:oasx/ui/ui_state/submenu/submenu_state.dart';

const _ungroupedId = '__ungrouped__';

class TaskDefinitionMenu extends ConsumerStatefulWidget {
  const TaskDefinitionMenu({
    super.key,
    required this.menuId,
    required this.onLeafTap,
    this.selectedId,
    this.showLeafDisclosure = false,
  });

  final String menuId;
  final ValueChanged<String> onLeafTap;
  final String? selectedId;
  final bool showLeafDisclosure;

  @override
  ConsumerState<TaskDefinitionMenu> createState() => _TaskDefinitionMenuState();
}

class _TaskDefinitionMenuState extends ConsumerState<TaskDefinitionMenu> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _onLeafTap(TreeNodeData node) {
    final path = node.path;
    if (path != null) widget.onLeafTap(path);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(l10nRevisionProvider);
    final state = ref.watch(tasksInstancesProvider(widget.menuId));
    final expansion = ref.watch(subMenuExpansionProvider(widget.menuId));
    final iconStyle = ref.watch(
      appearanceProvider.select((settings) => settings.submenuIconStyle),
    );
    final scheme = state.currentScheme;
    final base = '/app/instances/${Uri.encodeComponent(widget.menuId)}';
    final query = _query.trim().toLowerCase();
    final groups = <TreeNodeData>[];
    final searchIds = <String>{};

    if (scheme != null) {
      for (final group in scheme.groups) {
        final groupLabel = group.name.tr();
        final groupMatches =
            query.isNotEmpty && groupLabel.toLowerCase().contains(query);
        final children = <TreeNodeData>[];
        for (final instance in state.instancesInGroup(group)) {
          final template = state.templateById(instance.templateId);
          if (template == null) continue;
          final label = instance.displayName(template.labelKey.tr());
          if (query.isEmpty ||
              groupMatches ||
              label.toLowerCase().contains(query)) {
            children.add(
              TreeNodeData(
                id: instance.id,
                label: label,
                path: '$base/argsview/${Uri.encodeComponent(instance.id)}',
                icon: taskTemplateIcon(template.icon),
                assetPath: taskTemplateNativeAsset(template.id),
                disabled: !instance.enabled,
              ),
            );
          }
        }
        if (query.isEmpty || groupMatches || children.isNotEmpty) {
          groups.add(
            TreeNodeData(
              id: group.id,
              label: groupLabel,
              icon: AppIcons.jobs,
              assetPath: taskGroupNativeAsset(),
              children: children,
              branch: true,
            ),
          );
          if (query.isNotEmpty) searchIds.add(group.id);
        }
      }

      final ungroupedLabel = 'taskGroupUngrouped'.tr();
      final ungroupedMatches =
          query.isNotEmpty && ungroupedLabel.toLowerCase().contains(query);
      final ungroupedChildren = <TreeNodeData>[];
      for (final instance in state.ungroupedInstances) {
        final template = state.templateById(instance.templateId);
        if (template == null) continue;
        final label = instance.displayName(template.labelKey.tr());
        if (query.isEmpty ||
            ungroupedMatches ||
            label.toLowerCase().contains(query)) {
          ungroupedChildren.add(
            TreeNodeData(
              id: instance.id,
              label: label,
              path: '$base/argsview/${Uri.encodeComponent(instance.id)}',
              icon: taskTemplateIcon(template.icon),
              assetPath: taskTemplateNativeAsset(template.id),
              disabled: !instance.enabled,
            ),
          );
        }
      }
      if (query.isEmpty || ungroupedMatches || ungroupedChildren.isNotEmpty) {
        groups.add(
          TreeNodeData(
            id: _ungroupedId,
            label: ungroupedLabel,
            icon: AppIcons.jobs,
            assetPath: taskGroupNativeAsset(),
            children: ungroupedChildren,
            branch: true,
          ),
        );
        if (query.isNotEmpty) searchIds.add(_ungroupedId);
      }
    }

    final expandedIds = query.isEmpty
        ? expansion
        : {...expansion, ...searchIds};
    final overview = TreeNodeData(
      id: 'overview',
      label: 'menuOverview'.tr(),
      path: '$base/overview',
      icon: AppIcons.panel,
    );

    final Widget tree;
    if (scheme == null) {
      tree = Text('taskDefinitionsNoScheme'.tr()).center().expandedFlex();
    } else if (query.isNotEmpty && groups.isEmpty) {
      tree = Text('taskDefinitionsSearchEmpty'.tr()).center().expandedFlex();
    } else if (state.instances.isEmpty) {
      tree = Text('taskDefinitionsNoTasks'.tr()).center().expandedFlex();
    } else {
      tree = TreeView(
        nodes: groups,
        selectedId: widget.selectedId,
        expandedIds: expandedIds,
        iconStyle: iconStyle,
        onLeafTap: _onLeafTap,
        onBranchTap: (node) {
          final id = node.id;
          if (id == null) return;
          ref.read(subMenuExpansionProvider(widget.menuId).notifier).toggle(id);
        },
        showLeafDisclosure: widget.showLeafDisclosure,
        revealOffset: 2,
      ).expandedFlex();
    }

    return Material(
      type: MaterialType.transparency,
      child: [
        MenuRevealGroup(
          index: 0,
          child: [
            _DeviceHeader(device: state.device),
            const Divider(indent: 12, endIndent: 12, height: 1),
          ].column(crossAxisAlignment: CrossAxisAlignment.stretch),
        ),
        MenuRevealGroup(
          index: 1,
          child: TreeNode(
            key: const ValueKey('task-definition-overview'),
            node: overview,
            selectedId: widget.selectedId,
            expandedIds: const {},
            iconStyle: iconStyle,
            onLeafTap: _onLeafTap,
            onBranchTap: (_) {},
            showLeafDisclosure: widget.showLeafDisclosure,
          ),
        ),
        tree,
        MenuRevealGroup(
          index: 2 + groups.length,
          child: _TaskToolbar(
            controller: _search,
            query: _query,
            onChanged: (value) => setState(() => _query = value),
            onClear: () {
              _search.clear();
              setState(() => _query = '');
            },
            onConfig: () => widget.onLeafTap('$base/taskconfigview'),
          ),
        ),
      ].column(crossAxisAlignment: CrossAxisAlignment.stretch),
    );
  }
}

class _DeviceHeader extends StatelessWidget {
  const _DeviceHeader({required this.device});

  final TaskDevice device;

  @override
  Widget build(BuildContext context) {
    final colors = OasxColors.of(context);
    final theme = Theme.of(context);
    final statusLabel =
        (device.online ? 'taskDefinitionsOnline' : 'taskDefinitionsOffline')
            .tr();
    final small = theme.textTheme.labelSmall?.copyWith(
      color: colors.textTertiary,
    );
    final asset = taskDeviceAsset(device.brand);
    final avatar = asset != null
        ? Image.asset(
            asset,
            key: const ValueKey('task-device-icon'),
            width: 28,
            height: 28,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
          ).clipRRect(borderRadius: BorderRadius.circular(8))
        : Icon(
            taskDeviceIcon(device.type),
            size: 18,
            color: colors.textTertiary,
          ).container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.65,
              ),
            ),
            alignment: Alignment.center,
          );
    return Semantics(
      key: const ValueKey('task-device-header'),
      container: true,
      label: '${device.name}, ${device.adbAddress}, $statusLabel',
      child:
          [
                [
                  avatar,
                  if (device.online)
                    const SizedBox(width: 6, height: 6)
                        .container(
                          key: const ValueKey('task-device-status'),
                          decoration: const BoxDecoration(
                            color: Color(0xff34c759),
                            shape: BoxShape.circle,
                          ),
                        )
                        .positioned(top: 0, right: 0),
                ].stack(clipBehavior: Clip.none),
                8.0.gapHorizontal,
                [
                      Text(
                        device.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium,
                      ),
                      Text(
                        device.adbAddress,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: small,
                      ),
                    ]
                    .column(crossAxisAlignment: CrossAxisAlignment.start)
                    .expandedFlex(),
              ]
              .row(crossAxisAlignment: CrossAxisAlignment.center)
              .padding(const EdgeInsets.fromLTRB(12, 12, 12, 12)),
    );
  }
}

class _TaskToolbar extends StatelessWidget {
  const _TaskToolbar({
    required this.controller,
    required this.query,
    required this.onChanged,
    required this.onClear,
    required this.onConfig,
  });

  final TextEditingController controller;
  final String query;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final VoidCallback onConfig;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controlInk = theme.colorScheme.onSurface;
    final controlFill = controlInk.withValues(alpha: 0.06);
    final controlBorder = controlInk.withValues(alpha: 0.14);
    return [
          TextField(
            key: const ValueKey('task-definition-search'),
            controller: controller,
            onChanged: onChanged,
            style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
            decoration: InputDecoration(
              hintText: 'taskDefinitionsSearchHint'.tr(),
              hintStyle: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
              filled: true,
              fillColor: controlFill,
              prefixIcon: const Icon(AppIcons.search, size: 14),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 28,
                minHeight: 28,
              ),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      key: const ValueKey('task-definition-search-clear'),
                      tooltip: 'commonClose'.tr(),
                      onPressed: onClear,
                      icon: const Icon(AppIcons.close, size: 14),
                    ),
              suffixIconConstraints: const BoxConstraints(
                minWidth: 28,
                minHeight: 28,
              ),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 0,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: controlBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: controlBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: theme.colorScheme.primary),
              ),
            ),
          ).sizedBox(height: 28).expandedFlex(),
          6.0.gapHorizontal,
          IconButton(
            key: const ValueKey('task-config-entry'),
            tooltip: 'taskConfigTitle'.tr(),
            onPressed: onConfig,
            style: IconButton.styleFrom(
              backgroundColor: controlFill,
              foregroundColor: theme.colorScheme.onSurfaceVariant,
              minimumSize: const Size(28, 28),
              maximumSize: const Size(28, 28),
              padding: EdgeInsets.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(color: controlBorder),
              ),
            ),
            icon: const Icon(AppIcons.settings, size: 16),
          ),
        ]
        .row(crossAxisAlignment: CrossAxisAlignment.center)
        .padding(const EdgeInsets.fromLTRB(12, 0, 12, 11));
  }
}
