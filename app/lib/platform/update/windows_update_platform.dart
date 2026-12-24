import 'dart:async';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:oasx/platform/update/update_downloader.dart';
import 'package:oasx/update/update_downloader_contract.dart';
import 'package:oasx/update/update_feed_config.dart';
import 'package:oasx/update/update_models.dart';
import 'package:oasx/update/update_platform.dart';
import 'package:oasx/update/update_signature.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

final class WindowsUpdatePlatform implements AppUpdatePlatform {
  factory WindowsUpdatePlatform({
    UpdateFeedConfig? feedConfig,
    UpdateDownloader? downloaderOverride,
    UpdateSignatureVerifier? verifierOverride,
    String? downloadDirectoryPath,
    bool exitAfterInstall = true,
    String? executablePath,
    Future<int?> Function(String path)? freeSpaceReader,
  }) {
    final resolvedVerifier =
        verifierOverride ?? Ed25519UpdateSignatureVerifier();
    final storage = _WindowsUpdateArtifactStorage(downloadDirectoryPath);
    return WindowsUpdatePlatform._(
      environment: _WindowsUpdateEnvironment(
        feedConfig:
            feedConfig ??
            UpdateFeedConfig.fromEnvironment(UpdatePlatform.windows),
        verifier: resolvedVerifier,
        storage: storage,
        freeSpaceReader: freeSpaceReader,
      ),
      artifacts: storage,
      installer: _WindowsUpdateInstaller(
        storage: storage,
        exitAfterInstall: exitAfterInstall,
        executablePath: executablePath,
      ),
      launcher: const _WindowsUpdateLauncher(),
      downloader: downloaderOverride ?? createPlatformUpdateDownloader(),
      verifier: resolvedVerifier,
    );
  }

