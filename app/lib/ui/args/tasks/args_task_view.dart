import 'dart:async';
import 'dart:convert';

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/args/args/args_operation_result.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/state/args/groups/args_group_state.dart';
import 'package:oasx/state/args/tasks/args_task_provider.dart';
import 'package:oasx/state/args/tasks/args_task_state.dart';
import 'package:oasx/ui/args/common/args_layout.dart';
import 'package:oasx/ui/args/common/args_timing.dart';
import 'package:oasx/ui/args/common/args_validation_message.dart';
import 'package:oasx/ui/args/groups/args_field_row.dart';
import 'package:oasx/ui/args/groups/args_group_card.dart';
import 'package:oasx/ui/args/groups/args_group_import_dialog.dart';
import 'package:oasx/ui/args/groups/args_group_outline.dart';
import 'package:oasx/ui/common/component/empty_view.dart';
import 'package:oasx/ui/common/feedback.dart';

class ArgsTaskView extends ConsumerStatefulWidget {
  const ArgsTaskView({
    super.key,
    required this.taskKey,
    required this.title,
    this.subtitle,
    this.leading = const [],
  });

  final ArgsTaskKey taskKey;
  final String title;
  final String? subtitle;
  final List<Widget> leading;

  @override
  ConsumerState<ArgsTaskView> createState() => _ArgsTaskViewState();
}

