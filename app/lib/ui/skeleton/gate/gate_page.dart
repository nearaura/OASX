import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart'
    show GlassQuality;
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/logs/app_log.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/state/notifications/notifications_state.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';
import 'package:oasx/ui/skeleton/gate/gate.dart';
import 'package:oasx/ui/skeleton/gate/gate_facts.dart';
import 'package:oasx/ui/skeleton/gate/l10n_gate.dart';
import 'package:oasx/ui/skeleton/gate/storage_gate.dart';
import 'package:oasx/ui/skeleton/layout/appbar/menu_logo_button.dart';
import 'package:oasx/ui/skeleton/router/app_router.dart';
import 'package:oasx/ui/themes/theme_style.dart';

typedef GlassWarmUp = Future<void> Function(GlobalKey boundaryKey);

// 根门的 premium 预热：先让提示卡上屏，再加载着色器并用 toImage 逼出首帧。 见 docs/openspec/changes/root-gate/design.md$3.1
final gateGlassWarmUpProvider = Provider<GlassWarmUp>(
  (ref) => _warmUpPremiumGlass,
);

Future<void> _warmUpPremiumGlass(GlobalKey boundaryKey) async {
  await warmUpPremiumLiquidGlass();
  await WidgetsBinding.instance.endOfFrame;
  // 给 shader 程序一个上屏机会，避免 toImage 抓到 fallback 就提前返回。 见 docs/openspec/changes/root-gate/design.md$3.1
  await Future<void>.delayed(const Duration(milliseconds: 200));
  final boundary = boundaryKey.currentContext?.findRenderObject();
  if (boundary is! RenderRepaintBoundary) return;
  final image = await boundary.toImage(pixelRatio: 1);
  image.dispose();
}

@RoutePage()
class GatePage extends ConsumerStatefulWidget {
  const GatePage({super.key});

  static const path = '/gate';

  @override
  ConsumerState<GatePage> createState() => _GatePageState();
}

class _GatePageState extends ConsumerState<GatePage> {
  static const _warmUpTimeout = Duration(seconds: 90);

