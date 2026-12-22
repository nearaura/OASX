import 'dart:io';

import 'package:flutter/services.dart';
import 'package:oasx/update/update_downloader.dart';
import 'package:oasx/update/update_feed_config.dart';
import 'package:oasx/update/update_models.dart';
import 'package:oasx/update/update_platform.dart';
import 'package:oasx/update/update_signature.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

final class AndroidUpdatePlatform implements AppUpdatePlatform {
  AndroidUpdatePlatform({
    UpdateFeedConfig? feedConfig,
    MethodChannel? channel,
    this.downloaderOverride,
    this.verifierOverride,
    this.downloadDirectoryPath,
  }) : feedConfig =
           feedConfig ??
           UpdateFeedConfig.fromEnvironment(UpdatePlatform.android),
       _channel = channel ?? const MethodChannel('oasx/update');

  final UpdateFeedConfig feedConfig;
  final UpdateDownloader? downloaderOverride;
  final UpdateSignatureVerifier? verifierOverride;
  final String? downloadDirectoryPath;
  final MethodChannel _channel;

  UpdateSignatureVerifier get _signatureVerifier =>
      verifierOverride ?? Ed25519UpdateSignatureVerifier();

  @override
  Future<AppUpdateInfo> inspect() async {
    final result =
        await _channel.invokeMapMethod<String, Object?>('inspect') ?? const {};
    final architecture =
        UpdateArchitecture.tryParse(result['architecture'] as String?) ??
        UpdateArchitecture.arm64;
    final canRequest = result['canRequestInstalls'] == true;
    final sources = feedConfig.createSources(_signatureVerifier);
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

  @override
  UpdateDownloader get downloader =>
      downloaderOverride ?? createPlatformUpdateDownloader();

  @override
  UpdateSignatureVerifier get verifier => _signatureVerifier;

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

  @override
  Future<void> openInstallPermission() async {
    final opened =
        await _channel.invokeMethod<bool>('openInstallPermission') ?? false;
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
        await _channel.invokeMapMethod<String, Object?>('install', {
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

  @override
  Future<void> openReleasePage(Uri url) async {
    final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!opened) throw StateError('Could not open the release page.');
  }
}
