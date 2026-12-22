import 'package:oasx/update/update_downloader.dart';
import 'package:oasx/update/update_models.dart';
import 'package:oasx/update/update_signature.dart';
import 'package:oasx/update/update_source.dart';

final class AppUpdateInfo {
  const AppUpdateInfo({
    required this.checkable,
    this.target,
    this.canRequestInstallPermission = true,
    this.installPermissionRequired = false,
    this.freeBytes,
    this.sources = const [],
  });

  final bool checkable;
  final UpdateTarget? target;
  final bool canRequestInstallPermission;
  final bool installPermissionRequired;
  final int? freeBytes;
  final List<AppUpdateSource> sources;
}

enum UpdateInstallStatus {
  installed,
  restarting,
  permissionRequired,
  cancelled,
  failed,
  unknown,
  unsupported,
}

final class UpdateInstallResult {
  const UpdateInstallResult(this.status, {this.message});

  final UpdateInstallStatus status;
  final String? message;
}

abstract interface class AppUpdatePlatform {
  Future<AppUpdateInfo> inspect();

  UpdateDownloader get downloader;

  UpdateSignatureVerifier get verifier;

  Future<String> downloadDirectory();

  Future<void> discardDownload(String filePath);

  Future<void> openInstallPermission();

  Future<UpdateInstallResult> install({
    required String filePath,
    required UpdateAsset asset,
    required UpdateRelease release,
  });

  Future<void> openReleasePage(Uri url);
}

final class UnsupportedUpdatePlatform implements AppUpdatePlatform {
  const UnsupportedUpdatePlatform();

  @override
  Future<AppUpdateInfo> inspect() async =>
      const AppUpdateInfo(checkable: false);

  @override
  UpdateDownloader get downloader => createPlatformUpdateDownloader();

  @override
  UpdateSignatureVerifier get verifier => Ed25519UpdateSignatureVerifier();

  @override
  Future<String> downloadDirectory() => throw UnsupportedError(
    'This platform does not download update packages.',
  );

  @override
  Future<void> discardDownload(String filePath) async {}

  @override
  Future<void> openInstallPermission() async {}

  @override
  Future<UpdateInstallResult> install({
    required String filePath,
    required UpdateAsset asset,
    required UpdateRelease release,
  }) async => const UpdateInstallResult(UpdateInstallStatus.unsupported);

  @override
  Future<void> openReleasePage(Uri url) async {}
}
