import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/update/http_update_source.dart';
import 'package:oasx/update/update_feed_config.dart';
import 'package:oasx/update/update_models.dart';
import 'package:oasx/update/update_signature.dart';

void main() {
  test(
    'stable Windows falls back to the public appcast and detached signature',
    () {
      final config = UpdateFeedConfig.fromEnvironment(UpdatePlatform.windows);
      final endpoint = config.endpoints.single;

      expect(config.channel, UpdateChannel.stable);
      expect(endpoint.id, 'github');
      expect(
        endpoint.url.toString(),
        'https://github.com/nearaura/OASX/releases/latest/download/appcast.xml',
      );
      expect(
        endpoint.signatureUrl.toString(),
        'https://github.com/nearaura/OASX/releases/latest/download/appcast.xml.sig',
      );
      final source =
          config.createSources(Ed25519UpdateSignatureVerifier()).single
              as HttpUpdateSource;
      expect(source.feedUrl, endpoint.url);
      expect(source.signatureUrl, endpoint.signatureUrl);
      expect(source.requireManifestSignature, isTrue);
    },
  );

  test('stable Android falls back to the public release manifest', () {
    final config = UpdateFeedConfig.fromEnvironment(UpdatePlatform.android);
    final endpoint = config.endpoints.single;

    expect(config.channel, UpdateChannel.stable);
    expect(
      endpoint.url.toString(),
      'https://github.com/nearaura/OASX/releases/latest/download/release.json',
    );
    expect(
      endpoint.signatureUrl.toString(),
      'https://github.com/nearaura/OASX/releases/latest/download/release.json.sig',
    );
  });

  test('empty overrides do not create an empty URI', () {
    final config = UpdateFeedConfig.fromEnvironment(UpdatePlatform.windows);
    final endpoint = config.endpoints.single;

    expect(endpoint.url.isAbsolute, isTrue);
    expect(endpoint.signatureUrl.isAbsolute, isTrue);
  });
}
