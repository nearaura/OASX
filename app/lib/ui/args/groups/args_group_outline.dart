import 'dart:async';

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/args/groups/args_group_state.dart';

class ArgsGroupOutline extends StatefulWidget {
  const ArgsGroupOutline({
    super.key,
    required this.groups,
    required this.activeGroupId,
    required this.onSelected,
  });

  final List<ArgsGroupState> groups;
  final String? activeGroupId;
  final ValueChanged<String> onSelected;

  @override
  State<ArgsGroupOutline> createState() => _ArgsGroupOutlineState();
}

class _ArgsGroupOutlineState extends State<ArgsGroupOutline> {
  final Map<String, GlobalKey> _itemKeys = {};
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scheduleEnsureActiveVisible();
  }

  @override
  void didUpdateWidget(covariant ArgsGroupOutline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeGroupId != widget.activeGroupId) {
      _scheduleEnsureActiveVisible();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return [
          Text(
            'argsGroupOutlineCount'.tr().replaceAll(
              '{count}',
              '${widget.groups.length}',
            ),
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ).paddingOnly(left: 16, top: 16, right: 16, bottom: 8),
          SingleChildScrollView(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(8, 0, 16, 32),
            child:
                [for (final group in widget.groups) _buildItem(context, group)]
                    .column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                    ),
          ).expandedFlex(),
        ]
        .column(crossAxisAlignment: CrossAxisAlignment.stretch)
        .decoratedBox(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
          ),
        );
  }

  Widget _buildItem(BuildContext context, ArgsGroupState group) {
    final theme = Theme.of(context);
    final groupId = group.schema.id;
    final active = groupId == widget.activeGroupId;
    final itemKey = _itemKeys.putIfAbsent(groupId, GlobalKey.new);
    final item =
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => widget.onSelected(groupId),
          child: Text(
            group.schema.title,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: active
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurface,
              fontWeight: active ? FontWeight.w600 : null,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ).paddingSymmetric(horizontal: 8, vertical: 7),
        ).decoratedBox(
          key: itemKey,
          decoration: BoxDecoration(
            color: active
                ? theme.colorScheme.primaryContainer.withValues(alpha: 0.55)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
        );
    return KeyedSubtree(
      key: ValueKey('argsGroupOutline:$groupId'),
      child: KeyedSubtree(
        key: active ? ValueKey('argsGroupOutlineActive:$groupId') : null,
        child: item,
      ),
    ).paddingOnly(bottom: 2);
  }

  void _scheduleEnsureActiveVisible() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _ensureActiveVisible();
    });
  }

  void _ensureActiveVisible() {
    final groupId = widget.activeGroupId;
    if (groupId == null || !_scrollController.hasClients) return;
    final itemContext = _itemKeys[groupId]?.currentContext;
    if (itemContext == null) return;
    final renderObject = itemContext.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.attached) return;
    final viewport = RenderAbstractViewport.maybeOf(renderObject);
    if (viewport == null) return;
    final itemTop = viewport.getOffsetToReveal(renderObject, 0.0).offset;
    final viewportTop = _scrollController.offset;
    final viewportBottom =
        viewportTop + _scrollController.position.viewportDimension;
    if (itemTop >= viewportTop &&
        itemTop + renderObject.size.height <= viewportBottom) {
      return;
    }
    unawaited(
      Scrollable.ensureVisible(
        itemContext,
        duration: const Duration(milliseconds: 200),
        alignment: 0.35,
      ),
    );
  }
}
