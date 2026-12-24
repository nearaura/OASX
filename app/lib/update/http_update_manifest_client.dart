import 'package:http/http.dart' as http;
import 'package:oasx/update/update_manifest.dart';
import 'package:oasx/update/update_source.dart';

// Fetch one manifest and its optional detached signature; parsing and verification stay separate. 见 docs/release.md
final class HttpUpdateManifestClient {
  HttpUpdateManifestClient({
    required this.feedUrl,
    required this.headers,
    required this.requireManifestSignature,
    this.signatureUrl,
    this.client,
    this.timeout = const Duration(seconds: 20),
  });

  final Uri feedUrl;
  final Uri? signatureUrl;
  final Map<String, String> headers;
  final bool requireManifestSignature;
  final http.Client? client;
  final Duration timeout;

  Future<UpdateManifestDocument> fetch() async {
    final httpClient = client ?? http.Client();
    try {
      final manifest = await _get(httpClient, feedUrl);
      if (requireManifestSignature && signatureUrl == null) {
        throw const UpdateSourceException(
          UpdateSourceFailureKind.signature,
          'The feed requires a signature but no signature URL was configured.',
        );
      }
      final signature = signatureUrl == null
          ? null
          : await _get(httpClient, signatureUrl!);
      return UpdateManifestDocument(manifest: manifest, signature: signature);
    } finally {
      if (client == null) httpClient.close();
    }
  }

  Future<List<int>> _get(http.Client client, Uri uri) async {
    final response = await client.get(uri, headers: headers).timeout(timeout);
    if (response.statusCode != 200) {
      throw UpdateSourceException(
        UpdateSourceFailureKind.network,
        'The update source returned HTTP ${response.statusCode}.',
      );
    }
    return response.bodyBytes;
  }
}
