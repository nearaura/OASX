import 'dart:async';

import 'package:oasx/update/app_version.dart';
import 'package:oasx/update/update_downloader_contract.dart';
import 'package:oasx/update/update_models.dart';
import 'package:oasx/update/update_platform.dart';
import 'package:oasx/update/update_signature.dart';
import 'package:oasx/update/update_source.dart';

const testTarget = UpdateTarget(
  platform: UpdatePlatform.windows,
  architecture: UpdateArchitecture.x64,
  channel: UpdateChannel.stable,
);

UpdateAsset testAsset({
  String fileName = 'oasx_test_windows.zip',
  String sourceId = 'github',
  UpdatePlatform platform = UpdatePlatform.windows,
  UpdateArchitecture architecture = UpdateArchitecture.x64,
  UpdateChannel channel = UpdateChannel.stable,
  int size = 1024,
}) => UpdateAsset(
  platform: platform,
  architecture: architecture,
  channel: channel,
  fileName: fileName,
  url: Uri.parse('https://example.test/$fileName'),
  size: size,
  sha256: 'a' * 64,
  signature: 'test-signature',
  sourceId: sourceId,
);

UpdateSourceRelease testRelease({
  String version = '1.2.0+202612231430',
  String sourceId = 'github',
  String notes = '测试发行说明',
  List<UpdateAsset>? assets,
}) {
  final parsed = AppVersion.tryParse(version)!;
  return UpdateSourceRelease(
    release: UpdateRelease(
      version: parsed,
      notes: notes,
      publishedAt: DateTime.utc(2026, 12, 23),
      releasePage: Uri.parse('https://example.test/releases/$version'),
      sourceId: sourceId,
    ),
    assets: assets ?? [testAsset(sourceId: sourceId)],
  );
}

final class FakeUpdateSource implements AppUpdateSource {
  FakeUpdateSource(this.id, {this.release, this.error, this.gate});

  @override
  final String id;

  UpdateSourceRelease? release;
  Exception? error;
  Completer<void>? gate;
  int fetchCount = 0;

  @override
  Future<UpdateSourceRelease?> fetch(UpdateTarget target) async {
    fetchCount++;
    if (gate != null) await gate!.future;
    if (error case final error?) throw error;
    return release;
  }
}

final class FakeUpdateDownloader implements UpdateDownloader {
  FakeUpdateDownloader({this.downloaded, this.error, this.gate});

  DownloadedUpdate? downloaded;
  Exception? error;
  Completer<void>? gate;
  int callCount = 0;
  List<UpdateAsset>? assets;
  String? directory;
  UpdateCancelToken? cancelToken;

  @override
  Future<DownloadedUpdate> download({
    required List<UpdateAsset> assets,
    required String directory,
    required UpdateSignatureVerifier verifier,
    required UpdateCancelToken cancelToken,
    required void Function(UpdateDownloadProgress progress) onProgress,
  }) async {
    callCount++;
    this.assets = assets;
    this.directory = directory;
    this.cancelToken = cancelToken;
    final asset = assets.first;
    onProgress(
      UpdateDownloadProgress(
        stage: UpdateDownloadStage.downloading,
        received: asset.size ~/ 2,
        total: asset.size,
        sourceId: asset.sourceId,
      ),
    );
    if (gate != null) await gate!.future;
    if (cancelToken.isCancelled) throw const UpdateDownloadCancelled();
    if (error case final error?) throw error;
    onProgress(
      UpdateDownloadProgress(
        stage: UpdateDownloadStage.verifying,
        received: asset.size,
        total: asset.size,
        sourceId: asset.sourceId,
      ),
    );
    return downloaded ??
        DownloadedUpdate(asset, '$directory/${asset.fileName}', asset.sha256);
  }
}

final class FakeUpdatePlatform
    implements
        AppUpdatePlatform,
        UpdateEnvironment,
        UpdateArtifactStorage,
        UpdateInstaller,
        UpdateReleaseLauncher {
  FakeUpdatePlatform({
    required this.info,
    FakeUpdateDownloader? downloader,
    this.installResult = const UpdateInstallResult(
      UpdateInstallStatus.restarting,
    ),
    this.onInstall,
  }) : downloader = downloader ?? FakeUpdateDownloader();

  AppUpdateInfo info;
  @override
  final FakeUpdateDownloader downloader;
  UpdateInstallResult installResult;
  Future<UpdateInstallResult> Function()? onInstall;
  int inspectCount = 0;
  int openPermissionCount = 0;
  final discardedPaths = <String>[];
  final releasePages = <Uri>[];
  final installCalls = <({String filePath, UpdateAsset asset})>[];

  @override
  UpdateEnvironment get environment => this;

  @override
  UpdateArtifactStorage get artifacts => this;

  @override
  UpdateInstaller get installer => this;

  @override
  UpdateReleaseLauncher get launcher => this;

  @override
  Future<AppUpdateInfo> inspect() async {
    inspectCount++;
    return info;
  }

  @override
  Future<String> downloadDirectory() async => '/tmp/oasx-update-test';

  @override
  Future<void> discardDownload(String filePath) async {
    discardedPaths.add(filePath);
  }

  @override
  Future<void> openInstallPermission() async {
    openPermissionCount++;
  }

  @override
  Future<UpdateInstallResult> install({
    required String filePath,
    required UpdateAsset asset,
    required UpdateRelease release,
  }) async {
    installCalls.add((filePath: filePath, asset: asset));
    if (onInstall case final onInstall?) return onInstall();
    return installResult;
  }

  @override
  Future<void> openReleasePage(Uri url) async {
    releasePages.add(url);
  }

  @override
  UpdateSignatureVerifier get verifier => Ed25519UpdateSignatureVerifier();
}
