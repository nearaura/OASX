import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/notices/notice.dart';
import 'package:oasx/notices/notice_decider.dart';
import 'package:oasx/notices/notice_preferences.dart';
import 'package:oasx/notices/notice_sink.dart';
import 'package:oasx/state/notifications/notifications_state.dart';
import 'package:oasx/state/tray/tray_state.dart';
import 'package:oasx/store/store.dart';

void main() {
  late _MemoryStructuredStore store;
  late _TestNoticeSink sink;
  ProviderContainer createContainer() => ProviderContainer(
    overrides: [
      storageReadyProvider.overrideWith((ref) async => store),
      noticeSinkProvider.overrideWithValue(sink),
    ],
  );
  setUp(() {
    store = _MemoryStructuredStore();
    sink = _TestNoticeSink();
  });
  test('连续修改托盘偏好不会互相覆盖', () async {
    final container = createContainer();
    addTearDown(container.dispose);
    await container.read(traySettingsProvider.future);
    final notifier = container.read(traySettingsProvider.notifier);
    await Future.wait([
      notifier.setCloseToTray(true),
      notifier.setUnreadIndicator(false),
    ]);
    final settings = container.read(traySettingsProvider).requireValue;
    expect(settings.closeToTray, isTrue);
    expect(settings.unreadIndicator, isFalse);
  });

  test('连续修改通知偏好时后一步基于前一步结果', () async {
    final container = createContainer();
    addTearDown(container.dispose);
    await container.read(notificationsProvider.future);
    final notifier = container.read(notificationsProvider.notifier);
    final enabled = notifier.updatePreferences(
      (prefs) => prefs.copyWith(enabled: false),
    );
    final complete = notifier.updatePreferences(
      (prefs) => prefs.copyWith(complete: prefs.enabled),
    );
    await Future.wait([enabled, complete]);
    final preferences = container
        .read(notificationsProvider)
        .requireValue
        .preferences;
    expect(preferences.enabled, isFalse);
    expect(preferences.complete, isFalse);
  });

  test('偏好写入失败时保留原状态', () async {
    final container = createContainer();
    addTearDown(container.dispose);
    await container.read(notificationsProvider.future);
    store.failWrites = true;
    await expectLater(
      container
          .read(notificationsProvider.notifier)
          .updatePreferences((_) => const NoticePreferences(enabled: false)),
      throwsStateError,
    );
    expect(
      container.read(notificationsProvider).requireValue.preferences.enabled,
      isTrue,
    );
  });
}

final class _TestNoticeSink implements NoticeSink {
  final _taps = StreamController<String>.broadcast();
  final shown = <String>[];
  final cancelled = <String>[];
  Completer<void>? showCompleter;
  String? launchTap;
  bool permissionGranted = true;

  @override
  Stream<String> get taps => _taps.stream;

  @override
  Future<String?> initialize() async => launchTap;

  @override
  Future<bool> isPermissionGranted() async => permissionGranted;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> show(Notice notice) async {
    shown.add(notice.identity);
    await showCompleter?.future;
  }

  @override
  Future<void> cancel(Notice notice) async => cancelled.add(notice.identity);

  void tap(String id) => _taps.add(id);

  @override
  Future<void> dispose() => _taps.close();
}

final class _MemoryStructuredStore implements StructuredStore {
  final _records = <String, KvRecord>{};
  bool failWrites = false;

  @override
  Future<KvRecord?> read(String key) async => _records[key];

  @override
  Future<void> write(
    String key,
    String valueJson, {
    required String domain,
    String? destroyKey,
    DateTime? expireAt,
  }) async {
    if (failWrites) throw StateError('write failed');
    _records[key] = KvRecord(
      key: key,
      valueJson: valueJson,
      domain: domain,
      destroyKey: destroyKey,
      expireAt: expireAt,
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<void> delete(String key) async => _records.remove(key);

  @override
  Future<List<KvRecord>> readDomain(String domain) async => _records.values
      .where((record) => record.domain == domain)
      .toList(growable: false);

  @override
  Stream<List<KvRecord>> watchDomain(String domain) => Stream.value(
    _records.values.where((record) => record.domain == domain).toList(),
  );

  @override
  Future<int> schemaVersion() async => 1;

  @override
  Future<void> migrate(int toVersion) async {}

  @override
  Future<({int used, int? quota})> usage() async => (used: 0, quota: null);

  @override
  Future<Map<String, Object?>> snapshot() async => {};

  @override
  Future<void> restore(Map<String, Object?> snapshot) async {}

  @override
  Future<void> deleteExpired() async {}
}
