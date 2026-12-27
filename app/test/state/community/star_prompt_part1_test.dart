import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/community/star_prompt_state.dart';
import 'package:oasx/store/store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _MemoryStore store;
  late _TestClock clock;
  ProviderContainer create({bool enabled = true}) => ProviderContainer(
    overrides: [
      storageReadyProvider.overrideWith((ref) async => store),
      starPromptClockProvider.overrideWithValue(clock),
      starPromptGateProvider.overrideWithValue(enabled),
    ],
  );
  Future<ProviderContainer> started({bool enabled = true}) async {
    final container = create(enabled: enabled);
    container.read(starPromptProvider);
    await pumpEventQueue();
    container
        .read(starPromptProvider.notifier)
        .didChangeAppLifecycleState(AppLifecycleState.resumed);
    await pumpEventQueue();
    return container;
  }

  setUp(() {
    store = _MemoryStore();
    clock = _TestClock();
  });
  tearDown(() => clock.dispose());
  test('记录 JSON 版本与非法值', () {
    const record = StarPromptRecord(
      used: Duration(minutes: 30),
      shows: 2,
      askedAt: Duration(minutes: 30),
    );
    expect(StarPromptRecord.fromJson('{"version":2}'), isNull);
    expect(StarPromptRecord.fromJson('不是 JSON'), isNull);
    expect(StarPromptRecord.fromJson('[]'), isNull);
    expect(
      StarPromptRecord.fromJson(
        '{"version":1,"usedMs":1,"shows":0,"askedAtMs":2,"finished":false}',
      ),
      isNull,
    );
    final restored = StarPromptRecord.fromJson(
      '{"version":1,"usedMs":1800000,"shows":2,"askedAtMs":1800000,'
      '"finished":false}',
    );
    expect(restored!.used, record.used);
    expect(restored.shows, record.shows);
    expect(restored.askedAt, record.askedAt);
    expect(restored.finished, isFalse);
  });
}

Duration containerUsed(ProviderContainer container) =>
    container.read(starPromptProvider).used;

final class _TestClock implements StarPromptClock {
  @override
  Duration elapsed = Duration.zero;

  final _ticks = StreamController<void>.broadcast(sync: true);

  @override
  Stream<void> get ticks => _ticks.stream;

  void tick() => _ticks.add(null);

  void dispose() {
    unawaited(_ticks.close());
  }
}

final class _MemoryStore implements StructuredStore {
  final records = <String, KvRecord>{};
  bool failReads = false;
  bool failWrites = false;

  void put(StarPromptRecord record) {
    records[StarPromptRecord.storageKey] = KvRecord(
      key: StarPromptRecord.storageKey,
      valueJson: encode(record),
      domain: 'community',
      updatedAt: DateTime.utc(2026),
    );
  }

  void putRaw(String value) {
    records[StarPromptRecord.storageKey] = KvRecord(
      key: StarPromptRecord.storageKey,
      valueJson: value,
      domain: 'community',
      updatedAt: DateTime.utc(2026),
    );
  }

  StarPromptRecord? readRecord() {
    final row = records[StarPromptRecord.storageKey];
    return row == null ? null : StarPromptRecord.fromJson(row.valueJson);
  }

  String? readRaw() => records[StarPromptRecord.storageKey]?.valueJson;

  static String encode(StarPromptRecord record) =>
      '{"version":1,"usedMs":${record.used.inMilliseconds},'
      '"shows":${record.shows},'
      '"askedAtMs":${record.askedAt.inMilliseconds},'
      '"finished":${record.finished}}';

  @override
  Future<KvRecord?> read(String key) async {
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
    if (failWrites) throw StateError('write failed');
    records[key] = KvRecord(
      key: key,
      valueJson: valueJson,
      domain: domain,
      destroyKey: destroyKey,
      expireAt: expireAt,
      updatedAt: DateTime.utc(2026),
    );
  }

  @override
  Future<void> delete(String key) async => records.remove(key);

  @override
  Future<List<KvRecord>> readDomain(String domain) async =>
      records.values.where((record) => record.domain == domain).toList();

  @override
  Stream<List<KvRecord>> watchDomain(String domain) => Stream.value(
    records.values.where((record) => record.domain == domain).toList(),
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