  WindowsUpdatePlatform._({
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

final class _WindowsUpdateEnvironment implements UpdateEnvironment {
  const _WindowsUpdateEnvironment({
    required this.feedConfig,
    required this.verifier,
    required this.storage,
    required this.freeSpaceReader,
  });

  final UpdateFeedConfig feedConfig;
  final UpdateSignatureVerifier verifier;
  final _WindowsUpdateArtifactStorage storage;
  final Future<int?> Function(String path)? freeSpaceReader;

  @override
  Future<AppUpdateInfo> inspect() async {
    final sources = feedConfig.createSources(verifier);
    final free = Platform.isWindows ? await _readFreeSpace() : null;
    return AppUpdateInfo(
      checkable: Platform.isWindows && sources.isNotEmpty,
      target: UpdateTarget(
        platform: UpdatePlatform.windows,
        architecture: UpdateArchitecture.x64,
        channel: feedConfig.channel,
      ),
      freeBytes: free,
      sources: sources,
    );
  }

  Future<int?> _readFreeSpace() async {
    final reader = freeSpaceReader;
    try {
      final directory = await storage.downloadDirectory();
      if (reader != null) return await reader(directory);
      final escaped = directory.replaceAll("'", "''");
      final result = await Process.run('powershell.exe', [
        '-NoProfile',
        '-NonInteractive',
        '-Command',
        "(Get-Item -LiteralPath '$escaped').PSDrive.Free",
      ]).timeout(const Duration(seconds: 5));
      if (result.exitCode != 0) return null;
      return int.tryParse(result.stdout.toString().trim());
    } on Object {
      return null;
    }
  }
}

final class _WindowsUpdateArtifactStorage implements UpdateArtifactStorage {
  const _WindowsUpdateArtifactStorage(this.downloadDirectoryPath);

  final String? downloadDirectoryPath;

  @override
  Future<String> downloadDirectory() async {
    if (downloadDirectoryPath case final path?) {
      await Directory(path).create(recursive: true);
      return path;
    }
    final support = await getApplicationSupportDirectory();
    final directory = Directory(p.join(support.path, 'updates'));
    await directory.create(recursive: true);
    return directory.path;
  }

  @override
  Future<void> discardDownload(String filePath) async {
    final directory = await downloadDirectory();
    if (!_contains(directory, filePath)) return;
    final file = File(filePath);
    try {
      if (await file.exists()) await file.delete();
    } on FileSystemException {
      // The next install attempt or app launch can retry the cleanup. 见 docs/release.md
    }
  }

  bool _contains(String directory, String filePath) {
    final normalizedDirectory = p.normalize(p.absolute(directory));
    final normalizedFile = p.normalize(p.absolute(filePath));
    return p.equals(normalizedDirectory, normalizedFile) ||
        p.isWithin(normalizedDirectory, normalizedFile);
  }
}

final class _WindowsUpdateInstaller implements UpdateInstaller {
  const _WindowsUpdateInstaller({
    required this.storage,
    required this.exitAfterInstall,
    required this.executablePath,
  });

  final _WindowsUpdateArtifactStorage storage;
  final bool exitAfterInstall;
  final String? executablePath;

  @override
  Future<void> openInstallPermission() async {}

  @override
  Future<UpdateInstallResult> install({
    required String filePath,
    required UpdateAsset asset,
    required UpdateRelease release,
  }) async {
    final downloadDir = await storage.downloadDirectory();
    if (!storage._contains(downloadDir, filePath) ||
        !await File(filePath).exists()) {
      return const UpdateInstallResult(
        UpdateInstallStatus.failed,
        message: 'The downloaded update package is missing.',
      );
    }
    final staging = Directory(
      p.join(
        downloadDir,
        'staging-${release.version.toString().replaceAll('+', '_')}',
      ),
    );
    final executableName = p.basename(
      executablePath ?? Platform.resolvedExecutable,
    );
    try {
      if (await staging.exists()) await staging.delete(recursive: true);
      await staging.create(recursive: true);
      await extractFileToDisk(
        filePath,
        staging.path,
        verify: true,
        maxSize: asset.size * 4 + 64 * 1024 * 1024,
      );
      if (!await File(p.join(staging.path, executableName)).exists()) {
        await staging.delete(recursive: true);
        return const UpdateInstallResult(
          UpdateInstallStatus.failed,
          message: 'The archive does not contain the OASX executable.',
        );
      }
      final script = File(p.join(downloadDir, 'install-windows.ps1'));
      await script.writeAsString(_installerScript, flush: true);
      final target = File(executablePath ?? Platform.resolvedExecutable)
          .parent
          .path;
      final log = p.join(Directory.systemTemp.path, 'oasx-update.log');
      await Process.start('powershell.exe', [
        '-NoProfile',
        '-NonInteractive',
        '-ExecutionPolicy',
        'Bypass',
        '-WindowStyle',
        'Hidden',
        '-File',
        script.path,
        '-AppPid',
        '$pid',
        '-Source',
        staging.path,
        '-Target',
        target,
        '-ExeName',
        executableName,
        '-Log',
        log,
      ], workingDirectory: Directory.systemTemp.path);
    } on Object catch (error) {
      try {
        if (await staging.exists()) await staging.delete(recursive: true);
      } on FileSystemException {
        // The next launch can remove the staging directory. 见 docs/release.md
      }
      return UpdateInstallResult(
        UpdateInstallStatus.failed,
        message: error.toString(),
      );
    }
    if (exitAfterInstall) {
      Timer(const Duration(seconds: 1), () => exit(0));
    }
    return const UpdateInstallResult(UpdateInstallStatus.restarting);
  }
}

final class _WindowsUpdateLauncher implements UpdateReleaseLauncher {
  const _WindowsUpdateLauncher();

  @override
  Future<void> openReleasePage(Uri url) async {
    final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!opened) throw StateError('Could not open the release page.');
  }
}

const _installerScript = r'''
param(
  [int]$AppPid,
  [string]$Source,
  [string]$Target,
  [string]$ExeName,
  [string]$Log
)
$ErrorActionPreference = 'Stop'
function Write-UpdateLog([string]$Message) {
  try {
    Add-Content -LiteralPath $Log -Value ((Get-Date).ToString('o') + ' ' + $Message)
  } catch {
    # Logging must not decide whether the install succeeds.
  }
}
try {
  $deadline = (Get-Date).AddSeconds(60)
  while (Get-Process -Id $AppPid -ErrorAction SilentlyContinue) {
    if ((Get-Date) -gt $deadline) { throw 'Timed out waiting for OASX to exit.' }
    Start-Sleep -Milliseconds 200
  }
  $parent = Split-Path -Parent $Target
  $leaf = Split-Path -Leaf $Target
  $backup = Join-Path $parent ($leaf + '.oasx-old.' + (Get-Date -Format 'yyyyMMddHHmmss') + '.' + $PID)
  Rename-Item -LiteralPath $Target -NewName (Split-Path -Leaf $backup)
  try {
    New-Item -ItemType Directory -Path $Target -Force | Out-Null
    Get-ChildItem -LiteralPath $Source -Force | Copy-Item -Destination $Target -Recurse -Force
    $exe = Join-Path $Target $ExeName
    if (-not (Test-Path -LiteralPath $exe)) { throw 'The new executable is missing.' }
    Start-Process -FilePath $exe -WorkingDirectory $Target
    Write-UpdateLog ('Installed ' + $Source + ' to ' + $Target)
    Remove-Item -LiteralPath $backup -Recurse -Force -ErrorAction SilentlyContinue
  } catch {
    Write-UpdateLog ('Install failed: ' + $_.Exception.Message)
    if (Test-Path -LiteralPath $Target) {
      Remove-Item -LiteralPath $Target -Recurse -Force -ErrorAction SilentlyContinue
    }
    if (Test-Path -LiteralPath $backup) {
      Rename-Item -LiteralPath $backup -NewName $leaf
    }
    exit 1
  }
  Remove-Item -LiteralPath $Source -Recurse -Force -ErrorAction SilentlyContinue
  Remove-Item -LiteralPath $PSCommandPath -Force -ErrorAction SilentlyContinue
} catch {
  Write-UpdateLog ('Fatal: ' + $_.Exception.Message)
  exit 1
}
''';
