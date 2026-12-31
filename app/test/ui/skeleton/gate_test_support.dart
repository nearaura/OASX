import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/logs/app_log.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/ui/skeleton/gate/gate.dart';
import 'package:oasx/ui/skeleton/gate/gate_page.dart';
import 'package:oasx/ui/skeleton/router/app_router.dart';
import 'package:oasx/ui/skeleton/router/app_router.gr.dart';

class GateTestRouter extends AppRouter {
  @override
  List<AutoRoute> get routes => [
    AutoRoute(path: '/gate', page: GateRoute.page),
    AutoRoute(path: '/storage-error', page: StorageErrorRoute.page),
    for (final path in ['/onboarding', '/login'])
      AutoRoute(path: path, page: _testPage(path)),
    AutoRoute(
      path: '/app',
      page: PageInfo(SkeletonRoute.name, builder: (_) => const AutoRouter()),
      children: [
        AutoRoute(path: 'homeview', page: _testPage('/app/homeview')),
        AutoRoute(
          path: 'instances/:instanceId/overview',
          page: _testPage('/app/instance'),
        ),
      ],
    ),
  ];
}

PageInfo _testPage(String path) =>
    PageInfo(path, builder: (_) => Scaffold(body: Text(path)));

class GateTestApp extends ConsumerWidget {
  const GateTestApp({super.key, this.initialScreen, this.initialPath = '/'});

  final EntryScreen? initialScreen;
  final String initialPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(navigationDriverProvider);
    final config = router.config(
      placeholder: (_) => const GateShell(),
      deepLinkBuilder: (link) => buildGateDeepLink(link, router, initialScreen),
    );
    return MaterialApp.router(
      routerDelegate: config.routerDelegate,
      routeInformationParser: config.routeInformationParser,
      routeInformationProvider: PlatformRouteInformationProvider(
        initialRouteInformation: RouteInformation(uri: Uri.parse(initialPath)),
      ),
    );
  }
}

class GateTestLog extends AppLog {
  final decisions = <({String? path, String? reason})>[];

  @override
  void record(
    AppEvent event, {
    Object? error,
    StackTrace? stack,
    String? path,
    String? reason,
  }) {
    if (event == AppEvent.startupDecided) {
      decisions.add((path: path, reason: reason));
    }
  }
}

class GateTestStore implements StructuredStore {
  final records = <String, KvRecord>{};
  Future<void>? readBarrier;
  bool failReads = false;
  bool failWrites = false;
  int cleanCount = 0;

  @override
  Future<KvRecord?> read(String key) async {
    await readBarrier;
    if (failReads) throw const StorageUnavailable('read failed');
    return records[key];
  }

  @override
  Future<void> write(
    String key,
    String valueJson, {
    required String domain,
    String? destroyKey,
    DateTime? expireAt,
  }) async {
    if (failWrites) throw const StorageUnavailable('write failed');
    records[key] = KvRecord(
      key: key,
      valueJson: valueJson,
      domain: domain,
      destroyKey: destroyKey,
      expireAt: expireAt,
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<void> delete(String key) async => records.remove(key);

  @override
  Future<int> schemaVersion() async => 1;

  @override
  Future<void> deleteExpired() async => cleanCount++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
