import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/notices/notice.dart';
import 'package:oasx/notices/notice_sink.dart';
import 'package:oasx/state/notifications/notifications_state.dart';
import 'package:oasx/store/store.dart';

import '../support/memory_structured_store.dart';

const _pinnedKey = 'oasx.notice.pinned';

Notice _notice(
  String id, {
  required NoticeKind kind,
  required DateTime createdAt,
  NoticeRoute? route,
}) => Notice(
  id: id,
  kind: kind,
  title: id,
  body: '正文 $id',
  createdAt: createdAt,
  hostId: 'oas1',
  sessionId: 'session-1',
  route: route ?? const NoticeRoute(hostId: 'oas1', sessionId: 'session-1'),
  accountId: 'account',
);

void main() {
  late MemoryStructuredStore store;
  late _TestSink sink;
  late DateTime now;

  setUp(() {
    store = MemoryStructuredStore();
    sink = _TestSink();
    now = DateTime.utc(2026, 1, 31, 12);
  });

  ProviderContainer createContainer() => ProviderContainer(
    overrides: [
      storageReadyProvider.overrideWith((ref) async => store),
      noticeSinkProvider.overrideWithValue(sink),
      notificationClockProvider.overrideWithValue(() => now),
    ],
  );

  test('常驻记录按创建时间保留 6 个自然月，到期后从列表和存储移除', () async {
    final first = createContainer();
    addTearDown(first.dispose);
    await first.read(notificationsProvider.future);
    final controller = first.read(notificationsProvider.notifier);
    await controller.receive(
      _notice('update-1', kind: NoticeKind.update, createdAt: now),
    );
    await controller.receive(
      _notice('announcement-1', kind: NoticeKind.announcement, createdAt: now),
    );

    now = DateTime.utc(2026, 7, 31, 11, 59, 59);
    final beforeExpiry = createContainer();
    addTearDown(beforeExpiry.dispose);
    expect(
      (await beforeExpiry.read(notificationsProvider.future)).entries,
      hasLength(2),
    );

    now = DateTime.utc(2026, 7, 31, 12);
    final atExpiry = createContainer();
    addTearDown(atExpiry.dispose);
    final expired = await atExpiry.read(notificationsProvider.future);
    expect(expired.entries, isEmpty);
    expect(expired.unreadCount, 0);
    expect(expired.banners, isEmpty);
    expect(await store.read(_pinnedKey), isNull);
  });

  test('接收新的常驻通知时清理过期条目', () async {
    final container = createContainer();
    addTearDown(container.dispose);
    await container.read(notificationsProvider.future);
    final controller = container.read(notificationsProvider.notifier);
    await controller.receive(
      _notice('expired', kind: NoticeKind.update, createdAt: now),
    );

    now = DateTime.utc(2026, 7, 31, 12);
    await controller.receive(
      _notice(
        'fresh',
        kind: NoticeKind.announcement,
        createdAt: DateTime.utc(2026, 7, 31, 12),
      ),
    );

    final entries = container.read(notificationsProvider).requireValue.entries;
    expect(entries.map((entry) => entry.notice.id), ['fresh']);
    final raw = await store.read(_pinnedKey);
    final decoded = jsonDecode(raw!.valueJson) as Map<String, Object?>;
    expect((decoded['entries']! as List<Object?>), hasLength(1));
  });

  test('已读回写和打开通知中心都会清理过期条目', () async {
    final container = createContainer();
    addTearDown(container.dispose);
    await container.read(notificationsProvider.future);
    final controller = container.read(notificationsProvider.notifier);
    await controller.receive(
      _notice(
        'update-old',
        kind: NoticeKind.update,
        createdAt: DateTime.utc(2026, 1, 31, 12),
      ),
    );
    await controller.receive(
      _notice(
        'announcement-new',
        kind: NoticeKind.announcement,
        createdAt: DateTime.utc(2026, 3, 31, 12),
      ),
    );

    now = DateTime.utc(2026, 7, 31, 12);
    controller.acknowledge(
      container
          .read(notificationsProvider)
          .requireValue
          .entries
          .first
          .notice
          .identity,
    );
    await Future<void>.delayed(Duration.zero);
    var entries = container.read(notificationsProvider).requireValue.entries;
    expect(entries.map((entry) => entry.notice.id), ['announcement-new']);

    now = DateTime.utc(2026, 9, 30, 12);
    await controller.pruneExpired();
    entries = container.read(notificationsProvider).requireValue.entries;
    expect(entries, isEmpty);
    expect(await store.read(_pinnedKey), isNull);
  });

  test('单条损坏记录只跳过自己，其余常驻记录继续恢复', () async {
    final first = createContainer();
    addTearDown(first.dispose);
    await first.read(notificationsProvider.future);
    await first
        .read(notificationsProvider.notifier)
        .receive(_notice('valid', kind: NoticeKind.update, createdAt: now));

    final raw = await store.read(_pinnedKey);
    final decoded = jsonDecode(raw!.valueJson) as Map<String, Object?>;
    (decoded['entries']! as List<Object?>).add({'id': 'broken'});
    await store.write(_pinnedKey, jsonEncode(decoded), domain: 'notifications');

    final second = createContainer();
    addTearDown(second.dispose);
    final restored = await second.read(notificationsProvider.future);
    expect(restored.entries.map((entry) => entry.notice.id), ['valid']);
    final written = jsonDecode(
      (await store.read(_pinnedKey))!.valueJson,
    ) as Map<String, Object?>;
    expect((written['entries']! as List<Object?>), hasLength(1));
  });

  test('未知路由目的地回退到宿主页', () async {
    await store.write(
      _pinnedKey,
      jsonEncode({
        'version': 2,
        'entries': [
          {
            'id': 'unknown-route',
            'kind': 'announcement',
            'title': '未知目的地',
            'body': '正文',
            'createdAt': DateTime.utc(2026, 12, 1).toIso8601String(),
            'hostId': 'oas1',
            'sessionId': 'session-1',
            'accountId': null,
            'route': {
              'hostId': 'oas1',
              'sessionId': 'session-1',
              'instanceId': null,
              'destination': 'futureDestination',
            },
            'unread': true,
            'update': null,
          },
        ],
      }),
      domain: 'notifications',
    );
    now = DateTime.utc(2026, 12, 23, 12);

    final container = createContainer();
    addTearDown(container.dispose);
    final restored = await container.read(notificationsProvider.future);
    final route = restored.entries.single.notice.route;
    expect(route, isNotNull);
    expect(route!.destination, NoticeRouteDestination.host);
    expect(route.hostId, 'oas1');
    expect(route.sessionId, 'session-1');
  });

  test('旧版更新记录缺少更新字段时不伪造回跳', () async {
    final legacy = {
      'version': 1,
      'entries': [
        {
          'id': 'legacy-update',
          'kind': 'update',
          'title': '旧更新',
          'body': '旧正文',
          'createdAt': DateTime.utc(2026, 12, 1).toIso8601String(),
          'hostId': 'oas1',
          'sessionId': 'session-1',
          'accountId': null,
          'route': {'hostId': 'oas1', 'sessionId': 'session-1'},
          'unread': true,
        },
      ],
    };
    await store.write(_pinnedKey, jsonEncode(legacy), domain: 'notifications');
    now = DateTime.utc(2026, 12, 23, 12);

    final container = createContainer();
    addTearDown(container.dispose);
    final restored = await container.read(notificationsProvider.future);
    final entry = restored.entries.single;
    expect(entry.notice.id, 'legacy-update');
    expect(entry.unread, isTrue);
    expect(entry.notice.update, isNull);
    expect(entry.notice.route, isNull);
  });

  test('恢复时写回失败也不会丢掉已经读到的常驻记录', () async {
    final first = createContainer();
    addTearDown(first.dispose);
    await first.read(notificationsProvider.future);
    await first
        .read(notificationsProvider.notifier)
        .receive(_notice('valid', kind: NoticeKind.update, createdAt: now));
    final raw = await store.read(_pinnedKey);
    final decoded = jsonDecode(raw!.valueJson) as Map<String, Object?>;
    (decoded['entries']! as List<Object?>).add({'id': 'broken'});
    await store.write(_pinnedKey, jsonEncode(decoded), domain: 'notifications');
    store.failWrites = true;

    final second = createContainer();
    addTearDown(second.dispose);
    final restored = await second.read(notificationsProvider.future);
    expect(restored.entries.map((entry) => entry.notice.id), ['valid']);
  });
}

final class _TestSink implements NoticeSink {
  final _taps = StreamController<String>.broadcast();

  @override
  Stream<String> get taps => _taps.stream;

  @override
  Future<String?> initialize() async => null;

  @override
  Future<bool> isPermissionGranted() async => true;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> show(Notice notice) async {}

  @override
  Future<void> cancel(Notice notice) async {}

  @override
  Future<void> dispose() => _taps.close();
}
