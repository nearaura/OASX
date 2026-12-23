import 'package:oasx/platform/update/update_downloader_stub.dart';
import 'package:oasx/update/update_downloader_contract.dart';
import 'package:oasx/update/update_models.dart';
import 'package:oasx/update/update_platform.dart';
import 'package:oasx/update/update_signature.dart';

AppUpdatePlatform createUnsupportedUpdatePlatform() {
  return UnsupportedUpdatePlatform(
    downloader: const UnsupportedUpdateDownloader(),
    verifier: Ed25519UpdateSignatureVerifier(),
  );
}

final class UnsupportedUpdatePlatform implements AppUpdatePlatform {
  const UnsupportedUpdatePlatform({
    required this.downloader,
    required this.verifier,
  });

  @override
  final UpdateDownloader downloader;

  @override
  final UpdateSignatureVerifier verifier;

  @override
  UpdateEnvironment get environment => const _UnsupportedEnvironment();

  @override
  UpdateArtifactStorage get artifacts => const _UnsupportedArtifactStorage();

  @override
  UpdateInstaller get installer => const _UnsupportedInstaller();

  @override
  UpdateReleaseLauncher get launcher => const _UnsupportedLauncher();
}

final class _UnsupportedEnvironment implements UpdateEnvironment {
  const _UnsupportedEnvironment();

  @override
  Future<AppUpdateInfo> inspect() async =>
      const AppUpdateInfo(checkable: false);
}

final class _UnsupportedArtifactStorage implements UpdateArtifactStorage {
  const _UnsupportedArtifactStorage();

  @override
  Future<String> downloadDirectory() => throw UnsupportedError(
    'This platform does not download update packages.',
  );

  @override
  Future<void> discardDownload(String filePath) async {}
}

final class _UnsupportedInstaller implements UpdateInstaller {
  const _UnsupportedInstaller();

  @override
  Future<void> openInstallPermission() async {}

  @override
  Future<UpdateInstallResult> install({
    required String filePath,
    required UpdateAsset asset,
    required UpdateRelease release,
  }) async => const UpdateInstallResult(UpdateInstallStatus.unsupported);
}

final class _UnsupportedLauncher implements UpdateReleaseLauncher {
  const _UnsupportedLauncher();

  @override
  Future<void> openReleasePage(Uri url) async {}
}
