import 'dart:convert';

import 'package:oasx/update/app_version.dart';
import 'package:oasx/update/update_manifest.dart';
import 'package:oasx/update/update_models.dart';
import 'package:oasx/update/update_source.dart';
import 'package:xml/xml.dart';

final class WindowsAppcastParser implements UpdateManifestParser {
  const WindowsAppcastParser();

  @override
  UpdateSourceRelease? parse(UpdateManifestContext context) {
    final XmlDocument document;
    try {
      document = XmlDocument.parse(
        utf8.decode(context.document.manifest, allowMalformed: false),
      );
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
        url: context.feedUrl.resolve(urlText),
        size: length,
        sha256: sha256,
        signature: signature,
        sourceId: context.sourceId,
        headers: context.headers,
      );
      if (!asset.isComplete || !context.target.matches(asset)) continue;
      if (context.target.channel == UpdateChannel.stable &&
          version.isPreRelease) {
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
            sourceId: context.sourceId,
          ),
          assets: [asset],
        ),
      );
    }
    if (releases.isEmpty) return null;
    releases.sort((a, b) => b.release.version.compareTo(a.release.version));
    return releases.first;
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
