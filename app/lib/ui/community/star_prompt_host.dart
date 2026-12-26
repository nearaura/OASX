import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/notices/modal_gate.dart';
import 'package:oasx/state/common/modal_overlay_state.dart';
import 'package:oasx/state/community/star_prompt_state.dart';
import 'package:oasx/state/notifications/notifications_state.dart';
import 'package:oasx/ui/common/star_project_link.dart';
import 'package:oasx/ui/community/star_prompt_dialog.dart';

// 挂在主骨架里：安静条件连续保持 3 秒后，申请共享模态许可并弹出求 star 提示。出现时机、频率与模态互斥。 见 docs/design/star-prompt.md$1
class StarPromptHost extends ConsumerStatefulWidget {
  const StarPromptHost({required this.child, this.menuOpen = false, super.key});

  final Widget child;

  // 窄屏停在 `/menu`、`/menu/<分组>` 菜单页时为 true。 见 docs/design/star-prompt.md
  final bool menuOpen;

  @override
  ConsumerState<StarPromptHost> createState() => _StarPromptHostState();
}

class _StarPromptHostState extends ConsumerState<StarPromptHost>
    with WidgetsBindingObserver {
  final _owner = 'star-prompt-${UniqueKey()}';
  Timer? _settle;
  ModalGate? _modalGate;
  StarPromptRecord _record = const StarPromptRecord();
  bool _quiet = false;
  bool _showing = false;
  bool _waiting = false;
  bool _previewPending = false;
  int _seenPreview = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    FocusManager.instance.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    FocusManager.instance.removeListener(_onFocusChanged);
    _settle?.cancel();
    _modalGate?.cancel(_owner);
    super.dispose();
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final record = ref.watch(starPromptProvider);
    final preview = ref.watch(starPromptPreviewProvider);
    final banners =
        ref.watch(notificationsProvider).asData?.value.banners ??
        const <NoticeEntry>[];
    final overlay = ref.watch(modalOverlayProvider);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final focused = _textFieldFocused();
    final foreground =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    if (preview != _seenPreview) {
      _seenPreview = preview;
      _previewPending = true;
    }
    _record = record;
    _quiet =
        foreground &&
        !keyboard &&
        !focused &&
        !widget.menuOpen &&
        !overlay &&
        banners.isEmpty;
    _syncSettle();
    return widget.child;
  }

  bool _textFieldFocused() {
    final context = FocusManager.instance.primaryFocus?.context;
    if (context == null) return false;
    if (context.widget is EditableText) return true;
    var active = true;
    assert(() {
      active = context is Element && context.debugIsActive;
      return true;
    }());
    if (!active) return false;
    return context.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  void _syncSettle() {
    if (!_quiet || !_eligible || _showing) {
      _settle?.cancel();
      _settle = null;
      if (_waiting) _modalGate?.cancel(_owner);
      return;
    }
    if (_settle != null) return;
    _settle = Timer(StarPromptRules.settle, _onSettled);
  }

  bool get _eligible => _previewPending || _record.due;

  void _onSettled() {
    _settle = null;
    if (!mounted || _showing || !_quiet || !_eligible) return;
    unawaited(_show());
  }

  Future<void> _show() async {
    _showing = true;
    final gate = ref.read(modalGateProvider);
    _modalGate = gate;
    ModalPermit? permit;
    try {
      _waiting = true;
      permit = await gate.acquire(_owner);
      _waiting = false;
      if (!mounted || !_quiet) return;
      final preview = _previewPending;
      final record = ref.read(starPromptProvider);
      if (!preview && !record.due) return;
      _previewPending = false;
      final choice = await showStarPrompt(
        context,
        hours: record.used.inHours,
        ask: record.shows,
        onShown: preview
            ? () {}
            : () => ref.read(starPromptProvider.notifier).shown(),
      );
      if (!mounted) return;
      switch (choice) {
        case StarPromptChoice.star:
          await openStarProject(ref, context, finish: !preview);
        case StarPromptChoice.done:
          if (preview) break;
          await ref.read(starPromptProvider.notifier).finish();
        case StarPromptChoice.later:
        case null:
          break;
      }
    } on ModalCancelled {
      // 等待期间条件失效或被销毁：退出，由 finally 收尾。 见 docs/design/star-prompt.md
    } finally {
      _waiting = false;
      if (permit != null) gate.release(permit);
      _showing = false;
      if (mounted) setState(() {});
    }
  }
}
