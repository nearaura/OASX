import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/logs/app_log.dart';
import 'package:oasx/notices/modal_gate.dart';
import 'package:oasx/state/common/modal_overlay_state.dart';
import 'package:oasx/state/notifications/notifications_state.dart';
import 'package:oasx/state/update/app_update_state.dart';
import 'package:oasx/ui/update/app_update_sheet.dart';

// Checks once after startup and on resume, then shows the shared sheet only when the page is quiet. 见 docs/release.md
class AppUpdateHost extends ConsumerStatefulWidget {
  const AppUpdateHost({required this.child, this.menuOpen = false, super.key});

  final Widget child;
  final bool menuOpen;

  @override
  ConsumerState<AppUpdateHost> createState() => _AppUpdateHostState();
}

class _AppUpdateHostState extends ConsumerState<AppUpdateHost>
    with WidgetsBindingObserver {
  final _owner = 'app-update-${UniqueKey()}';
  Timer? _settle;
  ModalGate? _modalGate;
  bool _quiet = false;
  bool _checking = false;
  bool _showing = false;
  bool _waiting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    FocusManager.instance.addListener(_onFocusChanged);
    _scheduleCheck(const Duration(seconds: 2));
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
    if (state == AppLifecycleState.resumed) {
      unawaited(_onResume());
    } else {
      _settle?.cancel();
      _settle = null;
    }
  }

  Future<void> _onResume() async {
    try {
      await ref.read(appUpdateProvider.future);
      if (!mounted) return;
      await ref.read(appUpdateProvider.notifier).resumeFromBackground();
    } on Object catch (error) {
      if (mounted) {
        ref.read(appLogProvider).record(AppEvent.platformError, error: error);
      }
    }
    if (!mounted) return;
    _scheduleCheck(const Duration(seconds: 1));
  }

  void _scheduleCheck(Duration delay) {
    _settle?.cancel();
    _settle = Timer(delay, () => unawaited(_runAutoCheck()));
  }

  bool get _foreground =>
      WidgetsBinding.instance.lifecycleState == null ||
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  @override
  Widget build(BuildContext context) {
    final banners =
        ref.watch(notificationsProvider).asData?.value.banners ??
        const <NoticeEntry>[];
    final overlay = ref.watch(modalOverlayProvider);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final focused = _textFieldFocused();
    _quiet =
        _foreground &&
        !keyboard &&
        !focused &&
        !widget.menuOpen &&
        !overlay &&
        banners.isEmpty;
    if (_waiting && !_quiet) {
      _modalGate?.cancel(_owner);
    }
    return widget.child;
  }

  bool _textFieldFocused() {
    final context = FocusManager.instance.primaryFocus?.context;
    if (context == null || !context.mounted) return false;
    if (context.widget is EditableText) return true;
    var active = true;
    assert(() {
      active = context is Element && context.debugIsActive;
      return true;
    }());
    if (!active) return false;
    return context.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  Future<void> _runAutoCheck() async {
    _settle = null;
    if (!mounted || _checking || _showing || !_foreground) return;
    _checking = true;
    try {
      await ref.read(appUpdateProvider.future);
      if (!mounted) return;
      final available = await ref
          .read(appUpdateProvider.notifier)
          .maybeAutoCheck();
      if (!mounted || !available || !_quiet) return;
      await _showPanel();
    } on Object catch (error) {
      if (mounted) {
        ref.read(appLogProvider).record(AppEvent.platformError, error: error);
      }
    } finally {
      _checking = false;
    }
  }

  Future<void> _showPanel() async {
    if (_showing || !_quiet || !_foreground) return;
    _showing = true;
    final gate = ref.read(modalGateProvider);
    _modalGate = gate;
    ModalPermit? permit;
    try {
      _waiting = true;
      permit = await gate.acquire(_owner);
      _waiting = false;
      if (!mounted || !_quiet) return;
      await showAppUpdateSheet(context);
    } on ModalCancelled {
      // The page stopped being quiet while waiting for the other modal. 见 docs/release.md
    } finally {
      _waiting = false;
      if (permit != null) gate.release(permit);
      _showing = false;
    }
  }
}
