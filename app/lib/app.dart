import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oas_platform/oas_platform.dart';
import 'package:oasx/logs/app_log.dart';
import 'package:oasx/platform/desktop/desktop_shell.dart';
import 'package:oasx/platform/desktop/window_chrome.dart';
import 'package:oasx/state/appearance_state.dart';
import 'package:oasx/state/common/modal_overlay_state.dart';
import 'package:oasx/state/community/star_prompt_state.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/state/notifications/notifications_state.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/state/tray/tray_blink.dart';
import 'package:oasx/state/tray/tray_state.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/ui/common/layout/window_layout.dart';
import 'package:oasx/ui/common/surfaces/theme_background.dart';
import 'package:oasx/ui/notifications/notice_host.dart';
import 'package:oasx/ui/skeleton/gate/gate.dart';
import 'package:oasx/ui/skeleton/gate/gate_page.dart';
import 'package:oasx/ui/skeleton/router/app_router.dart';
import 'package:oasx/ui/themes/app_theme.dart';
import 'package:oasx/ui/themes/legacy_theme.dart';
import 'package:oasx/ui/themes/motion.dart';
import 'package:oasx/ui/themes/page_transition_direction.dart';
import 'package:oasx/ui/themes/page_transitions.dart';
import 'package:oasx/ui/themes/theme_reveal.dart';

bool _isNarrowPageTransition(Size size) =>
    WindowLayout.forSize(size) == WindowLayout.narrow;

class OasxApp extends ConsumerStatefulWidget {
  const OasxApp({super.key, this.initialScreen});

  final EntryScreen? initialScreen;

  @override
  ConsumerState<OasxApp> createState() => _OasxAppState();
}

