// Adapted from treemenu2 0.0.2. See docs/openspec/changes/navigator/design.md#本地树组件.
import 'package:flutter/widgets.dart';

import 'package:oasx/ui/common/navigator/tree_node.dart';

class TreeView extends StatelessWidget {
  const TreeView({
    super.key,
    required this.nodes,
    required this.onTap,
    this.selectedId,
  });

  final List<TreeNodeData> nodes;
  final ValueChanged<String> onTap;
  final String? selectedId;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Column(
      children: [
        for (final node in nodes)
          TreeNode(
            key: ValueKey(node.path ?? node.label),
            node: node,
            selectedId: selectedId,
            onTap: onTap,
          ),
      ],
    ),
  );
}
