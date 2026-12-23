import 'package:oasx/update/update_downloader_contract.dart';
import 'package:oasx/update/update_models.dart';
import 'package:oasx/update/update_signature.dart';

UpdateDownloader createPlatformUpdateDownloader() =>
    const UnsupportedUpdateDownloader();

final class UnsupportedUpdateDownloader implements UpdateDownloader {
  const UnsupportedUpdateDownloader();

  @override
  Future<DownloadedUpdate> download({
    required List<UpdateAsset> assets,
    required String directory,
    required UpdateSignatureVerifier verifier,
    required UpdateCancelToken cancelToken,
    required void Function(UpdateDownloadProgress progress) onProgress,
  }) => throw const UpdateDownloadException(
    UpdateDownloadFailureKind.unsupported,
    'This platform does not download update packages.',
  );
}
