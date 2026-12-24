import 'dart:convert';

import 'package:oasx/update/app_version.dart';

final class PendingInstall {
  const PendingInstall({
    required this.version,
    required this.filePath,
    required this.assetFileName,
    required this.startedAt,
  });

  final AppVersion version;
  final String filePath;
  final String assetFileName;
  final DateTime startedAt;

  Map<String, Object?> toJson() => {
    'version': version.toString(),
    'filePath': filePath,
    'assetFileName': assetFileName,
    'startedAt': startedAt.toUtc().toIso8601String(),
  };

  static PendingInstall? fromJson(Object? value) {
    if (value is! Map<String, Object?>) return null;
    final versionValue = value['version'];
    final version = AppVersion.tryParse(
      versionValue is String ? versionValue : null,
    );
    final filePath = value['filePath'];
    final assetFileName = value['assetFileName'];
    final startedAt = value['startedAt'];
    if (version == null ||
        filePath is! String ||
        assetFileName is! String ||
        startedAt is! String) {
      return null;
    }
    final time = DateTime.tryParse(startedAt);
    if (time == null) return null;
    return PendingInstall(
      version: version,
      filePath: filePath,
      assetFileName: assetFileName,
      startedAt: time,
    );
  }
}

final class AppUpdatePreferences {
  const AppUpdatePreferences({
    this.autoCheck = true,
    this.ignoredVersion,
    this.lastCheckAt,
    this.lastCheckSucceeded = false,
    this.pendingInstall,
  });

  static const storageKey = 'oasx.update.preferences';

  final bool autoCheck;
  final AppVersion? ignoredVersion;
  final DateTime? lastCheckAt;
  final bool lastCheckSucceeded;
  final PendingInstall? pendingInstall;

  AppUpdatePreferences copyWith({
    bool? autoCheck,
    AppVersion? ignoredVersion,
    bool clearIgnoredVersion = false,
    DateTime? lastCheckAt,
    bool? lastCheckSucceeded,
    PendingInstall? pendingInstall,
    bool clearPendingInstall = false,
  }) => AppUpdatePreferences(
    autoCheck: autoCheck ?? this.autoCheck,
    ignoredVersion: clearIgnoredVersion
        ? null
        : ignoredVersion ?? this.ignoredVersion,
    lastCheckAt: lastCheckAt ?? this.lastCheckAt,
    lastCheckSucceeded: lastCheckSucceeded ?? this.lastCheckSucceeded,
    pendingInstall: clearPendingInstall
        ? null
        : pendingInstall ?? this.pendingInstall,
  );

  Map<String, Object?> toJson() => {
    'version': 1,
    'autoCheck': autoCheck,
    'ignoredVersion': ignoredVersion?.toString(),
    'lastCheckAt': lastCheckAt?.toUtc().toIso8601String(),
    'lastCheckSucceeded': lastCheckSucceeded,
    'pendingInstall': pendingInstall?.toJson(),
  };

  static AppUpdatePreferences fromJson(Map<String, Object?> json) {
    final lastCheckAt = json['lastCheckAt'];
    final ignored = json['ignoredVersion'];
    final autoCheck = json['autoCheck'];
    final lastCheckSucceeded = json['lastCheckSucceeded'];
    return AppUpdatePreferences(
      autoCheck: autoCheck is bool ? autoCheck : true,
      ignoredVersion: AppVersion.tryParse(ignored is String ? ignored : null),
      lastCheckAt: lastCheckAt is String
          ? DateTime.tryParse(lastCheckAt)
          : null,
      lastCheckSucceeded: lastCheckSucceeded is bool && lastCheckSucceeded,
      pendingInstall: PendingInstall.fromJson(json['pendingInstall']),
    );
  }

  static AppUpdatePreferences decode(String source) {
    try {
      final value = jsonDecode(source);
      if (value is Map<String, Object?>) return fromJson(value);
    } on FormatException {
      // Fall through to defaults; the next write replaces a corrupt record. 见 docs/release.md
    }
    return const AppUpdatePreferences();
  }
}
