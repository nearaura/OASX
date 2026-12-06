// Adapted from treemenu2 0.0.2. See docs/openspec/changes/navigator/design.md#本地树组件.
import 'package:flutter/material.dart';

class TreeNodeData {
  const TreeNodeData({
    this.id,
    required this.label,
    this.path,
    this.children = const [],
  });

  final String? id;
  final String label;
  final String? path;
  final List<TreeNodeData> children;
}

class TreeNode extends StatefulWidget {
  const TreeNode({
    super.key,
    required this.node,
    required this.selectedId,
    required this.onTap,
  });

  final TreeNodeData node;
  final String? selectedId;
  final ValueChanged<String> onTap;

  @override
  State<TreeNode> createState() => _TreeNodeState();
}

class _TreeNodeState extends State<TreeNode> {
  bool? _expanded;

  @override
  Widget build(BuildContext context) {
    final node = widget.node;
    final path = node.path;
    final selected = node.id != null && node.id == widget.selectedId;
    if (path != null) {
      return SizedBox(
        width: double.infinity,
        child: Semantics(
          selected: selected,
          child: TextButton(
            style: TextButton.styleFrom(
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.only(left: 20),
              backgroundColor: selected
                  ? Theme.of(context).colorScheme.secondaryContainer
                  : null,
            ),
            onPressed: () => widget.onTap(path),
            child: Text(node.label),
          ),
        ),
      );
    }

    final expanded =
        _expanded ??
        node.children.any((child) => child.id == widget.selectedId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextButton.icon(
          style: TextButton.styleFrom(alignment: Alignment.centerLeft),
          onPressed: () => setState(() => _expanded = !expanded),
          icon: Icon(expanded ? Icons.expand_more : Icons.chevron_right),
          label: Text(node.label),
        ),
        if (expanded)
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Column(
              children: [
                for (final child in node.children)
                  TreeNode(
                    key: ValueKey(child.path),
                    node: child,
                    selectedId: widget.selectedId,
                    onTap: widget.onTap,
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
