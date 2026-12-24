import 'package:oasx/update/update_models.dart';
import 'package:oasx/update/update_source.dart';

final class UpdateManifestDocument {
  const UpdateManifestDocument({required this.manifest, this.signature});

  final List<int> manifest;
  final List<int>? signature;
}

final class UpdateManifestContext {
  const UpdateManifestContext({
    required this.document,
    required this.target,
    required this.feedUrl,
    required this.sourceId,
    required this.headers,
    required this.expectedAppId,
  });

  final UpdateManifestDocument document;
  final UpdateTarget target;
  final Uri feedUrl;
  final String sourceId;
  final Map<String, String> headers;
  final String expectedAppId;
}

abstract interface class UpdateManifestParser {
  UpdateSourceRelease? parse(UpdateManifestContext context);
}