  final _glassBoundaryKey = GlobalKey();
  bool _warmingGlass = false;
  GlassRenderMode? _glassMode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(precacheImage(MenuLogoButton.imageProvider, context));
      unawaited(_run());
    });
  }

  Future<void> _run() async {
    GateFacts? facts;
    try {
      await runStorageStage(ref);
      if (!mounted) return;
      facts = await ref.read(gateFactsProvider.future);
      if (facts != null) _glassMode = await _readGlassMode();
      // 根门是启动错误出口。 见 docs/openspec/changes/root-gate/design.md$5.4
      // ignore: avoid_catching_errors
    } on Object catch (error, stack) {
      if (!mounted) return;
      ref
          .read(appLogProvider)
          .record(AppEvent.startupFailed, error: error, stack: stack);
    }
    if (!mounted) return;
    if (facts != null) await runL10nStage(ref);
    if (!mounted) return;
    final router = ref.read(appRouterProvider);
    if (!identical(router.current, context.routeData)) return;
    final defaultEntry = decideAfterStorage(
      facts,
      initialScreen: router.startupScreen,
    );
    final navigation = ref.read(navigationProvider.notifier);
    if (facts == null) {
      _recordDecision(defaultEntry.path, defaultEntry.reason);
      navigation.open(defaultEntry.path, animate: false);
      return;
    }
    await _warmUpGlass();
    if (!mounted) return;
    final notice = !defaultEntry.path.startsWith('/app/')
        ? null
        : await ref
              .read(notificationsProvider.future)
              .then<String?>(
                (state) => state.pendingRoute?.path,
                onError: (Object _) => null,
              );
    if (!mounted) return;
    final decision = decideAfterStorage(
      facts,
      target: router.startupTarget,
      initialScreen: router.startupScreen,
    );
    final destination = router.startupDestination(
      decision.path,
      defaultEntry.path,
      notice,
    );
    _recordDecision(
      destination,
      destination == decision.path ? decision.reason : 'notice',
    );
    navigation.open(destination, animate: false);
  }

  void _recordDecision(String path, String reason) {
    ref
        .read(appLogProvider)
        .record(
          AppEvent.startupDecided,
          path: Uri.parse(path).path,
          reason: reason,
        );
  }

  // 设置恢复异步，直接读同一份记录；读取失败只影响档位，不改变启动结果。 见 docs/openspec/changes/root-gate/design.md$3.1
  Future<GlassRenderMode?> _readGlassMode() async {
    try {
      return await readPersistedGlassRenderMode(ref);
      // ignore: avoid_catching_errors
    } on Object catch (error, stack) {
      ref
          .read(appLogProvider)
          .record(AppEvent.appearanceReadFailed, error: error, stack: stack);
      return null;
    }
  }

  bool get _needsGlassWarmUp {
    if (kIsWeb || !ref.read(glassShaderFilterSupportedProvider)) return false;
    final platform = defaultTargetPlatform;
    if (platform != TargetPlatform.windows &&
        platform != TargetPlatform.linux) {
      return false;
    }
    return _glassMode == GlassRenderMode.premium;
  }

  Future<void> _warmUpGlass() async {
    if (!_needsGlassWarmUp) return;
    final log = ref.read(appLogProvider);
    final watch = Stopwatch()..start();
    log.record(AppEvent.glassWarmUpStarted);
    setState(() => _warmingGlass = true);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    try {
      await ref
          .read(gateGlassWarmUpProvider)(_glassBoundaryKey)
          .timeout(_warmUpTimeout);
      log.record(
        AppEvent.glassWarmUpFinished,
        reason: '${watch.elapsedMilliseconds}ms',
      );
    } on TimeoutException {
      log.record(AppEvent.glassWarmUpFinished, reason: 'timeout');
      // ignore: avoid_catching_errors
    } on Object catch (error, stack) {
      log.record(AppEvent.glassWarmUpFinished, error: error, stack: stack);
    } finally {
      watch.stop();
    }
  }

  @override
  Widget build(BuildContext context) => [
    const GateShell(),
    if (_warmingGlass)
      RepaintBoundary(
        key: _glassBoundaryKey,
        child: const _GlassWarmUpNotice(),
      ).positioned(right: 16, bottom: 16),
  ].stack(fit: StackFit.expand);
}

class _GlassWarmUpNotice extends StatelessWidget {
  const _GlassWarmUpNotice();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = OasxThemeStyle.of(context).cardRadius;
    final content =
        [
              Icon(
                Icons.auto_awesome,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              [
                    Text(
                      'glassWarmUpTitle'.tr(),
                      style: theme.textTheme.labelLarge,
                    ),
                    Text(
                      'glassWarmUpBody'.tr(),
                      style: theme.textTheme.bodySmall,
                    ),
                  ]
                  .column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    spacing: 2,
                  )
                  .constrained(maxWidth: 240),
            ]
            .row(mainAxisSize: MainAxisSize.min, spacing: 10)
            .paddingSymmetric(horizontal: 16, vertical: 12);
    if (!ImageFilter.isShaderFilterSupported) {
      return content.decoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(radius),
        ),
      );
    }
    return LiquidSurface.overlay(
      radius: radius,
      quality: GlassQuality.premium,
      child: content,
    );
  }
}

class GateShell extends StatelessWidget {
  const GateShell({super.key});

  static const _imageScale = 0.3;
  static const _minImageSize = 120.0;
  static const _maxImageSize = 360.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shortest = MediaQuery.sizeOf(context).shortestSide;
    final imageSize = (shortest * _imageScale)
        .clamp(_minImageSize, _maxImageSize)
        .toDouble();
    return Scaffold(
      body: [
        Image.asset(
          'assets/images/hero-shiranui-chibi.png',
          width: imageSize,
          height: imageSize,
          cacheWidth: (imageSize * MediaQuery.devicePixelRatioOf(context))
              .round(),
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
        ),
        SizedBox(height: imageSize * 0.14),
        Text('OASX', style: theme.textTheme.displayLarge),
      ].column(mainAxisSize: MainAxisSize.min).center(),
    );
  }
}
