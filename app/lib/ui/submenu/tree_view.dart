import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/themes/submenu_icon_style.dart';
import 'package:oasx/ui/common/component/sidebar_reveal.dart';
import 'package:oasx/ui/submenu/tree_node.dart';

class TreeView extends StatelessWidget {
  const TreeView({
    super.key,
    required this.nodes,
    required this.selectedId,
    required this.expandedIds,
    required this.iconStyle,
    required this.onLeafTap,
    required this.onBranchTap,
    this.showLeafDisclosure = false,
    this.revealOffset = 0,
  });

  final List<TreeNodeData> nodes;
  final String? selectedId;
  final Set<String> expandedIds;
  final SubmenuIconStyle iconStyle;
  final ValueChanged<TreeNodeData> onLeafTap;
  final ValueChanged<TreeNodeData> onBranchTap;
  final bool showLeafDisclosure;
  final int revealOffset;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Material(
      type: MaterialType.transparency,
      child: [
        for (final (index, node) in nodes.indexed)
          MenuRevealGroup(
            index: revealOffset + index,
            child: TreeNode(
              key: ValueKey(node.id ?? node.path ?? node.label),
              node: node,
              selectedId: selectedId,
              expandedIds: expandedIds,
              iconStyle: iconStyle,
              onLeafTap: onLeafTap,
              onBranchTap: onBranchTap,
              showLeafDisclosure: showLeafDisclosure,
            ),
          ),
      ].column(crossAxisAlignment: CrossAxisAlignment.stretch),
    ),
  );
}
