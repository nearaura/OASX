import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/logs/app_log.dart';
import 'package:oasx/ui/skeleton/gate/gate.dart';
import 'package:oasx/ui/skeleton/gate/gate_facts.dart';
import 'package:oasx/ui/skeleton/gate/l10n_gate.dart';
import 'package:oasx/ui/skeleton/gate/storage_gate.dart';
import 'package:oasx/ui/skeleton/router/app_router.dart';
import 'package:oasx/ui/skeleton/router/app_router.gr.dart';

DeepLink buildGateDeepLink(
  PlatformDeepLink link,
  AppRouter router,
  EntryScreen? initialScreen,
) {
  if (router.startupComplete) return link;
  final path = link.uri.path;
  final target =
      link.isValid &&
          path.isNotEmpty &&
          path != '/' &&
          path != GatePage.path &&
          path != '/storage-error'
      ? link.uri
      : null;
  return DeepLink.single(
    GateRoute(target: target, initialScreen: initialScreen),
  );
}

@RoutePage()
class GatePage extends ConsumerStatefulWidget {
  const GatePage({super.key, this.target, this.initialScreen});

  static const path = '/gate';

  final Uri? target;
  final EntryScreen? initialScreen;

  @override
  ConsumerState<GatePage> createState() => _GatePageState();
}

class _GatePageState extends ConsumerState<GatePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_run());
    });
  }

  Future<void> _run() async {
    GateFacts? facts;
    try {
      await runStorageStage(ref);
      if (!mounted) return;
      facts = await ref.read(gateFactsProvider.future);
      // 根门是启动错误出口，见 docs/openspec/changes/root-gate/design.md §5.4。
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
    final decision = decideAfterStorage(
      facts,
      target: widget.target,
      initialScreen: widget.initialScreen,
    );
    ref
        .read(appLogProvider)
        .record(
          AppEvent.startupDecided,
          path: Uri.parse(decision.path).path,
          reason: decision.reason,
        );
    if (facts == null) {
      await router.replaceAll([
        StorageErrorRoute(
          target: widget.target,
          initialScreen: widget.initialScreen,
        ),
      ]);
    } else {
      router.startupComplete = true;
      await router.replaceAll(router.buildPageRoutesStack(decision.path)!);
    }
  }

  @override
  Widget build(BuildContext context) => const GateShell();
}

class GateShell extends StatelessWidget {
  const GateShell({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: [
      Image.asset(
        'assets/images/Icon-app.png',
        width: 112,
        height: 112,
        excludeFromSemantics: true,
      ),
      const SizedBox(height: 20),
      Text('OASX', style: Theme.of(context).textTheme.headlineMedium),
    ].column(mainAxisSize: MainAxisSize.min).center(),
  );
}
