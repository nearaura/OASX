import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/update/appcast_update_parser.dart';
import 'package:oasx/update/release_json_update_parser.dart';
import 'package:oasx/update/update_manifest.dart';
import 'package:oasx/update/update_models.dart';

const _sha256 =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

UpdateManifestContext _context(
  String source,
  UpdateTarget target, {
  Map<String, String> headers = const {},
}) => UpdateManifestContext(
  document: UpdateManifestDocument(manifest: utf8.encode(source)),
  target: target,
  feedUrl: Uri.parse('https://example.test/feed.xml'),
  sourceId: 'github',
  headers: headers,
  expectedAppId: 'com.oas.oasx',
);

void main() {
  test('Windows appcast parser selects the matching stable asset', () {
    const target = UpdateTarget(
      platform: UpdatePlatform.windows,
      architecture: UpdateArchitecture.x64,
      channel: UpdateChannel.stable,
    );
    const source =
        '''
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <item>
      <link>https://example.test/releases/v1.2.0</link>
      <description>Windows notes</description>
      <sparkle:version>202612231430</sparkle:version>
      <sparkle:shortVersionString>1.2.0</sparkle:shortVersionString>
      <sparkle:channel>stable</sparkle:channel>
      <sparkle:platform>windows</sparkle:platform>
      <sparkle:architecture>x64</sparkle:architecture>
      <sparkle:sha256>$_sha256</sparkle:sha256>
      <sparkle:publishedAt>2026-12-23T06:00:00Z</sparkle:publishedAt>
      <enclosure url="oasx_v1.2.0_windows.zip" length="1024"
        type="application/zip" sparkle:edSignature="c2ln"/>
    </item>
  </channel>
</rss>
''';

    final release = const WindowsAppcastParser().parse(
      _context(source, target),
    );

    expect(release, isNotNull);
    expect(release!.release.version.toString(), '1.2.0+202612231430');
    expect(release.release.notes, 'Windows notes');
    expect(
      release.release.releasePage,
      Uri.parse('https://example.test/releases/v1.2.0'),
    );
    expect(release.assets.single.fileName, 'oasx_v1.2.0_windows.zip');
    expect(
      release.assets.single.url,
      Uri.parse('https://example.test/oasx_v1.2.0_windows.zip'),
    );
    expect(release.assets.single.sourceId, 'github');
  });

  test('Android release parser selects the matching asset and channel', () {
    const target = UpdateTarget(
      platform: UpdatePlatform.android,
      architecture: UpdateArchitecture.arm64,
      channel: UpdateChannel.stable,
    );
    final source = jsonEncode({
      'schema': 1,
      'appId': 'com.oas.oasx',
      'channel': 'stable',
      'version': '1.2.0',
      'build': 202612231430,
      'notes': 'Android notes',
      'publishedAt': '2026-12-23T06:00:00Z',
      'releasePage': 'https://example.test/releases/v1.2.0',
      'assets': [
        {
          'platform': 'android',
          'architecture': 'arm64',
          'channel': 'stable',
          'url': 'oasx_v1.2.0_arm64-v8a.apk',
          'fileName': 'oasx_v1.2.0_arm64-v8a.apk',
          'size': 2048,
          'sha256': _sha256,
          'signature': 'c2ln',
        },
      ],
    });

    final release = const AndroidReleaseJsonParser().parse(
      _context(source, target, headers: const {'Authorization': 'Bearer test'}),
    );

    expect(release, isNotNull);
    expect(release!.release.version.toString(), '1.2.0+202612231430');
    expect(release.assets.single.fileName, 'oasx_v1.2.0_arm64-v8a.apk');
    expect(release.assets.single.headers, {'Authorization': 'Bearer test'});
    expect(
      release.assets.single.url,
      Uri.parse('https://example.test/oasx_v1.2.0_arm64-v8a.apk'),
    );
  });

  test('Android release parser ignores another channel', () {
    const target = UpdateTarget(
      platform: UpdatePlatform.android,
      architecture: UpdateArchitecture.arm64,
      channel: UpdateChannel.beta,
    );
    final source = jsonEncode({
      'schema': 1,
      'appId': 'com.oas.oasx',
      'channel': 'stable',
      'version': '1.2.0',
      'build': 202612231430,
      'assets': const [],
    });

    expect(
      const AndroidReleaseJsonParser().parse(_context(source, target)),
      isNull,
    );
  });
}
