import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/update/app_update_state.dart';
import 'package:oasx/state/update/app_version_state.dart';
import 'package:oasx/state/update/update_notice_state.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/update/app_version.dart';
import 'package:oasx/update/app_version_info.dart';
import 'package:oasx/update/update_models.dart';
import 'package:oasx/update/update_notice.dart';
import 'package:oasx/update/update_platform.dart';
import 'package:oasx/update/update_source.dart';

import '../../support/memory_structured_store.dart';
import '../../support/update_test_support.dart';

final class _RecordingNoticePort implements UpdateNoticePort {
  final events = <AppUpdateNoticeEvent>[];

  @override
  Future<void> publish(AppUpdateNoticeEvent event) async {
    events.add(event);
  }
}

void main() {
  late MemoryStructuredStore store;
  late _RecordingNoticePort noticePort;
  late DateTime now;

  setUp(() {
    store = MemoryStructuredStore();
    noticePort = _RecordingNoticePort();
    now = DateTime.utc(2026, 12, 23, 12);
  });

  ProviderContainer createContainer({
    required FakeUpdatePlatform platform,
    String currentVersion = '1.1.0+1',
  }) => ProviderContainer(
    overrides: [
      storageReadyProvider.overrideWith((ref) async => store),
      appVersionProvider.overrideWith(
        (ref) async =>
            AppVersionInfo(version: AppVersion.tryParse(currentVersion)!),
      ),
      appUpdatePlatformProvider.overrideWithValue(platform),
      updateNoticePortProvider.overrideWithValue(noticePort),
      updateClockProvider.overrideWithValue(() => now),
    ],
  );

  FakeUpdatePlatform platformWith(
    FakeUpdateSource source, {
    FakeUpdateDownloader? downloader,
    int freeBytes = 10 * 1024 * 1024 * 1024,
    bool permissionRequired = false,
  }) => FakeUpdatePlatform(
    downloader: downloader,
    info: AppUpdateInfo(
      checkable: true,
      target: testTarget,
      sources: [source],
      freeBytes: freeBytes,
      installPermissionRequired: permissionRequired,
    ),
  );

  test('检查更新、忽略版本、同版本内更高构建和更新入库', () async {
    final source = FakeUpdateSource('github', release: testRelease());
    final platform = platformWith(source);
    final container = createContainer(platform: platform);
    addTearDown(container.dispose);
    final controller = container.read(appUpdateProvider.notifier);
    await container.read(appUpdateProvider.future);

    expect(
      await controller.check(manual: true),
      AppUpdateCheckResult.updateAvailable,
    );
    var state = container.read(appUpdateProvider).requireValue;
    expect(state.candidate?.version, AppVersion.tryParse('1.2.0+202612231430'));
    expect(state.phase, AppUpdatePhase.idle);
    expect(noticePort.events, hasLength(1));
    expect(noticePort.events.single.object, UpdateObject.oasx);
    expect(noticePort.events.single.version, '1.2.0');
    expect(noticePort.events.single.build, '202612231430');
    expect(noticePort.events.single.notes, '测试发行说明');

    await controller.ignoreCurrent();
    expect(container.read(appUpdateProvider).requireValue.ignored, isTrue);
    expect(await controller.check(manual: true), AppUpdateCheckResult.ignored);

    source.release = testRelease(
      version: '1.1.0+2',
      assets: [testAsset(size: 512)],
    );
    expect(
      await controller.check(manual: true),
      AppUpdateCheckResult.updateAvailable,
    );
    state = container.read(appUpdateProvider).requireValue;
    expect(state.candidate?.version, AppVersion.tryParse('1.1.0+2'));

    source.release = testRelease(version: '1.1.0+1');
    expect(await controller.check(manual: true), AppUpdateCheckResult.upToDate);
    expect(container.read(appUpdateProvider).requireValue.candidate, isNull);
  });

  test('检查单飞，失败时保留缓存，自动检查按每日节流', () async {
    final gate = Completer<void>();
    final source = FakeUpdateSource(
      'github',
      release: testRelease(),
      gate: gate,
    );
    final platform = platformWith(source);
    final container = createContainer(platform: platform);
    addTearDown(container.dispose);
    final controller = container.read(appUpdateProvider.notifier);
    await container.read(appUpdateProvider.future);

    final first = controller.check(manual: true);
    expect(await controller.check(manual: true), AppUpdateCheckResult.busy);
    expect(await controller.maybeAutoCheck(), isFalse);
    gate.complete();
    expect(await first, AppUpdateCheckResult.updateAvailable);
    expect(await controller.maybeAutoCheck(), isFalse);

    now = now.add(const Duration(hours: 24));
    await controller.ignoreCurrent();
    source.error = const UpdateSourceException(
      UpdateSourceFailureKind.network,
      'test source is offline',
    );
    expect(await controller.check(manual: false), AppUpdateCheckResult.failed);
    final state = container.read(appUpdateProvider).requireValue;
    expect(state.candidate, isNotNull);
    expect(state.failure?.kind, AppUpdateFailureKind.network);
    expect(state.phase, AppUpdatePhase.idle);
  });

  test('下载进度、取消和完成后不自动安装', () async {
    final gate = Completer<void>();
    final downloader = FakeUpdateDownloader(gate: gate);
    final source = FakeUpdateSource('github', release: testRelease());
    final platform = platformWith(source, downloader: downloader);
    final container = createContainer(platform: platform);
    addTearDown(container.dispose);
    final controller = container.read(appUpdateProvider.notifier);
    await container.read(appUpdateProvider.future);
    await controller.check(manual: true);

    final download = controller.startDownload();
    await Future<void>.delayed(Duration.zero);
    var state = container.read(appUpdateProvider).requireValue;
    expect(state.phase, AppUpdatePhase.downloading);
    expect(state.downloadFraction, 0.5);
    expect(platform.installCalls, isEmpty);

    downloader.cancelToken!.cancel();
    gate.complete();
    await download;
    state = container.read(appUpdateProvider).requireValue;
    expect(state.phase, AppUpdatePhase.idle);
    expect(state.failure, isNull);
    expect(state.downloaded, isNull);
  });

  test('下载完成进入待安装，二次确认后才调用安装器', () async {
    final downloader = FakeUpdateDownloader();
    final source = FakeUpdateSource('github', release: testRelease());
    final platform = platformWith(source, downloader: downloader);
    final container = createContainer(platform: platform);
    addTearDown(container.dispose);
    final controller = container.read(appUpdateProvider.notifier);
    await container.read(appUpdateProvider.future);
    await controller.check(manual: true);

    await controller.startDownload();
    var state = container.read(appUpdateProvider).requireValue;
    expect(state.phase, AppUpdatePhase.ready);
    expect(state.downloaded, isNotNull);
    expect(platform.installCalls, isEmpty);
    expect(downloader.callCount, 1);

    await controller.install();
    state = container.read(appUpdateProvider).requireValue;
    expect(state.phase, AppUpdatePhase.installing);
    expect(state.installOutcome, AppUpdateInstallOutcome.pendingRestart);
    expect(platform.installCalls, hasLength(1));
  });

  test('安装器未知结果在下次启动按实际版本确认', () async {
    final downloader = FakeUpdateDownloader();
    final source = FakeUpdateSource('github', release: testRelease());
    final platform = platformWith(source, downloader: downloader);
    platform.installResult = const UpdateInstallResult(
      UpdateInstallStatus.unknown,
    );
    final container = createContainer(platform: platform);
    addTearDown(container.dispose);
    final controller = container.read(appUpdateProvider.notifier);
    await container.read(appUpdateProvider.future);
    await controller.check(manual: true);
    await controller.startDownload();
    await controller.install();
    expect(
      container.read(appUpdateProvider).requireValue.phase,
      AppUpdatePhase.installUnknown,
    );

    final nextPlatform = platformWith(source, downloader: downloader);
    final next = createContainer(
      platform: nextPlatform,
      currentVersion: '1.2.0+202612231430',
    );
    addTearDown(next.dispose);
    final restored = await next.read(appUpdateProvider.future);
    expect(restored.installOutcome, AppUpdateInstallOutcome.installed);
    expect(restored.preferences.pendingInstall, isNull);
    expect(nextPlatform.discardedPaths, hasLength(1));
  });

  test('安装权限未授予时等待前台恢复且不会提前保存待安装记录', () async {
    final downloader = FakeUpdateDownloader();
    final source = FakeUpdateSource('github', release: testRelease());
    final platform = platformWith(
      source,
      downloader: downloader,
      permissionRequired: true,
    );
    final container = createContainer(platform: platform);
    addTearDown(container.dispose);
    final controller = container.read(appUpdateProvider.notifier);
    await container.read(appUpdateProvider.future);
    await controller.check(manual: true);
    await controller.startDownload();
    await controller.install();
    var state = container.read(appUpdateProvider).requireValue;
    expect(state.phase, AppUpdatePhase.permissionRequired);
    expect(platform.openPermissionCount, 1);
    expect(platform.installCalls, isEmpty);
    expect(state.preferences.pendingInstall, isNull);

    platform.info = AppUpdateInfo(
      checkable: true,
      target: testTarget,
      sources: [source],
      freeBytes: 10 * 1024 * 1024 * 1024,
    );
    await controller.resumeFromBackground();
    state = container.read(appUpdateProvider).requireValue;
    expect(state.phase, AppUpdatePhase.installing);
    expect(platform.installCalls, hasLength(1));
  });

  test('空间不足时在下载前失败', () async {
    final downloader = FakeUpdateDownloader();
    final source = FakeUpdateSource('github', release: testRelease());
    final platform = platformWith(
      source,
      downloader: downloader,
      freeBytes: 1024,
    );
    final container = createContainer(platform: platform);
    addTearDown(container.dispose);
    final controller = container.read(appUpdateProvider.notifier);
    await container.read(appUpdateProvider.future);
    await controller.check(manual: true);

    await controller.startDownload();
    final state = container.read(appUpdateProvider).requireValue;
    expect(state.failure?.kind, AppUpdateFailureKind.diskSpace);
    expect(state.phase, AppUpdatePhase.idle);
    expect(downloader.callCount, 0);
  });
}
