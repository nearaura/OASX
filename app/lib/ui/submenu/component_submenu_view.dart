import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/themes/submenu_icon_style.dart';
import 'package:oasx/themes/surfaces.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/common/task_icons.dart';
import 'package:oasx/ui/submenu/tree_node.dart';
import 'package:oasx/ui/submenu/tree_view.dart';
import 'package:oasx/ui/themes/app_icons.dart';

@RoutePage(name: 'ComponentSubmenuViewRoute')
class ComponentSubmenuView extends StatelessWidget {
  const ComponentSubmenuView({super.key});

  static const path = 'componentsubmenuview';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      menuId: 'home',
      id: 'component_submenu',
      label: 'menuComponentSubmenu',
      title: 'componentSubmenuTitle',
    ),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Text('componentSubmenuTitle'.tr(), style: theme.textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(
          'componentSubmenuIntro'.tr(),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 20),
        for (final style in SubmenuIconStyle.values) ...[
          Text(_styleLabel(style), style: theme.textTheme.titleSmall),
          const SizedBox(height: 10),
          _StyleRow(key: ValueKey('submenu-style-${style.name}'), style: style),
          const SizedBox(height: 24),
        ],
        Text(
          'componentSubmenuCardTitle'.tr(),
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 10),
        const _TaskCardShowcase(),
        const SizedBox(height: 24),
        Text(
          'componentSubmenuIconCatalogTitle'.tr(),
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        const _TaskIconCatalog(),
      ],
    );
  }

  String _styleLabel(SubmenuIconStyle style) => _submenuIconStyleLabel(style);
}

String _submenuIconStyleLabel(SubmenuIconStyle style) => switch (style) {
  SubmenuIconStyle.none => 'appearanceSubmenuIconNone'.tr(),
  SubmenuIconStyle.native => 'appearanceSubmenuIconNative'.tr(),
  SubmenuIconStyle.outline => 'appearanceSubmenuIconOutline'.tr(),
  SubmenuIconStyle.semiBold => 'appearanceSubmenuIconSemiBold'.tr(),
  SubmenuIconStyle.filled => 'appearanceSubmenuIconFilled'.tr(),
};

class _TaskIconCatalog extends StatefulWidget {
  const _TaskIconCatalog();

  @override
  State<_TaskIconCatalog> createState() => _TaskIconCatalogState();
}

class _TaskIconCatalogState extends State<_TaskIconCatalog> {
  SubmenuIconStyle _style = SubmenuIconStyle.native;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: [
          for (final style in SubmenuIconStyle.values)
            ChoiceChip(
              key: ValueKey('submenu-icon-catalog-style-${style.name}'),
              label: Text(_submenuIconStyleLabel(style)),
              selected: _style == style,
              onSelected: (_) => setState(() => _style = style),
            ),
        ].row(spacing: 8),
      ),
      10.0.gapVertical,
      GridView.builder(
        key: const ValueKey('submenu-icon-catalog'),
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: submenuTaskIconSpecs.length,
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 170,
          mainAxisExtent: 72,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
        ),
        itemBuilder: (context, index) {
          final spec = submenuTaskIconSpecs[index];
          final icon =
              _style == SubmenuIconStyle.none ||
                  _style == SubmenuIconStyle.native
              ? null
              : AppIcons.resolve(spec.icon, _style);
          final iconWidget = switch (_style) {
            SubmenuIconStyle.none => const SizedBox.shrink(),
            SubmenuIconStyle.native => Image.asset(
              'assets/icons/submenu/native/${spec.nativeAsset}',
              fit: BoxFit.contain,
            ),
            _ => Icon(icon, size: 20),
          };
          return [
                iconWidget.sizedBox(width: 36, height: 36),
                8.0.gapHorizontal,
                [
                      Text(
                        spec.id,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall,
                      ),
                      if (_style == SubmenuIconStyle.native &&
                          spec.nativeAsset != '${spec.id}.png')
                        Text(
                          'componentSubmenuIconReplacement'.tr(),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ]
                    .column(crossAxisAlignment: CrossAxisAlignment.start)
                    .expandedFlex(),
              ]
              .row()
              .paddingSymmetric(horizontal: 8)
              .container(
                key: ValueKey('submenu-icon-catalog-item-${spec.id}'),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                  borderRadius: BorderRadius.circular(10),
                ),
              );
        },
      ),
    ].column(crossAxisAlignment: CrossAxisAlignment.stretch);
  }
}

class _TaskCardShowcase extends StatefulWidget {
  const _TaskCardShowcase();

  @override
  State<_TaskCardShowcase> createState() => _TaskCardShowcaseState();
}

class _TaskCardShowcaseState extends State<_TaskCardShowcase> {
  static const _devices = [
    (
      'mumu',
      'componentSubmenuDeviceMuMu',
      '127.0.0.1:16384',
      'assets/icons/mumu-32.png',
    ),
    (
      'onmyoji',
      'componentSubmenuDeviceOnmyoji',
      '127.0.0.1:16384',
      'assets/icons/onmyoji-32.png',
    ),
    (
      'ldplayer',
      'componentSubmenuDeviceLdPlayer',
      '127.0.0.1:5555',
      'assets/icons/ldplayer.png',
    ),
    ('unset', 'componentSubmenuDeviceUnset', '', null),
  ];

