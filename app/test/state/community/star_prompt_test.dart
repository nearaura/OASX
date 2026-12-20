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

  test('29 分钟不弹、30 分钟弹，第一档写「半个小时」', () async {
    final container = await started();
    addTearDown(container.dispose);

    clock.elapsed = const Duration(minutes: 29);
    clock.tick();
    await pumpEventQueue();
    expect(container.read(starPromptProvider).due, isFalse);

    clock.elapsed = const Duration(minutes: 30);
    clock.tick();
    await pumpEventQueue();
    final record = container.read(starPromptProvider);
    expect(record.due, isTrue);
    expect(record.used.inHours, 0);
  });

  test('只在 resumed 时计时，切后台的时间不计入', () async {
    final container = await started();
    addTearDown(container.dispose);
    final controller = container.read(starPromptProvider.notifier);

    clock.elapsed = const Duration(minutes: 10);
    clock.tick();
    await pumpEventQueue();
    controller.didChangeAppLifecycleState(AppLifecycleState.paused);
    await pumpEventQueue();
    expect(
      container.read(starPromptProvider).used,
      const Duration(minutes: 10),
    );

    clock.elapsed = const Duration(minutes: 40);
    clock.tick();
    await pumpEventQueue();
    expect(
      container.read(starPromptProvider).used,
      const Duration(minutes: 10),
    );

    controller.didChangeAppLifecycleState(AppLifecycleState.resumed);
    clock.elapsed = const Duration(minutes: 55);
    clock.tick();
    await pumpEventQueue();
    expect(
      container.read(starPromptProvider).used,
      const Duration(minutes: 25),
    );
  });

  test('跨启动累加前台时长，并从记录里恢复到期状态', () async {
    final first = await started();
    clock.elapsed = const Duration(minutes: 20);
    clock.tick();
    await pumpEventQueue();
    expect(containerUsed(first), const Duration(minutes: 20));
    first.dispose();

    final second = await started();
    addTearDown(second.dispose);
    expect(containerUsed(second), const Duration(minutes: 20));

    clock.elapsed = const Duration(minutes: 31);
    clock.tick();
    await pumpEventQueue();
    expect(containerUsed(second), const Duration(minutes: 31));
    expect(second.read(starPromptProvider).due, isTrue);
  });

  test('下次再说后按档位再问，拖晚的下一档至少隔一小时', () async {
    // 第一次拖到第 3 小时才弹：第二次不能紧跟着弹，最早第 4 小时。 见 docs/architecture.md
    const delayed = StarPromptRecord(
      used: Duration(hours: 3),
      shows: 1,
      askedAt: Duration(hours: 3),
    );
    expect(delayed.nextAt, const Duration(hours: 4));
    expect(
      delayed.copyWith(used: const Duration(hours: 3, minutes: 59)).due,
      isFalse,
    );
    expect(delayed.copyWith(used: const Duration(hours: 4)).due, isTrue);

    // 第一次按时在第 2 小时弹（shows=1 表示已问过一次，下一档是 2 小时档）。 见 docs/architecture.md
    const onTime = StarPromptRecord(
      used: Duration(hours: 2),
      shows: 1,
      askedAt: Duration(hours: 2),
    );
    expect(onTime.nextAt, const Duration(hours: 3));

    // 五档的最后一次。 见 docs/architecture.md
    const last = StarPromptRecord(
      used: Duration(hours: 19, minutes: 59),
      shows: 4,
      askedAt: Duration(hours: 10),
    );
    expect(last.nextAt, const Duration(hours: 20));
    expect(last.due, isFalse);
    expect(last.copyWith(used: const Duration(hours: 20)).due, isTrue);
  });

  test('第五次之后不再问、不再计时', () async {
    store.put(
      const StarPromptRecord(
        used: Duration(hours: 20),
        shows: 4,
        askedAt: Duration(hours: 10),
      ),
    );
    final container = await started();
    addTearDown(container.dispose);
    final controller = container.read(starPromptProvider.notifier);
    expect(container.read(starPromptProvider).due, isTrue);

    controller.shown();
    await pumpEventQueue();
    expect(container.read(starPromptProvider).shows, 5);
    expect(container.read(starPromptProvider).over, isTrue);

    clock.elapsed = const Duration(hours: 21);
    clock.tick();
    await pumpEventQueue();
    expect(container.read(starPromptProvider).used, const Duration(hours: 20));
  });

  test('记录展示次数与当时的累计时长并写回', () async {
    final container = await started();
    addTearDown(container.dispose);
    final controller = container.read(starPromptProvider.notifier);

    await controller.finish();
    await pumpEventQueue();
    expect(store.readRecord()?.finished, isTrue);

    store = _MemoryStore();
    final second = await started();
    addTearDown(second.dispose);
    clock.elapsed = const Duration(minutes: 31);
    clock.tick();
    await pumpEventQueue();
    second.read(starPromptProvider.notifier).shown();
    await pumpEventQueue();

    final stored = store.readRecord();
    expect(stored, isNotNull);
    expect(stored!.shows, 1);
    expect(stored.askedAt, const Duration(minutes: 31));
    expect(stored.used, const Duration(minutes: 31));
    expect(stored.finished, isFalse);
  });

  test('点过 star 后永久结束，重启仍不再问', () async {
    final first = await started();
    await first.read(starPromptProvider.notifier).finish();
    await pumpEventQueue();
    expect(first.read(starPromptProvider).finished, isTrue);
    expect(first.read(starPromptProvider).due, isFalse);
    first.dispose();

    final second = await started();
    addTearDown(second.dispose);
    expect(second.read(starPromptProvider).finished, isTrue);
    expect(second.read(starPromptProvider).due, isFalse);
  });

  test('开关关闭时不计时、不读写；设置入口仍保存结束状态', () async {
    final container = await started(enabled: false);
    addTearDown(container.dispose);

    clock.elapsed = const Duration(hours: 1);
    clock.tick();
    await pumpEventQueue();
    expect(container.read(starPromptProvider).used, Duration.zero);
    expect(store.records, isEmpty);

    await container.read(starPromptProvider.notifier).finish();
    await pumpEventQueue();
    expect(container.read(starPromptProvider).finished, isTrue);
    expect(store.readRecord()?.finished, isTrue);

    final enabledLater = await started();
    addTearDown(enabledLater.dispose);
    expect(enabledLater.read(starPromptProvider).finished, isTrue);
  });

  test('记录读不出来时从零计时且不回写', () async {
    store.putRaw('{"version":1,"usedMs":-1}');
    final container = await started();
    addTearDown(container.dispose);

    clock.elapsed = const Duration(minutes: 31);
    clock.tick();
    await pumpEventQueue();
    expect(
      container.read(starPromptProvider).used,
      const Duration(minutes: 31),
    );
    expect(container.read(starPromptProvider).due, isTrue);

    container.read(starPromptProvider.notifier).shown();
    await pumpEventQueue();
    expect(store.readRaw(), '{"version":1,"usedMs":-1}');
  });

  test('存储不可用时照常运行，异常不外抛', () async {
    store.failReads = true;
    final container = await started();
    addTearDown(container.dispose);

    clock.elapsed = const Duration(minutes: 30);
    clock.tick();
    await pumpEventQueue();
    expect(container.read(starPromptProvider).due, isTrue);
    expect(
      container.read(starPromptProvider).used,
      const Duration(minutes: 30),
    );
    expect(store.records, isEmpty);
  });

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
