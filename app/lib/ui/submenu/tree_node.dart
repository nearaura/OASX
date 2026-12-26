import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/themes/submenu_icon_style.dart';
import 'package:oasx/themes/surfaces.dart';
import 'package:oasx/ui/common/task_icons.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:oasx/ui/themes/interaction/pressable.dart';
import 'package:oasx/ui/themes/semantic_colors.dart';

class TreeNodeData {
  const TreeNodeData({
    this.id,
    required this.label,
    this.path,
    this.icon,
    this.assetPath,
    this.tail,
    this.children = const [],
    this.disabled = false,
    this.branch = false,
  });

  final String? id;
  final String label;
  final String? path;
  final IconData? icon;
  final String? assetPath;
  final String? tail;
  final List<TreeNodeData> children;
  final bool disabled;
  final bool branch;

  bool get isBranch => branch || children.isNotEmpty;
}

class TreeNode extends StatelessWidget {
  const TreeNode({
    super.key,
    required this.node,
    required this.selectedId,
    required this.expandedIds,
    required this.iconStyle,
    required this.onLeafTap,
    required this.onBranchTap,
    this.showLeafDisclosure = false,
    this.depth = 0,
  });

  final TreeNodeData node;
  final String? selectedId;
  final Set<String> expandedIds;
  final SubmenuIconStyle iconStyle;
  final ValueChanged<TreeNodeData> onLeafTap;
  final ValueChanged<TreeNodeData> onBranchTap;
  final bool showLeafDisclosure;
  final int depth;

  @override
  Widget build(BuildContext context) {
    final expanded = node.isBranch && expandedIds.contains(node.id);
    final selected = !node.isBranch && node.id != null && node.id == selectedId;
    final row = _TreeRow(
      node: node,
      selected: selected,
      expanded: expanded,
      showLeafDisclosure: showLeafDisclosure,
      depth: depth,
      iconStyle: iconStyle,
      onLeafTap: onLeafTap,
      onBranchTap: onBranchTap,
    );
    if (!expanded) return row;
    return [
      row,
      for (final child in node.children)
        TreeNode(
          key: ValueKey(child.id ?? child.path ?? child.label),
          node: child,
          selectedId: selectedId,
          expandedIds: expandedIds,
          iconStyle: iconStyle,
          onLeafTap: onLeafTap,
          onBranchTap: onBranchTap,
          showLeafDisclosure: showLeafDisclosure,
          depth: depth + 1,
        ),
    ].column(crossAxisAlignment: CrossAxisAlignment.stretch);
  }
}

class _TreeRow extends StatelessWidget {
  const _TreeRow({
    required this.node,
    required this.selected,
    required this.expanded,
    required this.showLeafDisclosure,
    required this.depth,
    required this.iconStyle,
    required this.onLeafTap,
    required this.onBranchTap,
  });

  final TreeNodeData node;
  final bool selected;
  final bool expanded;
  final bool showLeafDisclosure;
  final int depth;
  final SubmenuIconStyle iconStyle;
  final ValueChanged<TreeNodeData> onLeafTap;
  final ValueChanged<TreeNodeData> onBranchTap;

  @override
  Widget build(BuildContext context) {
    final icon = node.isBranch ? AppIcons.folder : node.icon;
    final assetPath =
        node.assetPath ?? (node.isBranch ? taskGroupNativeAsset() : null);
    final showIcon = iconStyle != SubmenuIconStyle.none;
    final isBranch = node.isBranch;
    final showLeafIndicator =
        showLeafDisclosure && !isBranch && node.path != null;
    final indicator = isBranch
        ? ExcludeSemantics(
            child: RotatedBox(
              key: ValueKey('submenu-indicator-${node.id}'),
              quarterTurns: expanded ? 2 : 0,
              child: const Icon(AppIcons.expand, size: 14),
            ),
          )
        : showLeafIndicator
        ? ExcludeSemantics(
            child: Icon(
              AppIcons.disclosure,
              key: ValueKey('submenu-indicator-${node.id}'),
              size: 14,
              color: OasxColors.of(context).textDisabled,
            ),
          )
        : null;
    final theme = Theme.of(context);
    final foregroundColor = node.disabled
        ? OasxColors.of(context).textDisabled
        : selected
        ? OasxSurfaces.of(context).accent
              .submenuSelectionColor(theme.brightness)
        : theme.colorScheme.onSurface;
    return Pressable(
      child: Semantics(
        selected: selected ? true : null,
        expanded: isBranch ? expanded : null,
        child: TextButton(
          key: ValueKey('submenu-row-${node.id}'),
          onPressed: () => isBranch ? onBranchTap(node) : onLeafTap(node),
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: const Size(0, 32),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            alignment: Alignment.centerLeft,
            foregroundColor: foregroundColor,
          ),
          child:
              [
                if (!showIcon)
                  const SizedBox.shrink()
                else if (icon == null)
                  const SizedBox(width: 18)
                else if (iconStyle == SubmenuIconStyle.native &&
                    assetPath != null)
                  Image.asset(
                    assetPath,
                    width: 18,
                    height: 18,
                    fit: BoxFit.contain,
                  )
                else
                  Icon(
                    AppIcons.resolve(
                      icon,
                      iconStyle == SubmenuIconStyle.native
                          ? SubmenuIconStyle.semiBold
                          : iconStyle,
                    ),
                    size: 18,
                  ),
                if (showIcon) 8.0.gapHorizontal,
                _LabelAndTail(
                  id: node.id,
                  label: node.label,
                  tail: node.tail,
                  selected: selected,
                  foregroundColor: foregroundColor,
                ).expandedFlex(),
                if (indicator != null) ...[4.0.gapHorizontal, indicator],
              ].row().padding(
                EdgeInsets.only(left: 8 + depth * 12, right: 4),
                key: ValueKey('submenu-content-${node.id}'),
              ),
        ),
      ),
    ).sizedBox(width: double.infinity, height: 32);
  }
}

class _LabelAndTail extends StatelessWidget {
  const _LabelAndTail({
    required this.id,
    required this.label,
    this.tail,
    required this.selected,
    required this.foregroundColor,
  });

  final String? id;
  final String label;
  final String? tail;
  final bool selected;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style;
    final labelColor = foregroundColor;
    final labelStyle = base.copyWith(
      fontSize: 14,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
      color: labelColor,
    );
    final tailStyle = labelStyle.copyWith(
      fontSize: 12,
      fontWeight: FontWeight.w400,
      color: labelColor.withValues(alpha: labelColor.a * 0.6),
    );
    final labelText = Text(
      label,
      key: ValueKey('submenu-label-$id'),
      style: labelStyle,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      softWrap: false,
    );
    final tailText = tail == null
        ? null
        : Text(
            tail!,
            key: ValueKey('submenu-tail-$id'),
            style: tailStyle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            softWrap: false,
            textAlign: TextAlign.right,
          );
    if (tailText == null) return labelText;
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final labelWidth = _measure(context, label, labelStyle);
        final tailWidth = _measure(context, tail!, tailStyle);
        if (labelWidth >= maxWidth) return labelText;
        if (labelWidth + 8 + tailWidth <= maxWidth) {
          return [labelText.expandedFlex(), 8.0.gapHorizontal, tailText].row();
        }
        return [labelText, 8.0.gapHorizontal, tailText.expandedFlex()].row();
      },
    );
  }

  double _measure(BuildContext context, String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
      locale: Localizations.maybeLocaleOf(context),
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }
}
