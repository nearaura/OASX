import 'package:oasx/update/update_downloader_contract.dart';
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

abstract interface class UpdateEnvironment {
  Future<AppUpdateInfo> inspect();
}

abstract interface class UpdateArtifactStorage {
  Future<String> downloadDirectory();

  Future<void> discardDownload(String filePath);
}

abstract interface class UpdateInstaller {
  Future<void> openInstallPermission();

  Future<UpdateInstallResult> install({
    required String filePath,
    required UpdateAsset asset,
    required UpdateRelease release,
  });
}

abstract interface class UpdateReleaseLauncher {
  Future<void> openReleasePage(Uri url);
}

// The platform is assembled from capabilities; downloader and signer are injected by the host. 见 docs/release.md
abstract interface class AppUpdatePlatform {
  UpdateEnvironment get environment;

  UpdateArtifactStorage get artifacts;

  UpdateInstaller get installer;

  UpdateReleaseLauncher get launcher;

  UpdateDownloader get downloader;

  UpdateSignatureVerifier get verifier;
}
