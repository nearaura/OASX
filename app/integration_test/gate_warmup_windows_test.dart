// Windows 根门最高档位预热需要真实 Impeller 引擎；运行方式见文档。 见 docs/testing/windows-startup.md
import 'dart:io' show Platform;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/l10n/locale_provider.dart';
import 'package:oasx/logs/app_log.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/themes/appearance_preferences.dart';
import 'package:oasx/ui/skeleton/gate/gate.dart';
import 'package:oasx/ui/skeleton/gate/gate_facts.dart';
import 'package:oasx/ui/skeleton/gate/gate_page.dart';
import 'package:oasx/ui/skeleton/router/app_router.dart';
import 'package:oasx/ui/skeleton/router/app_router.gr.dart';
import 'package:oasx/ui/themes/app_theme.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('premium 预热在 /gate 等待首帧后再进入目标', (tester) async {
    expect(Platform.isWindows, isTrue, reason: '该用例只能在 Windows 上运行');
    final router = _GateWarmUpRouter();
    addTearDown(router.dispose);
    final log = _GateWarmUpLog();
    final store = _GateWarmUpStore();
    final stopwatch = Stopwatch()..start();

    final config = router.config(
      placeholder: (_) => const GateShell(),
      rebuildStackOnDeepLink: true,
      deepLinkBuilder: (link) => buildGateDeepLink(link, router, null),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appRouterProvider.overrideWithValue(router),
          storageReadyProvider.overrideWith((ref) async => store),
          gateFactsProvider.overrideWith(
            (ref) async =>
                const GateFacts(onboardingDone: true, hasCredentials: false),
          ),
          l10nReadyProvider.overrideWith((ref) async {}),
          appLogProvider.overrideWithValue(log),
        ],
        child: LiquidGlassWidgets.wrap(
          brightnessResolver: Theme.maybeBrightnessOf,
          child: MaterialApp.router(
            theme: buildLightTheme(),
            routerDelegate: config.routerDelegate,
            routeInformationParser: config.routeInformationParser,
            routeInformationProvider: PlatformRouteInformationProvider(
              initialRouteInformation: RouteInformation(
                uri: Uri.parse(GatePage.path),
              ),
            ),
          ),
        ),
      ),
    );

    final deadline = DateTime.now().add(const Duration(seconds: 120));
    while (router.currentPath != '/login' &&
        DateTime.now().isBefore(deadline)) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final elapsed = stopwatch.elapsed;

    // ignore: avoid_print
    print(
      'gate premium warmup: path=${router.currentPath} '
      'elapsed=${elapsed.inMilliseconds}ms '
      'events=${log.events.map((e) => '${e.$1.name}:${e.$2 ?? ''}').join(',')}',
    );

    expect(router.currentPath, '/login');
    expect(
      log.events.where((e) => e.$1 == AppEvent.glassWarmUpStarted),
      isNotEmpty,
    );
    final finished = log.events
        .where((e) => e.$1 == AppEvent.glassWarmUpFinished)
        .toList();
    expect(finished, isNotEmpty);
    expect(finished.single.$2, matches(RegExp(r'^\d+ms$')));
    expect(elapsed, greaterThan(const Duration(milliseconds: 500)));
  });
}

class _GateWarmUpRouter extends AppRouter {
  @override
  List<AutoRoute> get routes => [
    AutoRoute(path: GatePage.path, page: GateRoute.page),
    AutoRoute(
      path: '/login',
      page: PageInfo(
        '/login',
        builder: (_) => const Scaffold(body: Text('login')),
      ),
    ),
  ];
}

class _GateWarmUpLog extends AppLog {
  final events = <(AppEvent, String?)>[];

  @override
  void record(
    AppEvent event, {
    Object? error,
    StackTrace? stack,
    String? path,
    String? reason,
  }) {
    events.add((event, reason));
  }
}

class _GateWarmUpStore implements StructuredStore {
  @override
  Future<KvRecord?> read(String key) async {
    if (key != AppearancePreferences.themeMode) return null;
    return KvRecord(
      key: key,
      valueJson: '{"themeMode":"system","glassRenderMode":"premium"}',
      domain: 'riverpod',
      destroyKey: AppearancePreferences.version,
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<void> write(
    String key,
    String valueJson, {
    required String domain,
    String? destroyKey,
    DateTime? expireAt,
  }) async {}

  @override
  Future<void> delete(String key) async {}

  @override
  Future<List<KvRecord>> readDomain(String domain) async => const [];

  @override
  Stream<List<KvRecord>> watchDomain(String domain) => Stream.value(const []);

  @override
  Future<int> schemaVersion() async => 1;

  @override
  Future<void> migrate(int toVersion) async {}

  @override
  Future<({int used, int? quota})> usage() async => (used: 0, quota: null);

  @override
  Future<Map<String, Object?>> snapshot() async => const {};

  @override
  Future<void> restore(Map<String, Object?> snapshot) async {}

  @override
  Future<void> deleteExpired() async {}
}
