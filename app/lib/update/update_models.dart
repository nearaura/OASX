import 'package:oasx/update/app_version.dart';

// OASX-frontend and OAS updates are both global; there is one OAS server per client. 见 docs/release.md
enum UpdateObject { oasx, oas }

enum UpdateChannel {
  stable('stable'),
  beta('beta');

  const UpdateChannel(this.wireName);

  final String wireName;

  static UpdateChannel? tryParse(String? value) {
    final normalized = value?.trim().toLowerCase();
    for (final channel in values) {
      if (channel.wireName == normalized) return channel;
    }
    return null;
  }
}

enum UpdatePlatform {
  windows('windows'),
  android('android'),
  macos('macos'),
  linux('linux'),
  ios('ios'),
  web('web');

  const UpdatePlatform(this.wireName);

  final String wireName;

  static UpdatePlatform? tryParse(String? value) {
    final normalized = value?.trim().toLowerCase();
    for (final platform in values) {
      if (platform.wireName == normalized) return platform;
    }
    return null;
  }
}

enum UpdateArchitecture {
  x64('x64'),
  arm64('arm64'),
  armv7('armv7'),
  ia32('ia32'),
  universal('universal');

  const UpdateArchitecture(this.wireName);

  final String wireName;

  static UpdateArchitecture? tryParse(String? value) {
    final normalized = value?.trim().toLowerCase();
    return switch (normalized) {
      'x64' || 'amd64' || 'x86_64' => UpdateArchitecture.x64,
      'arm64' || 'arm64-v8a' || 'aarch64' => UpdateArchitecture.arm64,
      'armv7' || 'armeabi-v7a' => UpdateArchitecture.armv7,
      'ia32' || 'x86' || 'i686' => UpdateArchitecture.ia32,
      'universal' => UpdateArchitecture.universal,
      _ => null,
    };
  }
}

final class UpdateTarget {
  const UpdateTarget({
    required this.platform,
    required this.architecture,
    required this.channel,
  });

  final UpdatePlatform platform;
  final UpdateArchitecture architecture;
  final UpdateChannel channel;

  String get id =>
      '${platform.wireName}/${architecture.wireName}/${channel.wireName}';

  bool matchesPlatform(UpdateAsset asset) =>
      asset.platform == platform && asset.channel == channel;

  bool matches(UpdateAsset asset) =>
      matchesPlatform(asset) && asset.architecture == architecture;

  @override
  bool operator ==(Object other) =>
      other is UpdateTarget &&
      other.platform == platform &&
      other.architecture == architecture &&
      other.channel == channel;

  @override
  int get hashCode => Object.hash(platform, architecture, channel);

  @override
  String toString() => id;
}

final class UpdateAsset {
  const UpdateAsset({
    required this.platform,
    required this.architecture,
    required this.channel,
    required this.fileName,
    required this.url,
    required this.size,
    required this.sha256,
    required this.signature,
    required this.sourceId,
    this.headers = const {},
  });

  final UpdatePlatform platform;
  final UpdateArchitecture architecture;
  final UpdateChannel channel;
  final String fileName;
  final Uri url;
  final int size;
  final String sha256;

  // Base64 Ed25519 signature over the whole artifact. 见 docs/release.md
  final String signature;
  final String sourceId;

  // Request headers for private beta feeds; never persisted or displayed. 见 docs/release.md
  final Map<String, String> headers;

  bool get isComplete =>
      size > 0 &&
      RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(sha256) &&
      signature.isNotEmpty;
}

final class UpdateRelease {
  const UpdateRelease({
    required this.version,
    required this.notes,
    required this.publishedAt,
    required this.releasePage,
    required this.sourceId,
  });

  final AppVersion version;
  final String notes;
  final DateTime? publishedAt;
  final Uri? releasePage;
  final String sourceId;

  int? get build => version.build;
}

// A selected release with artifact URLs ordered by source priority. 见 docs/release.md
final class UpdateCandidate {
  const UpdateCandidate({required this.release, required this.assets});

  final UpdateRelease release;
  final List<UpdateAsset> assets;

  AppVersion get version => release.version;

  UpdateAsset? get primaryAsset => assets.isEmpty ? null : assets.first;
}
