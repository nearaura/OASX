import 'package:http/http.dart' as http;
import 'package:oasx/update/appcast_update_parser.dart';
import 'package:oasx/update/http_update_manifest_client.dart';
import 'package:oasx/update/release_json_update_parser.dart';
import 'package:oasx/update/update_manifest.dart';
import 'package:oasx/update/update_manifest_signature_verifier.dart';
import 'package:oasx/update/update_models.dart';
import 'package:oasx/update/update_signature.dart';
import 'package:oasx/update/update_source.dart';

// Composes transport, signature verification and the platform manifest parser. 见 docs/release.md
final class HttpUpdateSource implements AppUpdateSource {
  HttpUpdateSource({
    required this.id,
    required this.feedUrl,
    required this.format,
    required this.verifier,
    this.signatureUrl,
    this.expectedAppId = 'com.oas.oasx',
    this.headers = const {},
    this.requireManifestSignature = false,
    this.client,
    this.timeout = const Duration(seconds: 20),
  });

  @override
  final String id;
  final Uri feedUrl;
  final UpdateFeedFormat format;
  final UpdateSignatureVerifier verifier;
  final Uri? signatureUrl;
  final String expectedAppId;
  final Map<String, String> headers;
  final bool requireManifestSignature;
  final Duration timeout;
  final http.Client? client;

  @override
  Future<UpdateSourceRelease?> fetch(UpdateTarget target) async {
    try {
      final document = await HttpUpdateManifestClient(
        feedUrl: feedUrl,
        signatureUrl: signatureUrl,
        headers: headers,
        requireManifestSignature: requireManifestSignature,
        client: client,
        timeout: timeout,
      ).fetch();
      if (requireManifestSignature || signatureUrl != null) {
        await UpdateManifestSignatureVerifier(verifier).verify(document);
      }
      final parser = switch (format) {
        UpdateFeedFormat.appcast => const WindowsAppcastParser(),
        UpdateFeedFormat.releaseJson => const AndroidReleaseJsonParser(),
      };
      return parser.parse(
        UpdateManifestContext(
          document: document,
          target: target,
          feedUrl: feedUrl,
          sourceId: id,
          headers: headers,
          expectedAppId: expectedAppId,
        ),
      );
    } on UpdateSourceException {
      rethrow;
    } on Object catch (error) {
      throw UpdateSourceException(
        UpdateSourceFailureKind.network,
        'Could not read the update source.',
        error,
      );
    }
  }
}