  String _device = 'mumu';
  bool _online = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected = _devices.firstWhere((device) => device.$1 == _device);
    return [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: [
              for (final device in _devices)
                ChoiceChip(
                  key: ValueKey('submenu-device-${device.$1}'),
                  label: Text(device.$2.tr()),
                  selected: _device == device.$1,
                  onSelected: (_) => setState(() => _device = device.$1),
                ),
            ].row(spacing: 6),
          ),
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile.adaptive(
              key: const ValueKey('submenu-device-online'),
              contentPadding: EdgeInsets.zero,
              title: Text('componentSubmenuDeviceOnline'.tr()),
              value: _online,
              onChanged: (value) => setState(() => _online = value),
            ),
          ),
          [
            [
              if (selected.$4 case final path?)
                Image.asset(
                  path,
                  width: 28,
                  height: 28,
                  fit: BoxFit.cover,
                ).clipRRect(borderRadius: BorderRadius.circular(7))
              else
                const Icon(AppIcons.computer, size: 18).container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(7),
                  ),
                ),
              if (_online)
                const SizedBox(width: 6, height: 6)
                    .container(
                      key: const ValueKey('submenu-showcase-status-dot'),
                      decoration: const BoxDecoration(
                        color: Color(0xff34c759),
                        shape: BoxShape.circle,
                      ),
                    )
                    .positioned(top: 0, right: 0),
            ].stack(clipBehavior: Clip.none),
            const SizedBox(width: 8),
            [
              Text(selected.$2.tr(), style: theme.textTheme.bodyMedium),
              Text(selected.$3, style: theme.textTheme.bodySmall),
            ].column(crossAxisAlignment: CrossAxisAlignment.start),
            const Spacer(),
            Text(
              _online
                  ? 'taskDefinitionsOnline'.tr()
                  : 'taskDefinitionsOffline'.tr(),
              style: theme.textTheme.labelSmall,
            ),
          ].row().paddingSymmetric(horizontal: 12, vertical: 10),
          const Divider(height: 1),
          Material(
            type: MaterialType.transparency,
            child: TreeView(
              nodes: [
                TreeNodeData(
                  id: 'showcase-overview',
                  label: 'menuOverview'.tr(),
                  path: '/showcase/overview',
                  icon: AppIcons.panel,
                ),
                TreeNodeData(
                  id: 'showcase-group',
                  label: 'taskGroupDaily'.tr(),
                  icon: AppIcons.jobs,
                  children: [
                    TreeNodeData(
                      id: 'showcase-task',
                      label: 'taskRestart'.tr(),
                      path: '/showcase/task',
                      icon: AppIcons.play,
                    ),
                  ],
                ),
              ],
              selectedId: 'showcase-overview',
              expandedIds: const {'showcase-group'},
              iconStyle: SubmenuIconStyle.semiBold,
              onLeafTap: (_) {},
              onBranchTap: (_) {},
            ),
          ),
          [
                const Icon(AppIcons.search, size: 14),
                5.0.gapHorizontal,
                Text(
                  'taskDefinitionsSearchHint'.tr(),
                  maxLines: 1,
                ).expandedFlex(),
                for (final icon in const [
                  AppIcons.configure,
                  AppIcons.add,
                  AppIcons.newFolder,
                  AppIcons.more,
                ])
                  SizedBox.square(
                    dimension: 28,
                    child: IconButton(
                      tooltip: 'componentSubmenuPlaceholderButton'.tr(),
                      onPressed: () {},
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 28,
                        height: 28,
                      ),
                      icon: Icon(icon, size: 15),
                      style: IconButton.styleFrom(
                        backgroundColor: theme
                            .colorScheme
                            .surfaceContainerHighest
                            .withValues(alpha: 0.48),
                        foregroundColor: theme.colorScheme.onSurfaceVariant,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(7),
                        ),
                      ),
                    ),
                  ),
              ]
              .row(crossAxisAlignment: CrossAxisAlignment.center)
              .paddingOnly(left: 8, right: 8, top: 2, bottom: 4),
        ]
        .column(crossAxisAlignment: CrossAxisAlignment.stretch)
        .container(
          width: 220,
          decoration: BoxDecoration(
            color: OasxSurfaces.of(context).submenu.fill,
            border: Border.all(
              color: OasxSurfaces.of(context).submenu.hairline,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
        );
  }
}

class _StyleRow extends StatelessWidget {
  const _StyleRow({super.key, required this.style});