class _ArgsTaskViewState extends ConsumerState<ArgsTaskView> {
  final Map<ArgsFieldKey, Timer> _debounces = {};
  final Map<String, GlobalKey> _groupKeys = {};
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<String?> _activeGroup = ValueNotifier(null);
  String? _scrollTargetGroupId;
  int _selectionVersion = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onMainScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(argsTaskProvider(widget.taskKey).notifier).load());
    });
  }

  @override
  void didUpdateWidget(ArgsTaskView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.taskKey != widget.taskKey) {
      _activeGroup.value = null;
      _scrollTargetGroupId = null;
      _selectionVersion++;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(ref.read(argsTaskProvider(widget.taskKey).notifier).load());
      });
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onMainScroll);
    _scrollController.dispose();
    _activeGroup.dispose();
    _cancelDebounces();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(argsTaskProvider(widget.taskKey));
    ref.listen(argsTaskProvider(widget.taskKey), (_, _) {
      _scheduleActiveGroupSync();
    });
    final theme = Theme.of(context);
    final ready = state.phase == ArgsTaskPhase.ready && state.groups.isNotEmpty;
    final header = [
      Text(
        widget.title,
        style: theme.textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      if (widget.subtitle case final subtitle?)
        Text(subtitle, style: theme.textTheme.titleSmall),
    ].column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 6);
    final mainContent = SingleChildScrollView(
      key: const ValueKey('argsTaskMainList'),
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      child:
          [
                header,
                if (widget.leading.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  ...widget.leading,
                ],
                if (state.phase == ArgsTaskPhase.ready)
                  for (final group in state.groups)
                    _buildGroup(state, group).paddingOnly(top: 24)
                else
                  _stateView(state),
              ]
              .column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
              )
              .constrained(maxWidth: kArgsGroupCardMaxWidth)
              .align(alignment: Alignment.topCenter),
    );
    return _ArgsTaskLayout(
      mainContent: mainContent,
      onWidthChanged: _scheduleActiveGroupSync,
      outline: ready
          ? ValueListenableBuilder<String?>(
              valueListenable: _activeGroup,
              builder: (context, activeGroupId, _) => ArgsGroupOutline(
                groups: state.groups,
                activeGroupId: _resolveActiveGroupId(state, activeGroupId),
                onSelected: (group) => unawaited(_selectGroup(group)),
              ),
            )
          : null,
    );
  }

  String _resolveActiveGroupId(ArgsTaskState state, String? activeGroupId) {
    if (activeGroupId != null &&
        state.groups.any((group) => group.schema.id == activeGroupId)) {
      return activeGroupId;
    }
    return state.groups.first.schema.id;
  }

  Widget _stateView(ArgsTaskState state) {
    return switch (state.phase) {
      ArgsTaskPhase.loading => EmptyView(
        icon: Icons.hourglass_top_rounded,
        title: 'argsTaskLoading'.tr(),
        padding: const EdgeInsets.symmetric(vertical: 32),
      ),
      ArgsTaskPhase.error => EmptyView(
        icon: Icons.error_outline_rounded,
        title: 'argsTaskLoadError'.tr().replaceAll('{error}', '${state.error}'),
        actionLabel: 'commonRetry'.tr(),
        onAction: () => unawaited(
          ref.read(argsTaskProvider(widget.taskKey).notifier).load(),
        ),
        padding: const EdgeInsets.symmetric(vertical: 32),
      ),
      ArgsTaskPhase.empty => EmptyView(
        icon: Icons.inbox_outlined,
        title: 'argsTaskEmpty'.tr(),
        padding: const EdgeInsets.symmetric(vertical: 32),
      ),
      ArgsTaskPhase.ready => const SizedBox.shrink(),
    };
  }

  Widget _buildGroup(ArgsTaskState state, ArgsGroupState group) {
    final key = _groupKeys.putIfAbsent(group.schema.id, GlobalKey.new);
    final fields = [
      for (final field in group.schema.fields)
        if (state.isFieldVisible(field)) _buildField(state, field),
    ];
    final canTransfer = group.schema.fields.any(
      (field) => field.canTransferInGroup,
    );
    return ArgsGroupCard(
      key: key,
      group: group,
      onToggle: () {
        ref
            .read(argsTaskProvider(widget.taskKey).notifier)
            .setGroupCollapsed(group.schema.id, !group.collapsed);
        _scheduleActiveGroupSync();
      },
      onReset: () => unawaited(_resetGroup(group.schema)),
      onImport: canTransfer
          ? () => unawaited(_importGroup(group.schema))
          : null,
      onExport: canTransfer
          ? () => unawaited(_exportGroup(group.schema.id))
          : null,
      children: fields,
    );
  }

  Widget _buildField(ArgsTaskState state, ArgsFieldSchema field) {
    final fieldState = state.fieldState(field.key);
    if (fieldState == null) return const SizedBox.shrink();
    final error = fieldState.error;
    return ArgsFieldRow(
      key: ValueKey(field.key),
      field: field,
      value: field.type == 'Cron' ? fieldState.confirmed : fieldState.draft,
      onChanged: (value) => _onFieldChanged(field, value),
      onBlur: () => _onFieldBlur(field.key),
      enabled: true,
      error: error == null ? null : argsValidationErrorMessage(error),
      onReset: field.readOnly ? null : () => unawaited(_resetField(field.key)),
    );
  }

  void _onFieldChanged(ArgsFieldSchema field, Object? value) {
    final controller = ref.read(argsTaskProvider(widget.taskKey).notifier);
    controller.edit(field.key, value);
    _debounces.remove(field.key)?.cancel();
    if (_isTextual(field)) {
      _debounces[field.key] = Timer(
        kArgsTextDebounce,
        () => unawaited(_submit(field.key)),
      );
    } else {
      unawaited(_submit(field.key));
    }
  }

  void _onFieldBlur(ArgsFieldKey fieldKey) {
    _debounces.remove(fieldKey)?.cancel();
    unawaited(_submit(fieldKey));
  }

  Future<void> _submit(ArgsFieldKey fieldKey) async {
    final controller = ref.read(argsTaskProvider(widget.taskKey).notifier);
    final result = await controller.submitField(fieldKey);
    if (!mounted || result == null) return;
    if (result.ok) {
      showFeedback(context, 'argsSaveSuccess'.tr());
    } else if (result.outcome == ArgsOperationOutcome.failure) {
      showFeedback(context, 'argsSaveFailed'.tr());
    }
  }

  Future<void> _resetField(ArgsFieldKey fieldKey) async {
    _debounces.remove(fieldKey)?.cancel();
    final controller = ref.read(argsTaskProvider(widget.taskKey).notifier);
    await _runReset(() => controller.resetField(fieldKey));
  }

  Future<void> _resetGroup(ArgsGroupSchema group) async {
    for (final field in group.fields) {
      _debounces.remove(field.key)?.cancel();
    }
    final controller = ref.read(argsTaskProvider(widget.taskKey).notifier);
    final result = await controller.resetGroup(group.id);
    if (!mounted) return;
    showFeedback(
      context,
      result.ok
          ? 'argsGroupResetSuccess'.tr().replaceAll('{group}', group.title)
          : 'argsResetFailed'.tr(),
    );
  }

  Future<void> _importGroup(ArgsGroupSchema group) async {
    final controller = ref.read(argsTaskProvider(widget.taskKey).notifier);
    final imported = await showArgsGroupImportDialog(
      context: context,
      title: 'argsGroupImportTitle'.tr().replaceAll('{group}', group.title),
      onImport: (values) => controller.importGroup(group.id, values),
    );
    if (!mounted || imported != true) return;
    showFeedback(context, 'argsGroupImportSuccess'.tr());
  }

  Future<void> _exportGroup(String group) async {
    final controller = ref.read(argsTaskProvider(widget.taskKey).notifier);
    final text = const JsonEncoder.withIndent('  ')
        .convert(controller.exportGroup(group));
    try {
      await Clipboard.setData(ClipboardData(text: text));
    } on Exception {
      if (mounted) showFeedback(context, 'argsGroupCopyFailed'.tr());
      return;
    }
    if (mounted) showFeedback(context, 'argsGroupCopied'.tr());
  }

  Future<void> _runReset(Future<ArgsOperationResult> Function() action) async {
    final result = await action();
    if (!mounted) return;
    if (result.ok) {
      showFeedback(context, 'argsResetSuccess'.tr());
    } else {
      showFeedback(context, 'argsResetFailed'.tr());
    }
  }

  Future<void> _selectGroup(String groupId) async {
    final state = ref.read(argsTaskProvider(widget.taskKey));
    if (!state.groups.any((group) => group.schema.id == groupId)) return;
    final selection = ++_selectionVersion;
    _scrollTargetGroupId = groupId;
    _activeGroup.value = groupId;
    ref
        .read(argsTaskProvider(widget.taskKey).notifier)
        .setGroupCollapsed(groupId, false);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final groupContext = _groupKeys[groupId]?.currentContext;
    try {
      if (groupContext != null && groupContext.mounted) {
        await Scrollable.ensureVisible(
          groupContext,
          duration: const Duration(milliseconds: 300),
          alignment: 0.0,
        );
      }
    } finally {
      if (mounted && selection == _selectionVersion) {
        _scrollTargetGroupId = null;
      }
    }
  }

  void _onMainScroll() {
    _syncActiveGroupFromScroll();
  }

  void _syncActiveGroupFromScroll() {
    if (!mounted || _scrollTargetGroupId != null) return;
    final state = ref.read(argsTaskProvider(widget.taskKey));
    if (state.phase != ArgsTaskPhase.ready || state.groups.isEmpty) {
      _activeGroup.value = null;
      return;
    }
    final threshold = _scrollController.hasClients
        ? _scrollController.offset + 1.0
        : 0.0;
    String? candidate;
    for (final group in state.groups) {
      final groupContext = _groupKeys[group.schema.id]?.currentContext;
      final renderObject = groupContext?.findRenderObject();
      if (renderObject is! RenderBox || !renderObject.attached) continue;
      final viewport = RenderAbstractViewport.maybeOf(renderObject);
      if (viewport == null) continue;
      final top = viewport.getOffsetToReveal(renderObject, 0.0).offset;
      if (top <= threshold) candidate = group.schema.id;
    }
    if (_scrollController.hasClients &&
        _scrollController.position.maxScrollExtent > 0 &&
        _scrollController.position.extentAfter <= 1.0) {
      candidate = state.groups.last.schema.id;
    }
    final activeId = _activeGroup.value;
    final activeExists =
        activeId != null &&
        state.groups.any((group) => group.schema.id == activeId);
    final next =
        candidate ?? (activeExists ? activeId : state.groups.first.schema.id);
    _activeGroup.value = next;
  }

  void _scheduleActiveGroupSync() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncActiveGroupFromScroll();
    });
  }

  void _cancelDebounces() {
    for (final timer in _debounces.values) {
      timer.cancel();
    }
    _debounces.clear();
  }

  static bool _isTextual(ArgsFieldSchema field) {
    return switch ((field.type, field.input)) {
      ('Input', 'file' || 'path') => false,
      ('Input' || 'InputArea', _) => true,
      _ => false,
    };
  }
}

class _ArgsTaskLayout extends StatefulWidget {
  const _ArgsTaskLayout({
    required this.mainContent,
    required this.outline,
    required this.onWidthChanged,
  });

  final Widget mainContent;
  final Widget? outline;
  final VoidCallback onWidthChanged;

  @override
  State<_ArgsTaskLayout> createState() => _ArgsTaskLayoutState();
}

class _ArgsTaskLayoutState extends State<_ArgsTaskLayout> {
  double? _width;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (_width != width) {
      _width = width;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onWidthChanged();
      });
    }
    final outline = widget.outline;
    if (outline == null || width < kArgsGroupNavMinScreenWidth) {
      return widget.mainContent;
    }
    return [
      widget.mainContent.expandedFlex(),
      outline.sizedBox(width: kArgsGroupOutlineWidth),
    ].row(crossAxisAlignment: CrossAxisAlignment.stretch);
  }
}
