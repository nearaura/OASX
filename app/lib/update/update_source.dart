import 'package:oasx/update/update_models.dart';

enum UpdateSourceFailureKind { network, malformed, unsupported, signature }

final class UpdateSourceException implements Exception {
  const UpdateSourceException(this.kind, this.message, [this.cause]);

  final UpdateSourceFailureKind kind;
  final String message;
  final Object? cause;

  @override
  String toString() => 'UpdateSourceException($kind): $message';
}

final class UpdateSourceRelease {
  const UpdateSourceRelease({required this.release, required this.assets});

  final UpdateRelease release;
  final List<UpdateAsset> assets;
}

abstract interface class AppUpdateSource {
  String get id;

  Future<UpdateSourceRelease?> fetch(UpdateTarget target);
}

enum UpdateFeedFormat { appcast, releaseJson }
