import 'dart:io';

import 'package:flutter/services.dart';
import 'package:oasx/platform/update/update_downloader.dart';
import 'package:oasx/update/update_downloader_contract.dart';
import 'package:oasx/update/update_feed_config.dart';
import 'package:oasx/update/update_models.dart';
import 'package:oasx/update/update_platform.dart';
import 'package:oasx/update/update_signature.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

final class AndroidUpdatePlatform implements AppUpdatePlatform {
  factory AndroidUpdatePlatform({
    UpdateFeedConfig? feedConfig,
    MethodChannel? channel,
    UpdateDownloader? downloaderOverride,
    UpdateSignatureVerifier? verifierOverride,
    String? downloadDirectoryPath,
  }) {
    final resolvedChannel = channel ?? const MethodChannel('oasx/update');
    final resolvedVerifier =
        verifierOverride ?? Ed25519UpdateSignatureVerifier();
    final storage = _AndroidUpdateArtifactStorage(downloadDirectoryPath);
    return AndroidUpdatePlatform._(
      environment: _AndroidUpdateEnvironment(
        feedConfig:
            feedConfig ??
            UpdateFeedConfig.fromEnvironment(UpdatePlatform.android),
        channel: resolvedChannel,
        verifier: resolvedVerifier,
      ),
      artifacts: storage,
      installer: _AndroidUpdateInstaller(resolvedChannel),
      launcher: const _AndroidUpdateLauncher(),
      downloader: downloaderOverride ?? createPlatformUpdateDownloader(),
      verifier: resolvedVerifier,
    );
  }

  AndroidUpdatePlatform._({
    required this.environment,
    required this.artifacts,
    required this.installer,
    required this.launcher,
    required this.downloader,
    required this.verifier,
  });

  @override
  final UpdateEnvironment environment;

  @override
  final UpdateArtifactStorage artifacts;

  @override
  final UpdateInstaller installer;

  @override
  final UpdateReleaseLauncher launcher;

  @override
  final UpdateDownloader downloader;

  @override
  final UpdateSignatureVerifier verifier;
}

final class _AndroidUpdateEnvironment implements UpdateEnvironment {
  const _AndroidUpdateEnvironment({
    required this.feedConfig,
    required this.channel,
    required this.verifier,
  });

  final UpdateFeedConfig feedConfig;
  final MethodChannel channel;
  final UpdateSignatureVerifier verifier;

  @override
  Future<AppUpdateInfo> inspect() async {
    final result =
        await channel.invokeMapMethod<String, Object?>('inspect') ?? const {};
    final architecture =
        UpdateArchitecture.tryParse(result['architecture'] as String?) ??
        UpdateArchitecture.arm64;
    final canRequest = result['canRequestInstalls'] == true;
    final sources = feedConfig.createSources(verifier);
    return AppUpdateInfo(
      checkable: sources.isNotEmpty,
      target: UpdateTarget(
        platform: UpdatePlatform.android,
        architecture: architecture,
        channel: feedConfig.channel,
      ),
      canRequestInstallPermission: true,
      installPermissionRequired: !canRequest,
      freeBytes: result['freeBytes'] is int
          ? result['freeBytes']! as int
          : int.tryParse('${result['freeBytes']}'),
      sources: sources,
    );
  }
}

final class _AndroidUpdateArtifactStorage implements UpdateArtifactStorage {
  const _AndroidUpdateArtifactStorage(this.downloadDirectoryPath);

  final String? downloadDirectoryPath;

  @override
  Future<String> downloadDirectory() async {
    if (downloadDirectoryPath case final path?) return path;
    final support = await getApplicationSupportDirectory();
    final directory = Directory(p.join(support.path, 'updates'));
    await directory.create(recursive: true);
    return directory.path;
  }

  @override
  Future<void> discardDownload(String filePath) async {
    final directory = await downloadDirectory();
    final normalizedDirectory = p.normalize(p.absolute(directory));
    final normalizedFile = p.normalize(p.absolute(filePath));
    if (!p.equals(normalizedDirectory, normalizedFile) &&
        !p.isWithin(normalizedDirectory, normalizedFile)) {
      return;
    }
    final file = File(filePath);
    try {
      if (await file.exists()) await file.delete();
    } on FileSystemException {
      // The next install attempt or app launch can retry the cleanup. 见 docs/release.md
    }
  }
}

final class _AndroidUpdateInstaller implements UpdateInstaller {
  const _AndroidUpdateInstaller(this.channel);

  final MethodChannel channel;

  @override
  Future<void> openInstallPermission() async {
    final opened =
        await channel.invokeMethod<bool>('openInstallPermission') ?? false;
    if (!opened) {
      throw StateError('This device has no install permission page.');
    }
  }

  @override
  Future<UpdateInstallResult> install({
    required String filePath,
    required UpdateAsset asset,
    required UpdateRelease release,
  }) async {
    final result =
        await channel.invokeMapMethod<String, Object?>('install', {
          'path': filePath,
          'expectedVersionName': release.version.name,
          'expectedVersionCode': release.version.build,
        }) ??
        const {};
    final status = result['status'];
    final message = result['message'] as String?;
    return switch (status) {
      'installed' || 'success' => UpdateInstallResult(
        UpdateInstallStatus.installed,
        message: message,
      ),
      'cancelled' || 'aborted' => UpdateInstallResult(
        UpdateInstallStatus.cancelled,
        message: message,
      ),
      'permissionRequired' => UpdateInstallResult(
        UpdateInstallStatus.permissionRequired,
        message: message,
      ),
      'failed' ||
      'signature' ||
      'downgrade' ||
      'invalid' ||
      'storage' ||
      'blocked' ||
      'conflict' ||
      'incompatible' => UpdateInstallResult(
        UpdateInstallStatus.failed,
        message: message,
      ),
      _ => UpdateInstallResult(UpdateInstallStatus.unknown, message: message),
    };
  }
}

final class _AndroidUpdateLauncher implements UpdateReleaseLauncher {
  const _AndroidUpdateLauncher();

  @override
  Future<void> openReleasePage(Uri url) async {
    final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!opened) throw StateError('Could not open the release page.');
  }
}