  final SubmenuIconStyle style;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: [
      _SampleCard(
        key: ValueKey('submenu-sample-${style.name}-basic'),
        title: 'componentSubmenuBasic'.tr(),
        child: _SubmenuSample(
          iconStyle: style,
          initialSelected: 'tools',
          nodes: [
            TreeNodeData(
              id: 'home',
              label: 'menuHome'.tr(),
              path: '/app/homeview',
              icon: AppIcons.home,
            ),
            TreeNodeData(
              id: 'tools',
              label: 'menuTools'.tr(),
              path: '/app/toolview',
              icon: AppIcons.tool,
              tail: 'componentSubmenuTailShort'.tr(),
            ),
          ],
        ),
      ),
      _SampleCard(
        key: ValueKey('submenu-sample-${style.name}-branch'),
        title: 'componentSubMenuBranch'.tr(),
        child: _SubmenuSample(
          iconStyle: style,
          initiallyExpanded: const {'components'},
          nodes: [
            TreeNodeData(
              id: 'components',
              label: 'menuComponents'.tr(),
              icon: AppIcons.panel,
              tail: 'componentSubmenuTailShort'.tr(),
              children: [
                TreeNodeData(
                  id: 'component_gallery_basics',
                  label: 'menuComponentBasics'.tr(),
                  path: '/app/componentbasicsview',
                  icon: AppIcons.plugin,
                ),
              ],
            ),
            TreeNodeData(
              id: 'tasks',
              label: 'menuTasks'.tr(),
              icon: AppIcons.jobs,
              children: [
                TreeNodeData(
                  id: 'restart',
                  label: 'taskRestart'.tr(),
                  path: '/restart',
                  icon: AppIcons.play,
                ),
              ],
            ),
          ],
        ),
      ),
      _SampleCard(
        key: ValueKey('submenu-sample-${style.name}-long'),
        title: 'componentSubmenuLong'.tr(),
        child: _SubmenuSample(
          iconStyle: style,
          nodes: [
            TreeNodeData(
              id: 'tail_visible',
              label: 'componentSubmenuTailLabel'.tr(),
              path: '/args',
              icon: AppIcons.plugin,
              tail: 'componentSubmenuTailShort'.tr(),
            ),
            TreeNodeData(
              id: 'long',
              label: 'componentSubmenuLongLabel'.tr(),
              path: '/long',
              icon: AppIcons.plugin,
              tail: 'componentSubmenuLongTail'.tr(),
            ),
          ],
        ),
      ),
      _SampleCard(
        key: ValueKey('submenu-sample-${style.name}-narrow'),
        title: 'componentSubmenuNarrow'.tr(),
        child: _SubmenuSample(
          iconStyle: style,
          showLeafDisclosure: true,
          initiallyExpanded: const {'narrow_components'},
          nodes: [
            TreeNodeData(
              id: 'narrow_components',
              label: 'menuComponents'.tr(),
              icon: AppIcons.panel,
              children: [
                TreeNodeData(
                  id: 'narrow_basics',
                  label: 'menuComponentBasics'.tr(),
                  path: '/app/componentbasicsview',
                  icon: AppIcons.plugin,
                ),
              ],
            ),
          ],
        ),
      ),
      _SampleCard(
        key: ValueKey('submenu-sample-${style.name}-disabled'),
        title: 'componentSubmenuDisabled'.tr(),
        child: _SubmenuSample(
          iconStyle: style,
          initialSelected: 'component_disabled_task',
          nodes: [
            TreeNodeData(
              id: 'component_enabled_task',
              label: 'componentSubmenuEnabledTask'.tr(),
              path: '/enabled',
              icon: AppIcons.play,
            ),
            TreeNodeData(
              id: 'component_disabled_task',
              label: 'componentSubmenuDisabledTask'.tr(),
              path: '/disabled',
              icon: AppIcons.play,
              disabled: true,
            ),
          ],
        ),
      ),
    ].row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12),
  );
}

class _SampleCard extends StatelessWidget {
  const _SampleCard({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ).padding(const EdgeInsets.fromLTRB(12, 8, 12, 4)),
          child.expandedFlex(),
        ]
        .column(crossAxisAlignment: CrossAxisAlignment.stretch)
        .decoratedBox(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: scheme.outlineVariant),
          ),
        )
        .sizedBox(width: 220, height: 140);
  }
}

class _SubmenuSample extends StatefulWidget {
  const _SubmenuSample({
    required this.nodes,
    required this.iconStyle,
    this.initiallyExpanded = const {},
    this.initialSelected,
    this.showLeafDisclosure = false,
  });

  final List<TreeNodeData> nodes;
  final SubmenuIconStyle iconStyle;
  final Set<String> initiallyExpanded;
  final String? initialSelected;
  final bool showLeafDisclosure;

  @override
  State<_SubmenuSample> createState() => _SubmenuSampleState();
}

class _SubmenuSampleState extends State<_SubmenuSample> {
  late final Set<String> _expanded = {...widget.initiallyExpanded};
  late String? _selected = widget.initialSelected;

  void _toggle(TreeNodeData node) {
    final id = node.id;
    if (id == null) return;
    setState(() {
      if (!_expanded.remove(id)) _expanded.add(id);
    });
  }

  void _select(TreeNodeData node) {
    final id = node.id;
    if (id == null) return;
    setState(() => _selected = id);
  }

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: TreeView(
      nodes: widget.nodes,
      selectedId: _selected,
      expandedIds: _expanded,
      iconStyle: widget.iconStyle,
      showLeafDisclosure: widget.showLeafDisclosure,
      onLeafTap: _select,
      onBranchTap: _toggle,
    ),
  );
}
