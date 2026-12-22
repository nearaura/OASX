import 'package:oasx/update/update_models.dart';
import 'package:oasx/update/update_signature.dart';

enum UpdateDownloadStage { downloading, verifying }

final class UpdateDownloadProgress {
  const UpdateDownloadProgress({
    required this.stage,
    required this.received,
    required this.total,
    required this.sourceId,
  });

  final UpdateDownloadStage stage;
  final int received;
  final int? total;
  final String sourceId;
}

enum UpdateDownloadFailureKind {
  network,
  unsupported,
  cancelled,
  sizeMismatch,
  hashMismatch,
  signatureMismatch,
  invalidFile,
}

final class UpdateDownloadException implements Exception {
  const UpdateDownloadException(this.kind, this.message, [this.cause]);

  final UpdateDownloadFailureKind kind;
  final String message;
  final Object? cause;

  @override
  String toString() => 'UpdateDownloadException($kind): $message';
}

final class UpdateDownloadCancelled extends UpdateDownloadException {
  const UpdateDownloadCancelled()
    : super(
        UpdateDownloadFailureKind.cancelled,
        'The update download was cancelled.',
      );
}

final class UpdateCancelToken {
  bool _cancelled = false;

  bool get isCancelled => _cancelled;

  void cancel() => _cancelled = true;
}

final class DownloadedUpdate {
  const DownloadedUpdate(this.asset, this.filePath, this.sha256);

  final UpdateAsset asset;
  final String filePath;
  final String sha256;
}

abstract interface class UpdateDownloader {
  Future<DownloadedUpdate> download({
    required List<UpdateAsset> assets,
    required String directory,
    required UpdateSignatureVerifier verifier,
    required UpdateCancelToken cancelToken,
    required void Function(UpdateDownloadProgress progress) onProgress,
  });
}
