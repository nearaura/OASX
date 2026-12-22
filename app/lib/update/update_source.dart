import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:oasx/update/app_version.dart';
import 'package:oasx/update/update_models.dart';
import 'package:oasx/update/update_signature.dart';
import 'package:xml/xml.dart';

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

// Reads one platform feed over HTTPS; only URL, headers and format differ. 见 docs/release.md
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
    final httpClient = client ?? http.Client();
    try {
      final manifest = await _get(httpClient, feedUrl);
      if (requireManifestSignature || signatureUrl != null) {
        final signatureUri = signatureUrl;
        if (signatureUri == null) {
          throw const UpdateSourceException(
            UpdateSourceFailureKind.signature,
            'The feed requires a signature but no signature URL was configured.',
          );
        }
        final signature = utf8
            .decode(await _get(httpClient, signatureUri))
            .trim();
        final verified = await verifier.verify(manifest, signature);
        if (!verified) {
          throw const UpdateSourceException(
            UpdateSourceFailureKind.signature,
            'The update manifest signature does not match the release key.',
          );
        }
      }
      return switch (format) {
        UpdateFeedFormat.appcast => _parseAppcast(
          utf8.decode(manifest, allowMalformed: false),
          target,
        ),
        UpdateFeedFormat.releaseJson => _parseReleaseJson(manifest, target),
      };
    } on UpdateSourceException {
      rethrow;
    } on Object catch (error) {
      throw UpdateSourceException(
        UpdateSourceFailureKind.network,
        'Could not read the update source.',
        error,
      );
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

  UpdateSourceRelease? _parseAppcast(String source, UpdateTarget target) {
    final XmlDocument document;
    try {
      document = XmlDocument.parse(source);
    } on XmlParserException catch (error) {
      throw UpdateSourceException(
        UpdateSourceFailureKind.malformed,
        'The appcast is not valid XML.',
        error,
      );
    }
    final items = document.rootElement.descendants
        .whereType<XmlElement>()
        .where((element) => element.name.local == 'item');
    final releases = <UpdateSourceRelease>[];
    for (final item in items) {
      final enclosure = _first(item, 'enclosure');
      if (enclosure == null) continue;
      final shortVersion = _text(item, 'shortVersionString');
      final build = int.tryParse(_text(item, 'version') ?? '');
      final version = AppVersion.tryParse(shortVersion)?.withBuild(build);
      if (version == null || build == null) continue;

      final channel =
          UpdateChannel.tryParse(_text(item, 'channel')) ??
          UpdateChannel.stable;
      final platform =
          UpdatePlatform.tryParse(_text(item, 'platform')) ??
          UpdatePlatform.windows;
      final architecture =
          UpdateArchitecture.tryParse(_text(item, 'architecture')) ??
          UpdateArchitecture.x64;
      final sha256 = _text(item, 'sha256') ?? '';
      final signature = _attribute(enclosure, 'edSignature') ?? '';
      final urlText = enclosure.getAttribute('url');
      final length = int.tryParse(enclosure.getAttribute('length') ?? '');
      if (urlText == null || length == null || sha256.isEmpty) continue;
      if (version.build != build) continue;

      final asset = UpdateAsset(
        platform: platform,
        architecture: architecture,
        channel: channel,
        fileName: Uri.parse(urlText).pathSegments.last,
        url: feedUrl.resolve(urlText),
        size: length,
        sha256: sha256,
        signature: signature,
        sourceId: id,
        headers: headers,
      );
      if (!asset.isComplete || !target.matches(asset)) continue;
      if (target.channel == UpdateChannel.stable && version.isPreRelease) {
        continue;
      }
      final published = DateTime.tryParse(_text(item, 'publishedAt') ?? '');
      final releasePage = _text(item, 'link');
      releases.add(
        UpdateSourceRelease(
          release: UpdateRelease(
            version: version,
            notes: _text(item, 'description') ?? '',
            publishedAt: published,
            releasePage: releasePage == null ? null : Uri.tryParse(releasePage),
            sourceId: id,
          ),
          assets: [asset],
        ),
      );
    }
    if (releases.isEmpty) return null;
    releases.sort((a, b) => b.release.version.compareTo(a.release.version));
    return releases.first;
  }

  UpdateSourceRelease? _parseReleaseJson(
    List<int> source,
    UpdateTarget target,
  ) {
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(source));
    } on Object catch (error) {
      throw UpdateSourceException(
        UpdateSourceFailureKind.malformed,
        'The update manifest is not valid JSON.',
        error,
      );
    }
    if (decoded is! Map<String, Object?>) {
      throw const UpdateSourceException(
        UpdateSourceFailureKind.malformed,
        'The update manifest root must be an object.',
      );
    }
    final manifest = decoded;
    if (manifest['schema'] != 1) {
      throw const UpdateSourceException(
        UpdateSourceFailureKind.malformed,
        'This update manifest schema is not supported.',
      );
    }
    if (manifest['appId'] != expectedAppId) {
      throw const UpdateSourceException(
        UpdateSourceFailureKind.malformed,
        'This update manifest belongs to a different application.',
      );
    }
    final channelValue = manifest['channel'];
    final channel = UpdateChannel.tryParse(
      channelValue is String ? channelValue : null,
    );
    if (channel == null || channel != target.channel) return null;
    final versionValue = manifest['version'];
    final version = AppVersion.tryParse(
      versionValue is String ? versionValue : null,
    );
    final build = manifest['build'];
    if (version == null || build is! int) {
      throw const UpdateSourceException(
        UpdateSourceFailureKind.malformed,
        'The update manifest has no usable version or build number.',
      );
    }
    if (target.channel == UpdateChannel.stable && version.isPreRelease) {
      return null;
    }
    final assetsValue = manifest['assets'];
    if (assetsValue is! List<Object?>) {
      throw const UpdateSourceException(
        UpdateSourceFailureKind.malformed,
        'The update manifest has no assets list.',
      );
    }
    final assets = <UpdateAsset>[];
    for (final value in assetsValue) {
      if (value is! Map<String, Object?>) continue;
      final platform = UpdatePlatform.tryParse(value['platform'] as String?);
      final architecture = UpdateArchitecture.tryParse(
        value['architecture'] as String?,
      );
      final assetChannel =
          UpdateChannel.tryParse(value['channel'] as String?) ?? channel;
      final url = value['url'];
      final size = value['size'];
      final sha256 = value['sha256'];
      final signature = value['signature'];
      if (platform == null ||
          architecture == null ||
          url is! String ||
          size is! int ||
          sha256 is! String ||
          signature is! String) {
        continue;
      }
      final asset = UpdateAsset(
        platform: platform,
        architecture: architecture,
        channel: assetChannel,
        fileName:
            (value['fileName'] as String?) ??
            Uri.tryParse(url)?.pathSegments.lastOrNull ??
            'update',
        url: feedUrl.resolve(url),
        size: size,
        sha256: sha256,
        signature: signature,
        sourceId: id,
        headers: headers,
      );
      if (!asset.isComplete || !target.matches(asset)) continue;
      assets.add(asset);
    }
    if (assets.isEmpty) return null;
    final published = DateTime.tryParse(
      (manifest['publishedAt'] as String?) ?? '',
    );
    final releasePage = manifest['releasePage'];
    return UpdateSourceRelease(
      release: UpdateRelease(
        version: version.withBuild(build),
        notes: (manifest['notes'] as String?) ?? '',
        publishedAt: published,
        releasePage: releasePage is String ? Uri.tryParse(releasePage) : null,
        sourceId: id,
      ),
      assets: assets,
    );
  }

  static XmlElement? _first(XmlElement parent, String localName) {
    for (final child in parent.childElements) {
      if (child.name.local == localName) return child;
    }
    for (final descendant in parent.descendants.whereType<XmlElement>()) {
      if (descendant.name.local == localName) return descendant;
    }
    return null;
  }

  static String? _text(XmlElement parent, String localName) {
    final element = _first(parent, localName);
    final elementValue = element?.innerText.trim();
    if (elementValue != null && elementValue.isNotEmpty) {
      return elementValue;
    }
    for (final attribute in parent.attributes) {
      if (attribute.name.local != localName) continue;
      final value = attribute.value.trim();
      if (value.isNotEmpty) return value;
    }
    for (final descendant in parent.descendants.whereType<XmlElement>()) {
      for (final attribute in descendant.attributes) {
        if (attribute.name.local != localName) continue;
        final value = attribute.value.trim();
        if (value.isNotEmpty) return value;
      }
    }
    return null;
  }

  static String? _attribute(XmlElement element, String localName) {
    for (final attribute in element.attributes) {
      if (attribute.name.local == localName) {
        final value = attribute.value.trim();
        return value.isEmpty ? null : value;
      }
    }
    return null;
  }
}
