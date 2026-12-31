import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart'
    show TargetPlatform, debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/l10n/locale_provider.dart';
import 'package:oasx/logs/app_log.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/themes/appearance_preferences.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';
import 'package:oasx/ui/skeleton/gate/gate.dart';
import 'package:oasx/ui/skeleton/gate/gate_facts.dart';
import 'package:oasx/ui/skeleton/gate/gate_page.dart';
import 'package:oasx/ui/skeleton/router/app_router.dart';

import 'gate_test_support.dart';

void main() {
  const newUser = GateFacts(onboardingDone: false, hasCredentials: false);
  const loggedOut = GateFacts(onboardingDone: true, hasCredentials: false);
  const ready = GateFacts(onboardingDone: true, hasCredentials: true);
  late GateTestStore store;
  late GateTestRouter router;
  late GateTestLog log;
  setUp(() {
    store = GateTestStore();
    router = GateTestRouter();
    log = GateTestLog();
  });
  Future<void> setGlassMode(GlassRenderMode mode) => store.write(
    AppearancePreferences.themeMode,
    jsonEncode({'themeMode': 'system', 'glassRenderMode': mode.name}),
    domain: 'riverpod',
    destroyKey: AppearancePreferences.version,
  );
  Future<void> open(
    WidgetTester tester, {
    String path = '/',
    EntryScreen? entry,
    List<Override> overrides = const [],
    Future<void> Function()? loadMessages,
  }) async {
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData.fromView(tester.view)
            .copyWith(disableAnimations: true),
        child: ProviderScope(
          overrides: [
            structuredStoreProvider.overrideWithValue(store),
            appRouterProvider.overrideWithValue(router),
            appLogProvider.overrideWithValue(log),
            l10nReadyProvider.overrideWith((ref) async {
              await loadMessages?.call();
            }),
            ...overrides,
          ],
          child: GateTestApp(initialPath: path, initialScreen: entry),
        ),
      ),
    );
    addTearDown(router.dispose);
  }

  for (final (facts, path) in [
    (newUser, '/onboarding'),
    (loggedOut, '/login'),
    (ready, '/app/homeview'),
  ]) {
    testWidgets('事实就绪后进入 $path 且不保留启动壳', (tester) async {
      await open(
        tester,
        overrides: [gateFactsProvider.overrideWith((ref) async => facts)],
      );
      await tester.pumpAndSettle();
      expect(router.currentPath, path);
      expect(router.stack, hasLength(1));
      expect(find.byType(GateShell), findsNothing);
      expect(log.decisions.single.path, path);
    });
  }
  group('最高档位预热', () {
    testWidgets('Windows premium 在根门等待并提示编译', (tester) async {
      final previous = debugDefaultTargetPlatformOverride;
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = previous);
      await setGlassMode(GlassRenderMode.premium);
      final warm = Completer<void>();
      var calls = 0;
      await open(
        tester,
        overrides: [
          gateFactsProvider.overrideWith((ref) async => ready),
          glassShaderFilterSupportedProvider.overrideWithValue(true),
          gateGlassWarmUpProvider.overrideWithValue((_) {
            calls++;
            return warm.future;
          }),
        ],
      );
      await tester.pumpAndSettle();
      expect(router.currentPath, '/gate');
      expect(find.text('正在编译液态玻璃…'), findsOneWidget);
      expect(calls, 1);
      warm.complete();
      await tester.pumpAndSettle();
      expect(router.currentPath, '/app/homeview');
      expect(log.decisions.single.reason, 'home:ready');
    });
    testWidgets('standard 不预热', (tester) async {
      final previous = debugDefaultTargetPlatformOverride;
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = previous);
      await setGlassMode(GlassRenderMode.standard);
      var calls = 0;
      await open(
        tester,
        overrides: [
          gateFactsProvider.overrideWith((ref) async => ready),
          gateGlassWarmUpProvider.overrideWithValue((_) {
            calls++;
            return Future.value();
          }),
        ],
      );
      await tester.pumpAndSettle();
      expect(router.currentPath, '/app/homeview');
      expect(find.text('正在编译液态玻璃…'), findsNothing);
      expect(calls, 0);
    });
    testWidgets('非桌面 premium 不预热', (tester) async {
      final previous = debugDefaultTargetPlatformOverride;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = previous);
      await setGlassMode(GlassRenderMode.premium);
      var calls = 0;
      await open(
        tester,
        overrides: [
          gateFactsProvider.overrideWith((ref) async => ready),
          gateGlassWarmUpProvider.overrideWithValue((_) {
            calls++;
            return Future.value();
          }),
        ],
      );
      await tester.pumpAndSettle();
      expect(router.currentPath, '/app/homeview');
      expect(find.text('正在编译液态玻璃…'), findsNothing);
      expect(calls, 0);
    });
    testWidgets('预热失败仍导航', (tester) async {
      final previous = debugDefaultTargetPlatformOverride;
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = previous);
      await setGlassMode(GlassRenderMode.premium);
      await open(
        tester,
        overrides: [
          gateFactsProvider.overrideWith((ref) async => ready),
          glassShaderFilterSupportedProvider.overrideWithValue(true),
          gateGlassWarmUpProvider.overrideWithValue(
            (_) async => throw StateError('shader failed'),
          ),
        ],
      );
      await tester.pumpAndSettle();
      expect(router.currentPath, '/app/homeview');
      expect(log.decisions.single.reason, 'home:ready');
    });
  });
}
