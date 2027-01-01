import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/l10n/locale_provider.dart';
import 'package:oasx/logs/app_log.dart';
import 'package:oasx/state/onboarding_state.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/ui/skeleton/gate/gate.dart';
import 'package:oasx/ui/skeleton/gate/gate_facts.dart';
import 'package:oasx/ui/skeleton/gate/gate_page.dart';
import 'package:oasx/ui/skeleton/layout/appbar/menu_logo_button.dart';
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

  testWidgets('冷启动深链先显示壳，等待存储和文案，保留完整 URI', (tester) async {
    final storage = Completer<StructuredStore>();
    final messages = Completer<void>();
    var l10nStarted = false;
    await open(
      tester,
      path: '/app/instances/X/overview?tab=log#latest',
      loadMessages: () {
        l10nStarted = true;
        return messages.future;
      },
      overrides: [
        storageReadyProvider.overrideWith((ref) => storage.future),
        gateFactsProvider.overrideWith((ref) async => ready),
      ],
    );
    await tester.pump();
    expect(find.byType(GateShell), findsOneWidget);
    expect(find.text('OASX'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(l10nStarted, isFalse);
    final logoStatus = await MenuLogoButton.imageProvider.obtainCacheStatus(
      configuration: createLocalImageConfiguration(
        tester.element(find.byType(GatePage)),
      ),
    );
    expect(logoStatus?.tracked, isTrue);
    storage.complete(store);
    await tester.pumpAndSettle();
    expect(l10nStarted, isTrue);
    expect(router.currentPath, '/gate');
    messages.complete();
    await tester.pumpAndSettle();
    expect(
      router.urlState.uri.toString(),
      '/app/instances/X/overview?tab=log#latest',
    );
    expect(log.decisions.single.reason, 'link:/app/instances/X/overview');
  });

  testWidgets('显式预览入口也等待文案初始化', (tester) async {
    final messages = Completer<void>();
    await open(
      tester,
      entry: EntryScreen.login,
      loadMessages: () => messages.future,
      overrides: [gateFactsProvider.overrideWith((ref) async => newUser)],
    );
    await tester.pumpAndSettle();
    expect(router.currentPath, '/gate');
    messages.complete();
    await tester.pumpAndSettle();
    expect(router.currentPath, '/login');
  });

  testWidgets('事实读取失败后可重试，原始深链与参数保留', (tester) async {
    store.failReads = true;
    await open(tester, path: '/app/instances/X/overview?tab=log#latest');
    await tester.pumpAndSettle();
    expect(router.currentPath, '/storage-error');
    expect(router.startupComplete, isFalse);
    store.failReads = false;
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(
      router.urlState.uri.toString(),
      '/app/instances/X/overview?tab=log#latest',
    );
    expect(router.startupComplete, isTrue);
  });

  testWidgets('清理入口只执行过期数据清理并保留显式入口', (tester) async {
    store.failReads = true;
    await open(tester, entry: EntryScreen.login);
    await tester.pumpAndSettle();
    final before = store.cleanCount;
    store.failReads = false;
    await tester.tap(find.text('清理过期数据并重试'));
    await tester.pumpAndSettle();
    expect(store.cleanCount, greaterThan(before));
    expect(router.currentPath, '/login');
  });

  testWidgets('文案读取失败使用内置表继续启动', (tester) async {
    await open(
      tester,
      loadMessages: () async => throw const FormatException(),
      overrides: [gateFactsProvider.overrideWith((ref) async => ready)],
    );
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/homeview');
  });

  testWidgets('引导标记延迟恢复时保持壳，恢复后进入登录页', (tester) async {
    final barrier = Completer<void>();
    store.readBarrier = barrier.future;
    await store.write(
      OnboardingKeys.done,
      '1',
      domain: 'riverpod',
      destroyKey: OnboardingKeys.version,
    );
    await open(tester);
    await tester.pumpAndSettle();
    expect(router.currentPath, '/gate');
    expect(find.text('/onboarding'), findsNothing);
    barrier.complete();
    await tester.pumpAndSettle();
    expect(router.currentPath, '/login');
  });

  testWidgets('应用就绪后收到链接直接导航，不重复初始化', (tester) async {
    var starts = 0;
    await open(
      tester,
      overrides: [
        gateFactsProvider.overrideWith((ref) async {
          starts++;
          return ready;
        }),
      ],
    );
    await tester.pumpAndSettle();
    unawaited(
      tester.binding.handlePushRoute('/app/instances/Y/overview?tab=log'),
    );
    await tester.pumpAndSettle();
    expect(router.urlState.uri.toString(), '/app/instances/Y/overview?tab=log');
    expect(starts, 1);
    expect(log.decisions, hasLength(1));
  });

  testWidgets('冷启动中收到新链接时只导航到最新目标', (tester) async {
    final messages = Completer<void>();
    await open(
      tester,
      path: '/app/instances/X/overview',
      loadMessages: () => messages.future,
    );
    await tester.pumpAndSettle();
    unawaited(
      tester.binding.handlePushRoute('/app/instances/Y/overview?tab=new'),
    );
    await tester.pumpAndSettle();
    messages.complete();
    await tester.pumpAndSettle();
    expect(router.urlState.uri.toString(), '/app/instances/Y/overview?tab=new');
    expect(log.decisions, hasLength(1));
  });
}
