import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/notices/notice.dart';
import 'package:oasx/notices/notice_preferences.dart';
import 'package:oasx/notices/notice_sink.dart';
import 'package:oasx/state/notifications/notifications_state.dart';
import 'package:oasx/state/notifications/update_notice_port.dart';
import 'package:oasx/state/update/app_update_state.dart';
import 'package:oasx/state/update/app_version_state.dart';
import 'package:oasx/state/update/update_notice_state.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/update/app_version.dart';
import 'package:oasx/update/app_version_info.dart';
import 'package:oasx/update/update_models.dart';
import 'package:oasx/update/update_notice.dart';
import 'package:oasx/update/update_platform.dart';

import '../support/memory_structured_store.dart';
import '../support/update_test_support.dart';

final _testUpdateNoticePortProvider = Provider<UpdateNoticePort>(
  (ref) => NotificationUpdateNoticePort(ref),
);

void main() {
  late MemoryStructuredStore store;
  late _TestSink sink;

  setUp(() {
    store = MemoryStructuredStore();
    sink = _TestSink();
  });

  ProviderContainer createContainer() => ProviderContainer(
    overrides: [
      storageReadyProvider.overrideWith((ref) async => store),
      noticeSinkProvider.overrideWithValue(sink),
    ],
  );

  AppUpdateNoticeEvent oasxEvent({String version = '1.2.0+202612231430'}) {
    final release = testRelease(version: version);
    return AppUpdateNoticeEvent.oasx(
      candidate: UpdateCandidate(
        release: release.release,
        assets: release.assets,
      ),
      target: testTarget,
      observedAt: DateTime.utc(2026, 12, 23, 12),
    );
  }

  AppUpdateNoticeEvent oasEvent({
    String version = '2.0.0',
    String? build = '202612231430',
    String hostId = 'host1',
    String instanceId = 'inst1',
  }) => AppUpdateNoticeEvent(
    object: UpdateObject.oas,
    version: version,
    build: build,
    notes: 'OAS 更新说明',
    source: 'oas-host',
    sourceUrl: 'https://example.test/oas/$version',
    publishedAt: DateTime.utc(2026, 12, 23),
    observedAt: DateTime.utc(2026, 12, 23, 12),
    hostId: hostId,
    instanceId: instanceId,
    accountId: 'acct',
  );

  test('OASX 更新发布后入库，重启后保留完整字段与回跳', () async {
    final first = createContainer();
    addTearDown(first.dispose);
    await first.read(notificationsProvider.future);
    await first.read(_testUpdateNoticePortProvider).publish(oasxEvent());

    var entry = first.read(notificationsProvider).requireValue.entries.single;
    expect(entry.unread, isTrue);
    expect(entry.notice.kind, NoticeKind.update);
    expect(entry.notice.update?.object, NoticeUpdateObject.oasx);
    expect(entry.notice.update?.version, '1.2.0');
    expect(entry.notice.update?.build, '202612231430');
    expect(entry.notice.update?.notes, '测试发行说明');
    expect(entry.notice.update?.source, 'github');
    expect(entry.notice.update?.platform, 'windows');
    expect(entry.notice.update?.channel, 'stable');
    expect(entry.notice.route?.destination, NoticeRouteDestination.oasxAbout);
    expect(entry.notice.route?.path, '/settings/aboutview');

    first
        .read(notificationsProvider.notifier)
        .acknowledge(entry.notice.identity);
    await Future<void>.delayed(Duration.zero);

    final second = createContainer();
    addTearDown(second.dispose);
    final restored = await second.read(notificationsProvider.future);
    entry = restored.entries.single;
    expect(entry.unread, isFalse);
    expect(entry.notice.route?.path, '/settings/aboutview');
    expect(entry.notice.update?.publishedAt, DateTime.utc(2026, 12, 23));
  });

  test('通知总开关关闭仍写入更新记录，但不显示横幅或系统通知', () async {
    final container = createContainer();
    addTearDown(container.dispose);
    await container.read(notificationsProvider.future);
    await container
        .read(notificationsProvider.notifier)
        .updatePreferences((prefs) => prefs.copyWith(enabled: false));

    await container.read(_testUpdateNoticePortProvider).publish(oasxEvent());

    final state = container.read(notificationsProvider).requireValue;
    expect(state.entries, hasLength(1));
    expect(state.banners, isEmpty);
    expect(sink.shown, isEmpty);

    final restarted = createContainer();
    addTearDown(restarted.dispose);
    expect(
      (await restarted.read(notificationsProvider.future)).entries,
      hasLength(1),
    );
  });

  test('同版本重复发布去重并保留已读，不同版本新增记录', () async {
    final container = createContainer();
    addTearDown(container.dispose);
    await container.read(notificationsProvider.future);
    final port = container.read(_testUpdateNoticePortProvider);
    await port.publish(oasxEvent());
    final first = container
        .read(notificationsProvider)
        .requireValue
        .entries
        .single;
    final originalCreatedAt = first.notice.createdAt;
    container
        .read(notificationsProvider.notifier)
        .acknowledge(first.notice.identity);
    await Future<void>.delayed(Duration.zero);

    await port.publish(oasxEvent());
    var entries = container.read(notificationsProvider).requireValue.entries;
    expect(entries, hasLength(1));
    expect(entries.single.unread, isFalse);
    expect(entries.single.notice.createdAt, originalCreatedAt);

    await port.publish(oasxEvent(version: '1.3.0+202701010800'));
    entries = container.read(notificationsProvider).requireValue.entries;
    expect(entries, hasLength(2));
  });

  test('两个对象和不同主机实例的更新互不覆盖', () async {
    final container = createContainer();
    addTearDown(container.dispose);
    await container.read(notificationsProvider.future);
    final port = container.read(_testUpdateNoticePortProvider);
    await port.publish(oasxEvent());
    await port.publish(oasEvent(hostId: 'host1', instanceId: 'inst1'));
    await port.publish(oasEvent(hostId: 'host2', instanceId: 'inst2'));

    final entries = container.read(notificationsProvider).requireValue.entries;
    expect(entries, hasLength(3));
    final oasx = entries.singleWhere(
      (entry) => entry.notice.update?.object == NoticeUpdateObject.oasx,
    );
    final host1 = entries.singleWhere(
      (entry) =>
          entry.notice.update?.object == NoticeUpdateObject.oas &&
          entry.notice.update?.hostId == 'host1',
    );
    final host2 = entries.singleWhere(
      (entry) =>
          entry.notice.update?.object == NoticeUpdateObject.oas &&
          entry.notice.update?.hostId == 'host2',
    );
    expect(oasx.notice.route?.path, '/settings/aboutview');
    expect(host1.notice.route?.path, '/instances/inst1/update');
    expect(host2.notice.route?.path, '/instances/inst2/update');
    expect(host1.notice.update?.instanceId, 'inst1');
    expect(host2.notice.update?.instanceId, 'inst2');
  });

  test('冷启动点击恢复的更新通知按对象回跳，不直接安装', () async {
    final first = createContainer();
    addTearDown(first.dispose);
    await first.read(notificationsProvider.future);
    final port = first.read(_testUpdateNoticePortProvider);
    await port.publish(oasxEvent());
    await port.publish(oasEvent(hostId: 'host1', instanceId: 'inst1'));
    final entries = first.read(notificationsProvider).requireValue.entries;
    final oasxEntry = entries.singleWhere(
      (entry) => entry.notice.update?.object == NoticeUpdateObject.oasx,
    );
    final oasEntry = entries.singleWhere(
      (entry) => entry.notice.update?.object == NoticeUpdateObject.oas,
    );

    for (final (identity, path) in [
      (oasxEntry.notice.identity, '/settings/aboutview'),
      (oasEntry.notice.identity, '/instances/inst1/update'),
    ]) {
      final secondSink = _TestSink()..launchTap = identity;
      final second = ProviderContainer(
        overrides: [
          storageReadyProvider.overrideWith((ref) async => store),
          noticeSinkProvider.overrideWithValue(secondSink),
        ],
      );
      addTearDown(second.dispose);
      await second.read(notificationsProvider.future);
      await Future<void>.delayed(Duration.zero);
      final state = second.read(notificationsProvider).requireValue;
      expect(state.pendingRoute?.path, path);
      expect(state.entries, hasLength(2));
    }
  });

  test('更新通知存储失败时检查更新返回失败而不是伪造成功', () async {
    final platform = FakeUpdatePlatform(
      info: AppUpdateInfo(
        checkable: true,
        target: testTarget,
        sources: [FakeUpdateSource('github', release: testRelease())],
        freeBytes: 10 * 1024 * 1024 * 1024,
      ),
    );
    final container = ProviderContainer(
      overrides: [
        storageReadyProvider.overrideWith((ref) async => store),
        noticeSinkProvider.overrideWithValue(sink),
        appVersionProvider.overrideWith(
          (ref) async =>
              AppVersionInfo(version: AppVersion.tryParse('1.1.0+1')!),
        ),
        appUpdatePlatformProvider.overrideWithValue(platform),
        updateNoticePortProvider.overrideWith(
          (ref) => NotificationUpdateNoticePort(ref),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(notificationsProvider.future);
    await container.read(appUpdateProvider.future);
    final controller = container.read(appUpdateProvider.notifier);
    await controller.check(manual: true);

    store.failWrites = true;
    expect(await controller.check(manual: true), AppUpdateCheckResult.failed);
    final state = container.read(appUpdateProvider).requireValue;
    expect(state.failure?.kind, AppUpdateFailureKind.storage);
  });

  test('通知偏好关闭时清空横幅但保留常驻记录', () async {
    final container = createContainer();
    addTearDown(container.dispose);
    await container.read(notificationsProvider.future);
    await container.read(_testUpdateNoticePortProvider).publish(oasxEvent());
    expect(
      container.read(notificationsProvider).requireValue.banners,
      hasLength(1),
    );

    await container
        .read(notificationsProvider.notifier)
        .updatePreferences((_) => const NoticePreferences(enabled: false));
    final state = container.read(notificationsProvider).requireValue;
    expect(state.banners, isEmpty);
    expect(state.entries, hasLength(1));
  });
}

final class _TestSink implements NoticeSink {
  final _taps = StreamController<String>.broadcast();
  final shown = <String>[];
  final cancelled = <String>[];
  String? launchTap;

  @override
  Stream<String> get taps => _taps.stream;

  @override
  Future<String?> initialize() async => launchTap;

  @override
  Future<bool> isPermissionGranted() async => true;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> show(Notice notice) async => shown.add(notice.identity);

  @override
  Future<void> cancel(Notice notice) async => cancelled.add(notice.identity);

  @override
  Future<void> dispose() => _taps.close();
}
