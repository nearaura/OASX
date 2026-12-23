import 'package:oasx/update/http_update_source.dart';
import 'package:oasx/update/update_models.dart';
import 'package:oasx/update/update_signature.dart';
import 'package:oasx/update/update_source.dart';

const _channelName = String.fromEnvironment(
  'OASX_UPDATE_CHANNEL',
  defaultValue: 'stable',
);
const _feedUrlOverride = String.fromEnvironment('OASX_UPDATE_FEED_URL');
const _signatureUrlOverride = String.fromEnvironment(
  'OASX_UPDATE_SIGNATURE_URL',
);
const _mirrorFeedUrls = String.fromEnvironment('OASX_MIRROR_FEED_URLS');
const _betaFeedUrl = String.fromEnvironment('OASX_BETA_FEED_URL');
const _betaSignatureUrl = String.fromEnvironment('OASX_BETA_SIGNATURE_URL');
const _betaToken = String.fromEnvironment('OASX_BETA_TOKEN');

final class UpdateFeedEndpoint {
  const UpdateFeedEndpoint({
    required this.id,
    required this.url,
    required this.signatureUrl,
    this.headers = const {},
  });

  final String id;
  final Uri url;
  final Uri signatureUrl;
  final Map<String, String> headers;
}

// Public feeds first, then explicitly configured mirrors; beta uses only its own feed. 见 docs/release.md
final class UpdateFeedConfig {
  const UpdateFeedConfig({
    required this.channel,
    required this.platform,
    required this.endpoints,
  });

  final UpdateChannel channel;
  final UpdatePlatform platform;
  final List<UpdateFeedEndpoint> endpoints;

  List<AppUpdateSource> createSources(
    UpdateSignatureVerifier verifier, {
    String expectedAppId = 'com.oas.oasx',
  }) {
    final format = platform == UpdatePlatform.windows
        ? UpdateFeedFormat.appcast
        : UpdateFeedFormat.releaseJson;
    return [
      for (final endpoint in endpoints)
        HttpUpdateSource(
          id: endpoint.id,
          feedUrl: endpoint.url,
          format: format,
          verifier: verifier,
          signatureUrl: endpoint.signatureUrl,
          expectedAppId: expectedAppId,
          headers: endpoint.headers,
          requireManifestSignature: true,
        ),
    ];
  }

  static UpdateFeedConfig fromEnvironment(UpdatePlatform platform) {
    final channel =
        UpdateChannel.tryParse(_channelName) ?? UpdateChannel.stable;
    final endpoints = <UpdateFeedEndpoint>[];
    if (channel == UpdateChannel.beta) {
      final beta = _optionalUri(_betaFeedUrl);
      if (beta != null) {
        endpoints.add(
          UpdateFeedEndpoint(
            id: 'beta',
            url: beta,
            signatureUrl: _signatureOrDerived(
              _optionalUri(_betaSignatureUrl),
              beta,
            ),
            headers: _betaToken.isEmpty
                ? const {}
                : {'Authorization': 'Bearer $_betaToken'},
          ),
        );
      }
      return UpdateFeedConfig(
        channel: channel,
        platform: platform,
        endpoints: endpoints,
      );
    }

    final primary = switch (platform) {
      UpdatePlatform.windows => Uri.parse(
        'https://github.com/nearaura/OASX/releases/latest/download/appcast.xml',
      ),
      UpdatePlatform.android => Uri.parse(
        'https://github.com/nearaura/OASX/releases/latest/download/release.json',
      ),
      _ => throw ArgumentError.value(platform),
    };
    final override = _optionalUri(_feedUrlOverride);
    final feed = override ?? primary;
    endpoints.add(
      UpdateFeedEndpoint(
        id: 'github',
        url: feed,
        signatureUrl: _signatureOrDerived(
          _optionalUri(_signatureUrlOverride),
          feed,
        ),
      ),
    );
    var mirrorIndex = 0;
    for (final raw
        in _mirrorFeedUrls
            .split(',')
            .map((value) => value.trim())
            .where((value) => value.isNotEmpty)) {
      final parts = raw.split('|');
      final url = _optionalUri(parts.first);
      if (url == null) continue;
      mirrorIndex++;
      endpoints.add(
        UpdateFeedEndpoint(
          id: 'mirror-$mirrorIndex',
          url: url,
          signatureUrl: _signatureOrDerived(
            parts.length > 1 ? _optionalUri(parts[1]) : null,
            url,
          ),
        ),
      );
    }
    return UpdateFeedConfig(
      channel: channel,
      platform: platform,
      endpoints: endpoints,
    );
  }

  static Uri? _optionalUri(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : Uri.tryParse(trimmed);
  }

  static Uri _signatureOrDerived(Uri? explicit, Uri feed) {
    if (explicit != null) return explicit;
    return feed.replace(path: '${feed.path}.sig');
  }
}