class _OasxAppState extends ConsumerState<OasxApp> with WidgetsBindingObserver {
  DesktopShell? _shell;
  bool _trayReady = false;
  final _blink = TrayBlink();
  final _pageTransitionDirections = PageTransitionDirections();
  final Set<Route<dynamic>> _modalOverlays = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final shell = DesktopShell.create(
      onClose: _onWindowClose,
      onForeground: (foreground) =>
          _syncNoticeVisibility(foreground: foreground),
      onIntent: _handleTrayAction,
      onTrayClick: _silenceTrayBlink,
      onError: _recordPlatformError,
      saveWindowBounds: _saveWindowBounds,
    );
    if (shell != null) {
      _shell = shell;
      unawaited(_initializeDesktop());
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_restoreWindowBounds());
      });
    }
    if (starPromptEnabled) {
      // 首次引导、登录页期间也要计时；提示本身挂在主骨架里。 见 docs/architecture.md
      ref.listenManual(starPromptProvider, (_, _) {});
    }
  }

  void _recordPlatformError(Object error) {
    ref.read(appLogProvider).record(AppEvent.platformError, error: error);
  }

  Future<void> _initializeDesktop() async {
    final shell = _shell;
    if (shell == null) return;
    try {
      await ref.read(traySettingsProvider.future);
      if (!mounted) return;
      await shell.start();
      if (!mounted) {
        await shell.dispose();
        return;
      }
      _trayReady = true;
      ref.read(traySettingsProvider.notifier).setAvailable(true);
      _syncTrayFromState();
    } on Object catch (error) {
      _trayReady = false;
      if (mounted && ref.read(traySettingsProvider).hasValue) {
        ref.read(traySettingsProvider.notifier).setAvailable(false);
      }
      _recordPlatformError(error);
      try {
        await shell.setPreventClose(false);
      } on Object catch (windowError) {
        _recordPlatformError(windowError);
      }
    }
  }

  void _handleTrayAction(TrayMenuAction action) {
    switch (action.id) {
      case 'show_window':
      case 'activate':
        unawaited(_showWindow());
      case 'open_notifications':
        unawaited(_openNotifications());
      case 'exit_app':
        unawaited(_exitApp());
    }
  }

  Future<void> _showWindow() async {
    try {
      await _shell?.show();
    } on Object catch (error) {
      _recordPlatformError(error);
    }
  }

  Future<void> _hideWindow() async {
    try {
      await _shell?.hide();
    } on Object catch (error) {
      _recordPlatformError(error);
    }
  }

  Future<void> _openNotifications() async {
    await _showWindow();
    if (mounted) {
      ref.read(navigationDriverProvider).openNotice('/app/notificationsview');
    }
  }

  Future<void> _syncTrayUnread(bool unread) async {
    try {
      await _shell?.setUnread(unread);
    } on Object catch (error) {
      _recordPlatformError(error);
    }
  }

  void _syncTrayFromState() {
    final settings = ref.read(traySettingsProvider).asData?.value;
    final count =
        ref.read(notificationsProvider).asData?.value.unreadCount ?? 0;
    unawaited(
      _syncTrayUnread(
        _blink.shouldBlink(
          enabled: settings?.unreadIndicator == true,
          unreadCount: count,
        ),
      ),
    );
  }

  // 用户点了托盘图标就停下这一轮闪烁；未读并不因此变成已读。 见 docs/architecture.md
  void _silenceTrayBlink() {
    _blink.silence(
      ref.read(notificationsProvider).asData?.value.unreadCount ?? 0,
    );
    unawaited(_syncTrayUnread(false));
  }

  void _onWindowClose() {
    final closeToTray =
        ref.read(traySettingsProvider).asData?.value.closeToTray == true;
    if (closeToTray && _trayReady) {
      unawaited(_hideWindow());
    } else {
      unawaited(_exitApp());
    }
  }

  void _syncNoticeVisibility({bool? foreground}) {
    final active = ref.read(navigationProvider).active;
    final isForeground =
        foreground ??
        (WidgetsBinding.instance.lifecycleState == null ||
            WidgetsBinding.instance.lifecycleState ==
                AppLifecycleState.resumed);
    final targetVisible = isForeground && !ref.read(modalOverlayProvider);
    ref
        .read(notificationsProvider.notifier)
        .setVisibility(
          foreground: isForeground,
          hostId: targetVisible ? active?.instanceId : null,
          sessionId: targetVisible ? active?.taskId : null,
        );
  }

  void _observeModalOverlay(Route<dynamic> route, bool opened) {
    if (opened) {
      _modalOverlays.add(route);
    } else {
      _modalOverlays.remove(route);
    }
    ref.read(modalOverlayProvider.notifier).update(_modalOverlays.isNotEmpty);
    _syncNoticeVisibility();
  }

  Future<void> _exitApp() async {
    try {
      await _shell?.exit();
    } on Object catch (error) {
      _recordPlatformError(error);
      await _shell?.setPreventClose(true);
      await _showWindow();
    }
  }

  Future<void> _restoreWindowBounds() async {
    final shell = _shell;
    if (shell == null) return;
    try {
      final store = await ref.read(storageReadyProvider.future);
      if (!mounted) return;
      await shell.restoreWindowBounds(store);
    } on Object catch (error) {
      _recordPlatformError(error);
    }
  }

  Future<void> _saveWindowBounds() async {
    final shell = _shell;
    if (shell == null) return;
    final store = await ref.read(storageReadyProvider.future);
    await shell.saveWindowState(store);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _syncNoticeVisibility(foreground: state == AppLifecycleState.resumed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_shell?.dispose());
    _pageTransitionDirections.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(navigationProvider, (_, next) {
      _syncNoticeVisibility();
    });
    ref.listen(notificationsProvider, (_, next) {
      _syncTrayFromState();
    });
    ref.listen(traySettingsProvider, (previous, next) {
      final before = previous?.asData?.value.unreadIndicator;
      final after = next.asData?.value.unreadIndicator;
      if (before != null && before != after) _blink.allow();
      _syncTrayFromState();
    });
    final router = ref.watch(navigationDriverProvider);
    final accent = ref.watch(accentProvider);
    final pack = ref.watch(activeThemePackProvider);
    final fonts = ref.watch(activeThemeFontsProvider);
    final mode = ref.watch(settingsProvider.select((s) => s.themeMode));
    final pageTransitionStyle = ref.watch(
      settingsProvider.select((s) => s.pageTransitionStyle),
    );
    final cardFillLight = ref.watch(
      appearanceProvider.select((s) => s.cardFillLight),
    );
    final cardFillDark = ref.watch(
      appearanceProvider.select((s) => s.cardFillDark),
    );
    final submenuFillLight = ref.watch(
      appearanceProvider.select((s) => s.submenuFillLight),
    );
    final submenuFillDark = ref.watch(
      appearanceProvider.select((s) => s.submenuFillDark),
    );
    final reduced = AppMotion.reduced(context);
    final light = buildLightTheme(
      accent: accent,
      themePack: pack,
      loadedFonts: fonts,
      instantPages: reduced,
      fluid: !reduced,
      pageTransitionStyle: pageTransitionStyle,
      pageTransitionDirections: _pageTransitionDirections,
      pageTransitionNarrowResolver: _isNarrowPageTransition,
      cardFill: cardFillLight,
      submenuFill: submenuFillLight,
    );
    final dark = buildDarkTheme(
      accent: accent,
      themePack: pack,
      loadedFonts: fonts,
      instantPages: reduced,
      fluid: !reduced,
      pageTransitionStyle: pageTransitionStyle,
      pageTransitionDirections: _pageTransitionDirections,
      pageTransitionNarrowResolver: _isNarrowPageTransition,
      cardFill: cardFillDark,
      submenuFill: submenuFillDark,
    );
    return MaterialApp.router(
      title: 'OASX',
      debugShowCheckedModeBanner: false,
      theme: light,
      darkTheme: dark,
      themeMode: mode,
      themeAnimationStyle: reduced || ThemeRevealHost.active
          ? const AnimationStyle(duration: Duration.zero)
          : const AnimationStyle(
              duration: AppMotion.standard,
              curve: AppMotion.std,
            ),
      builder: (context, child) => PageTransitionScope(
        directions: _pageTransitionDirections,
        child: DesktopWindowChromeScope(
          chrome: _shell?.windowChrome,
          child: Theme(
            data: legacyPageTheme(Theme.of(context)),
            child: AppMotionScope(
              fluid: !reduced,
              child: NoticeHost(
                onRoute: (route) async => router.openNotice(route.path),
                child: AppPageTransitionsTheme(
                  style: pageTransitionStyle,
                  directions: _pageTransitionDirections,
                  narrowResolver: _isNarrowPageTransition,
                  instant: reduced,
                  child: ThemeRevealHost(child: ThemeBackground(child: child!)),
                ),
              ),
            ),
          ),
        ),
      ),
      routerConfig: router.config(
        placeholder: (_) => const GateShell(),
        navigatorObservers: () => [
          _NoticeOverlayObserver(_observeModalOverlay),
        ],

        deepLinkBuilder: (link) =>
            buildGateDeepLink(link, router, widget.initialScreen),
      ),
    );
  }
}

class _NoticeOverlayObserver extends NavigatorObserver {
  _NoticeOverlayObserver(this.onOverlayChanged);

  final void Function(Route<dynamic> route, bool opened) onOverlayChanged;
  final Set<Route<dynamic>> _overlays = {};

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute<dynamic> && _overlays.add(route)) {
      onOverlayChanged(route, true);
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_overlays.remove(route)) onOverlayChanged(route, false);
  }
}
