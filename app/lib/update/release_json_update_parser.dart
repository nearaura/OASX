import 'dart:convert';

import 'package:oasx/update/app_version.dart';
import 'package:oasx/update/update_manifest.dart';
import 'package:oasx/update/update_models.dart';
import 'package:oasx/update/update_source.dart';

final class AndroidReleaseJsonParser implements UpdateManifestParser {
  const AndroidReleaseJsonParser();

  @override
  UpdateSourceRelease? parse(UpdateManifestContext context) {
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(context.document.manifest));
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
    if (manifest['appId'] != context.expectedAppId) {
      throw const UpdateSourceException(
        UpdateSourceFailureKind.malformed,
        'This update manifest belongs to a different application.',
      );
    }
    final channelValue = manifest['channel'];
    final channel = UpdateChannel.tryParse(
      channelValue is String ? channelValue : null,
    );
    if (channel == null || channel != context.target.channel) return null;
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
    if (context.target.channel == UpdateChannel.stable &&
        version.isPreRelease) {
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
        url: context.feedUrl.resolve(url),
        size: size,
        sha256: sha256,
        signature: signature,
        sourceId: context.sourceId,
        headers: context.headers,
      );
      if (!asset.isComplete || !context.target.matches(asset)) continue;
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
        sourceId: context.sourceId,
      ),
      assets: assets,
    );
  }
}
