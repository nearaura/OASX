import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/logs/app_log.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/update/app_version.dart';
import 'package:oasx/update/app_version_info.dart';
import 'package:oasx/update/update_checker.dart';
import 'package:oasx/update/update_downloader.dart';
import 'package:oasx/update/update_models.dart';
import 'package:oasx/update/update_notice.dart';
import 'package:oasx/update/update_platform.dart';
import 'package:oasx/update/update_preferences.dart';
import 'package:oasx/update/update_source.dart';

final updateClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

final appUpdatePlatformProvider = Provider<AppUpdatePlatform>(
  (ref) => const UnsupportedUpdatePlatform(),
);

final appUpdateProvider =
    AsyncNotifierProvider<AppUpdateController, AppUpdateState>(
      AppUpdateController.new,
    );

enum AppUpdatePhase {
  idle,
  checking,
  downloading,
  verifying,
  ready,
  installing,
  permissionRequired,
  installUnknown,
}

enum AppUpdateCheckResult {
  updateAvailable,
  upToDate,
  failed,
  ignored,
  unsupported,
  busy,
}

enum AppUpdateFailureKind {
  network,
  malformed,
  signature,
  unsupported,
  diskSpace,
  download,
  verification,
  install,
  storage,
  unknown,
}

final class AppUpdateFailure {
  const AppUpdateFailure(this.kind, this.detail);

  final AppUpdateFailureKind kind;
  final String detail;

  @override
  String toString() => 'AppUpdateFailure($kind): $detail';
}

enum AppUpdateInstallOutcome {
  installed,
  cancelled,
  failed,
  unknown,
  pendingRestart,
}

final class AppUpdateState {
  const AppUpdateState({
    required this.currentVersion,
    required this.checkable,
    required this.preferences,
    this.target,
    this.phase = AppUpdatePhase.idle,
    this.candidate,
    this.downloaded,
    this.downloadProgress,
    this.failure,
    this.installOutcome,
    this.installedVersion,
    this.requiresInstallPermission = false,
  });

  final AppVersion currentVersion;
  final bool checkable;
  final UpdateTarget? target;
  final AppUpdatePreferences preferences;
  final AppUpdatePhase phase;
  final UpdateCandidate? candidate;
  final DownloadedUpdate? downloaded;
  final UpdateDownloadProgress? downloadProgress;
  final AppUpdateFailure? failure;
  final AppUpdateInstallOutcome? installOutcome;
  final AppVersion? installedVersion;
  final bool requiresInstallPermission;

  bool get ignored =>
      candidate != null &&
      preferences.ignoredVersion != null &&
      candidate!.version.compareTo(preferences.ignoredVersion!) == 0 &&
      candidate!.version.build == preferences.ignoredVersion!.build;

  bool get busy =>
      phase == AppUpdatePhase.checking ||
      phase == AppUpdatePhase.downloading ||
      phase == AppUpdatePhase.verifying ||
      phase == AppUpdatePhase.installing;

  bool get canCheck =>
      checkable &&
      phase == AppUpdatePhase.idle &&
      preferences.pendingInstall == null;

  double? get downloadFraction {
    final progress = downloadProgress;
    final total = progress?.total;
    if (progress == null || total == null || total <= 0) return null;
    return (progress.received / total).clamp(0, 1);
  }

  AppUpdateState copyWith({
    AppVersion? currentVersion,
    bool? checkable,
    UpdateTarget? target,
    bool clearTarget = false,
    AppUpdatePreferences? preferences,
    AppUpdatePhase? phase,
    UpdateCandidate? candidate,
    bool clearCandidate = false,
    DownloadedUpdate? downloaded,
    bool clearDownloaded = false,
    UpdateDownloadProgress? downloadProgress,
    bool clearDownloadProgress = false,
    AppUpdateFailure? failure,
    bool clearFailure = false,
    AppUpdateInstallOutcome? installOutcome,
    bool clearInstallOutcome = false,
    AppVersion? installedVersion,
    bool clearInstalledVersion = false,
    bool? requiresInstallPermission,
  }) => AppUpdateState(
    currentVersion: currentVersion ?? this.currentVersion,
    checkable: checkable ?? this.checkable,
    target: clearTarget ? null : target ?? this.target,
    preferences: preferences ?? this.preferences,
    phase: phase ?? this.phase,
    candidate: clearCandidate ? null : candidate ?? this.candidate,
    downloaded: clearDownloaded ? null : downloaded ?? this.downloaded,
    downloadProgress: clearDownloadProgress
        ? null
        : downloadProgress ?? this.downloadProgress,
    failure: clearFailure ? null : failure ?? this.failure,
    installOutcome: clearInstallOutcome
        ? null
        : installOutcome ?? this.installOutcome,
    installedVersion: clearInstalledVersion
        ? null
        : installedVersion ?? this.installedVersion,
    requiresInstallPermission:
        requiresInstallPermission ?? this.requiresInstallPermission,
  );
}

class AppUpdateController extends AsyncNotifier<AppUpdateState> {
  UpdateTarget? _target;
  List<AppUpdateSource> _sources = const [];
  UpdateCancelToken? _downloadToken;
  Future<void> _preferenceWrites = Future.value();

  @override
  Future<AppUpdateState> build() async {
    final platform = ref.watch(appUpdatePlatformProvider);
    final store = await ref.watch(storageReadyProvider.future);
    final versionInfo = await ref.watch(appVersionProvider.future);
    final record = await store.read(AppUpdatePreferences.storageKey);
    var preferences = record == null
        ? const AppUpdatePreferences()
        : AppUpdatePreferences.decode(record.valueJson);
    AppUpdateInfo info;
    try {
      info = await platform.inspect();
    } on Object catch (error) {
      ref.read(appLogProvider).record(AppEvent.platformError, error: error);
      info = const AppUpdateInfo(checkable: false);
    }
    _target = info.checkable ? info.target : null;
    _sources = info.sources;
    var state = AppUpdateState(
      currentVersion: versionInfo.version,
      checkable: info.checkable && info.target != null,
      target: info.target,
      preferences: preferences,
      requiresInstallPermission: info.installPermissionRequired,
    );
    ref.onDispose(() => _downloadToken?.cancel());

    final pending = preferences.pendingInstall;
    if (pending != null) {
      final confirmed = versionInfo.version.compareTo(pending.version) >= 0;
      preferences = preferences.copyWith(clearPendingInstall: true);
      try {
        await store.write(
          AppUpdatePreferences.storageKey,
          jsonEncode(preferences.toJson()),
          domain: 'update',
        );
      } on Object catch (error) {
        ref.read(appLogProvider).record(AppEvent.platformError, error: error);
      }
      try {
        await platform.discardDownload(pending.filePath);
      } on Object catch (error) {
        ref.read(appLogProvider).record(AppEvent.platformError, error: error);
      }
      state = state.copyWith(
        preferences: preferences,
        installOutcome: confirmed
            ? AppUpdateInstallOutcome.installed
            : AppUpdateInstallOutcome.failed,
        installedVersion: confirmed ? versionInfo.version : null,
        failure: confirmed
            ? null
            : const AppUpdateFailure(
                AppUpdateFailureKind.install,
                'The installed version could not be confirmed.',
              ),
      );
    }
    return state;
  }

  Future<AppUpdateCheckResult> check({bool manual = false}) async {
    final current = state.asData?.value;
    if (current == null) return AppUpdateCheckResult.busy;
    if (!current.checkable || _target == null) {
      return AppUpdateCheckResult.unsupported;
    }
    if (current.phase != AppUpdatePhase.idle ||
        current.preferences.pendingInstall != null) {
      return AppUpdateCheckResult.busy;
    }
    if (_sources.isEmpty) return AppUpdateCheckResult.unsupported;
    final target = _target!;
    final now = ref.read(updateClockProvider)();

    state = AsyncData(
      current.copyWith(
        phase: AppUpdatePhase.checking,
        clearFailure: true,
        clearInstallOutcome: true,
        clearInstalledVersion: true,
      ),
    );

    try {
      final result = await UpdateChecker(_sources).check(target);
      if (!ref.mounted) return AppUpdateCheckResult.busy;
      if (result.allFailed) {
        final saved = await _persistPreferences(
          (prefs) =>
              prefs.copyWith(lastCheckAt: now, lastCheckSucceeded: false),
        );
        final latest = state.requireValue;
        state = AsyncData(
          latest.copyWith(
            phase: AppUpdatePhase.idle,
            failure: saved
                ? AppUpdateFailure(
                    _mapSourceFailure(result.failures.firstOrNull),
                    'No update source could be read.',
                  )
                : const AppUpdateFailure(
                    AppUpdateFailureKind.storage,
                    'The update settings could not be saved.',
                  ),
          ),
        );
        return AppUpdateCheckResult.failed;
      }

      var selected = result.candidate;
      if (selected != null &&
          !selected.version.isNewerThan(current.currentVersion)) {
        selected = null;
      }
      final saved = await _persistPreferences(
        (prefs) => prefs.copyWith(lastCheckAt: now, lastCheckSucceeded: true),
      );
      if (!ref.mounted) return AppUpdateCheckResult.busy;
      final latest = state.requireValue;
      if (selected == null) {
        state = AsyncData(
          latest.copyWith(
            phase: AppUpdatePhase.idle,
            candidate: null,
            clearCandidate: true,
            clearDownloaded: true,
            clearDownloadProgress: true,
            clearFailure: saved,
          ),
        );
        return AppUpdateCheckResult.upToDate;
      }

      state = AsyncData(
        latest.copyWith(
          phase: AppUpdatePhase.idle,
          candidate: selected,
          clearDownloaded: true,
          clearDownloadProgress: true,
          clearFailure: saved,
        ),
      );
      final published = await _publish(selected, target, now);
      if (ref.mounted && !published) {
        state = AsyncData(
          state.requireValue.copyWith(
            failure: const AppUpdateFailure(
              AppUpdateFailureKind.storage,
              'The update notice could not be stored.',
            ),
          ),
        );
        return AppUpdateCheckResult.failed;
      }
      if (ref.mounted) {
        final latest = state.requireValue;
        final ignored =
            latest.preferences.ignoredVersion != null &&
            selected.version.compareTo(latest.preferences.ignoredVersion!) ==
                0 &&
            selected.version.build == latest.preferences.ignoredVersion!.build;
        return ignored
            ? AppUpdateCheckResult.ignored
            : AppUpdateCheckResult.updateAvailable;
      }
      return AppUpdateCheckResult.busy;
    } on Object catch (error) {
      if (ref.mounted) {
        ref.read(appLogProvider).record(AppEvent.platformError, error: error);
      }
      final saved = await _persistPreferences(
        (prefs) => prefs.copyWith(lastCheckAt: now, lastCheckSucceeded: false),
      );
      final latest = state.asData?.value;
      if (ref.mounted && latest != null) {
        state = AsyncData(
          latest.copyWith(
            phase: AppUpdatePhase.idle,
            failure: saved
                ? AppUpdateFailure(
                    AppUpdateFailureKind.unknown,
                    error.toString(),
                  )
                : const AppUpdateFailure(
                    AppUpdateFailureKind.storage,
                    'The update settings could not be saved.',
                  ),
          ),
        );
      }
      return AppUpdateCheckResult.failed;
    }
  }

  Future<void> setAutoCheck(bool enabled) async {
    if (state.asData?.value == null) return;
    await _persistPreferences((prefs) => prefs.copyWith(autoCheck: enabled));
  }

  Future<bool> maybeAutoCheck() async {
    final current = state.asData?.value;
    if (current == null) return false;
    if (!current.checkable || !current.preferences.autoCheck) return false;
    if (current.phase != AppUpdatePhase.idle) return false;
    if (current.preferences.pendingInstall != null) return false;
    if (!_isAutoCheckDue(current.preferences)) return false;
    final result = await check(manual: false);
    final latest = state.asData?.value;
    if (latest == null) return false;
    if (result == AppUpdateCheckResult.updateAvailable) {
      return !latest.ignored;
    }
    return false;
  }

  bool _isAutoCheckDue(AppUpdatePreferences preferences) {
    final last = preferences.lastCheckAt;
    if (last == null) return true;
    final now = ref.read(updateClockProvider)();
    final interval = preferences.lastCheckSucceeded
        ? const Duration(hours: 24)
        : const Duration(hours: 4);
    return now.difference(last) >= interval;
  }

  Future<void> startDownload() async {
    final current = state.asData?.value;
    if (current == null ||
        current.phase != AppUpdatePhase.idle ||
        current.candidate == null ||
        current.preferences.pendingInstall != null) {
      return;
    }
    final candidate = current.candidate!;
    final asset = candidate.primaryAsset;
    if (asset == null) return;
    final platform = ref.read(appUpdatePlatformProvider);
    try {
      final info = await platform.inspect();
      if (!ref.mounted) return;
      final latest = state.asData?.value;
      if (latest == null) return;
      state = AsyncData(
        latest.copyWith(
          requiresInstallPermission: info.installPermissionRequired,
          phase: AppUpdatePhase.downloading,
          clearFailure: true,
          clearDownloaded: true,
          clearInstallOutcome: true,
          clearInstalledVersion: true,
          downloadProgress: UpdateDownloadProgress(
            stage: UpdateDownloadStage.downloading,
            received: 0,
            total: asset.size,
            sourceId: asset.sourceId,
          ),
        ),
      );
      final free = info.freeBytes;
      final required = asset.size * 2 + 64 * 1024 * 1024;
      if (free != null && free < required) {
        final latest = state.asData?.value;
        if (ref.mounted && latest != null) {
          state = AsyncData(
            latest.copyWith(
              phase: AppUpdatePhase.idle,
              clearDownloadProgress: true,
              failure: const AppUpdateFailure(
                AppUpdateFailureKind.diskSpace,
                'There is not enough free space for the update.',
              ),
            ),
          );
        }
        return;
      }
    } on Object catch (error) {
      if (ref.mounted) {
        ref.read(appLogProvider).record(AppEvent.platformError, error: error);
      }
      final latest = state.asData?.value;
      if (ref.mounted && latest != null) {
        state = AsyncData(
          latest.copyWith(
            phase: AppUpdatePhase.idle,
            clearDownloadProgress: true,
            failure: AppUpdateFailure(
              AppUpdateFailureKind.unknown,
              error.toString(),
            ),
          ),
        );
      }
      return;
    }

    final token = UpdateCancelToken();
    _downloadToken = token;
    try {
      final directory = await platform.downloadDirectory();
      final downloaded = await platform.downloader.download(
        assets: candidate.assets,
        directory: directory,
        verifier: platform.verifier,
        cancelToken: token,
        onProgress: (progress) {
          if (!ref.mounted || !identical(_downloadToken, token)) return;
          final latest = state.asData?.value;
          if (latest == null) return;
          state = AsyncData(
            latest.copyWith(
              phase: progress.stage == UpdateDownloadStage.verifying
                  ? AppUpdatePhase.verifying
                  : AppUpdatePhase.downloading,
              downloadProgress: progress,
            ),
          );
        },
      );
      if (!ref.mounted || !identical(_downloadToken, token)) return;
      _downloadToken = null;
      if (token.isCancelled) {
        final latest = state.asData?.value;
        if (latest != null) {
          state = AsyncData(
            latest.copyWith(
              phase: AppUpdatePhase.idle,
              clearDownloadProgress: true,
              clearFailure: true,
            ),
          );
        }
        return;
      }
      final latest = state.asData?.value;
      if (latest != null) {
        state = AsyncData(
          latest.copyWith(
            phase: AppUpdatePhase.ready,
            downloaded: downloaded,
            clearFailure: true,
          ),
        );
      }
    } on UpdateDownloadCancelled {
      if (ref.mounted && identical(_downloadToken, token)) {
        _downloadToken = null;
        final latest = state.asData?.value;
        if (latest != null) {
          state = AsyncData(
            latest.copyWith(
              phase: AppUpdatePhase.idle,
              clearDownloadProgress: true,
              clearFailure: true,
            ),
          );
        }
      }
    } on UpdateDownloadException catch (error) {
      if (ref.mounted && identical(_downloadToken, token)) {
        _downloadToken = null;
        ref.read(appLogProvider).record(AppEvent.platformError, error: error);
        final latest = state.asData?.value;
        if (latest != null) {
          state = AsyncData(
            latest.copyWith(
              phase: AppUpdatePhase.idle,
              clearDownloadProgress: true,
              failure: AppUpdateFailure(
                _mapDownloadFailure(error.kind),
                error.message,
              ),
            ),
          );
        }
      }
    } on Object catch (error) {
      if (ref.mounted && identical(_downloadToken, token)) {
        _downloadToken = null;
        ref.read(appLogProvider).record(AppEvent.platformError, error: error);
        final latest = state.asData?.value;
        if (latest != null) {
          state = AsyncData(
            latest.copyWith(
              phase: AppUpdatePhase.idle,
              clearDownloadProgress: true,
              failure: AppUpdateFailure(
                AppUpdateFailureKind.unknown,
                error.toString(),
              ),
            ),
          );
        }
      }
    }
  }

  void cancelDownload() {
    _downloadToken?.cancel();
  }

  Future<void> ignoreCurrent() async {
    final current = state.asData?.value;
    if (current?.candidate == null) return;
    await _persistPreferences(
      (prefs) => prefs.copyWith(ignoredVersion: current!.candidate!.version),
    );
  }

  Future<void> unignoreCurrent() async {
    final current = state.asData?.value;
    if (current?.candidate == null) return;
    await _persistPreferences(
      (prefs) => prefs.copyWith(clearIgnoredVersion: true),
    );
  }

  Future<void> install() async {
    final current = state.asData?.value;
    if (current == null ||
        current.phase != AppUpdatePhase.ready ||
        current.candidate == null ||
        current.downloaded == null) {
      return;
    }
    final platform = ref.read(appUpdatePlatformProvider);
    if (current.requiresInstallPermission) {
      state = AsyncData(
        current.copyWith(phase: AppUpdatePhase.permissionRequired),
      );
      try {
        await platform.openInstallPermission();
      } on Object catch (error) {
        if (ref.mounted) {
          ref.read(appLogProvider).record(AppEvent.platformError, error: error);
        }
      }
      return;
    }
    final candidate = current.candidate!;
    final downloaded = current.downloaded!;
    final pending = PendingInstall(
      version: candidate.version,
      filePath: downloaded.filePath,
      assetFileName: downloaded.asset.fileName,
      startedAt: ref.read(updateClockProvider)(),
    );
    final saved = await _persistPreferences(
      (prefs) => prefs.copyWith(pendingInstall: pending),
    );
    if (!saved || !ref.mounted) return;
    final latest = state.asData?.value;
    if (latest == null) return;
    state = AsyncData(
      latest.copyWith(phase: AppUpdatePhase.installing, clearFailure: true),
    );
    UpdateInstallResult result;
    try {
      result = await platform.install(
        filePath: downloaded.filePath,
        asset: downloaded.asset,
        release: candidate.release,
      );
    } on Object catch (error) {
      if (ref.mounted) {
        ref.read(appLogProvider).record(AppEvent.platformError, error: error);
      }
      result = const UpdateInstallResult(UpdateInstallStatus.unknown);
    }
    if (!ref.mounted) return;
    switch (result.status) {
      case UpdateInstallStatus.installed:
      case UpdateInstallStatus.restarting:
        final latest = state.asData?.value;
        if (latest != null) {
          state = AsyncData(
            latest.copyWith(
              phase: AppUpdatePhase.installing,
              installOutcome: AppUpdateInstallOutcome.pendingRestart,
            ),
          );
        }
      case UpdateInstallStatus.permissionRequired:
        await _clearPending();
        if (!ref.mounted) return;
        final latest = state.asData?.value;
        if (latest != null) {
          state = AsyncData(
            latest.copyWith(
              phase: AppUpdatePhase.permissionRequired,
              requiresInstallPermission: true,
            ),
          );
        }
      case UpdateInstallStatus.cancelled:
        await _clearPending();
        if (!ref.mounted) return;
        final latest = state.asData?.value;
        if (latest != null) {
          state = AsyncData(
            latest.copyWith(
              phase: AppUpdatePhase.ready,
              installOutcome: AppUpdateInstallOutcome.cancelled,
              clearFailure: true,
            ),
          );
        }
      case UpdateInstallStatus.failed:
        await _clearPending();
        await platform.discardDownload(downloaded.filePath);
        if (!ref.mounted) return;
        final latest = state.asData?.value;
        if (latest != null) {
          state = AsyncData(
            latest.copyWith(
              phase: AppUpdatePhase.idle,
              clearDownloaded: true,
              clearDownloadProgress: true,
              installOutcome: AppUpdateInstallOutcome.failed,
              failure: AppUpdateFailure(
                AppUpdateFailureKind.install,
                result.message ?? 'The update installer failed.',
              ),
            ),
          );
        }
      case UpdateInstallStatus.unknown:
        final latest = state.asData?.value;
        if (latest != null) {
          state = AsyncData(
            latest.copyWith(
              phase: AppUpdatePhase.installUnknown,
              installOutcome: AppUpdateInstallOutcome.unknown,
              failure: const AppUpdateFailure(
                AppUpdateFailureKind.install,
                'The installation result is unknown.',
              ),
            ),
          );
        }
      case UpdateInstallStatus.unsupported:
        await _clearPending();
        await platform.discardDownload(downloaded.filePath);
        if (!ref.mounted) return;
        final latest = state.asData?.value;
        if (latest != null) {
          state = AsyncData(
            latest.copyWith(
              phase: AppUpdatePhase.idle,
              clearDownloaded: true,
              clearDownloadProgress: true,
              installOutcome: AppUpdateInstallOutcome.failed,
              failure: AppUpdateFailure(
                AppUpdateFailureKind.unsupported,
                result.message ?? 'This platform cannot install updates.',
              ),
            ),
          );
        }
    }
  }

  void cancelPermissionRequest() {
    final current = state.asData?.value;
    if (current == null || current.phase != AppUpdatePhase.permissionRequired) {
      return;
    }
    state = AsyncData(current.copyWith(phase: AppUpdatePhase.ready));
  }

  Future<void> requestInstallPermission() async {
    final current = state.asData?.value;
    if (current == null || current.phase != AppUpdatePhase.permissionRequired) {
      return;
    }
    try {
      await ref.read(appUpdatePlatformProvider).openInstallPermission();
    } on Object catch (error) {
      if (ref.mounted) {
        ref.read(appLogProvider).record(AppEvent.platformError, error: error);
      }
    }
  }

  Future<void> resumeFromBackground() async {
    final current = state.asData?.value;
    if (current == null) return;
    final platform = ref.read(appUpdatePlatformProvider);
    try {
      final info = await platform.inspect();
      if (!ref.mounted) return;
      final latest = state.asData?.value;
      if (latest == null) return;
      state = AsyncData(
        latest.copyWith(
          requiresInstallPermission: info.installPermissionRequired,
        ),
      );
      if (latest.phase == AppUpdatePhase.permissionRequired &&
          !info.installPermissionRequired) {
        state = AsyncData(
          state.requireValue.copyWith(phase: AppUpdatePhase.ready),
        );
        await install();
      }
    } on Object catch (error) {
      if (ref.mounted) {
        ref.read(appLogProvider).record(AppEvent.platformError, error: error);
      }
    }
  }

  Future<void> openReleasePage() async {
    final current = state.asData?.value;
    final uri =
        current?.candidate?.release.releasePage ??
        Uri.parse('https://github.com/nearaura/OASX/releases');
    try {
      await ref.read(appUpdatePlatformProvider).openReleasePage(uri);
    } on Object catch (error) {
      if (ref.mounted) {
        ref.read(appLogProvider).record(AppEvent.platformError, error: error);
        final latest = state.asData?.value;
        if (latest != null) {
          state = AsyncData(
            latest.copyWith(
              failure: AppUpdateFailure(
                AppUpdateFailureKind.unknown,
                error.toString(),
              ),
            ),
          );
        }
      }
    }
  }

  Future<void> _clearPending() async {
    await _persistPreferences(
      (prefs) => prefs.copyWith(clearPendingInstall: true),
    );
  }

  Future<bool> _persistPreferences(
    AppUpdatePreferences Function(AppUpdatePreferences) change,
  ) {
    final completer = Completer<bool>();
    _preferenceWrites = _preferenceWrites.then((_) async {
      try {
        final store = await ref.read(storageReadyProvider.future);
        final current = state.asData?.value;
        if (current == null) {
          completer.complete(false);
          return;
        }
        final next = change(current.preferences);
        await store.write(
          AppUpdatePreferences.storageKey,
          jsonEncode(next.toJson()),
          domain: 'update',
        );
        final latest = state.asData?.value;
        if (ref.mounted && latest != null) {
          state = AsyncData(latest.copyWith(preferences: next));
        }
        completer.complete(true);
      } on Object catch (error) {
        if (ref.mounted) {
          ref.read(appLogProvider).record(AppEvent.platformError, error: error);
          if (state.asData?.value case final latest?) {
            state = AsyncData(
              latest.copyWith(
                failure: const AppUpdateFailure(
                  AppUpdateFailureKind.storage,
                  'The update settings could not be saved.',
                ),
              ),
            );
          }
        }
        completer.complete(false);
      }
    });
    return completer.future;
  }

  Future<bool> _publish(
    UpdateCandidate candidate,
    UpdateTarget target,
    DateTime observedAt,
  ) async {
    try {
      await ref
          .read(updateNoticePortProvider)
          .publish(
            AppUpdateNoticeEvent.oasx(
              candidate: candidate,
              target: target,
              observedAt: observedAt,
            ),
          );
      return true;
    } on Object catch (error) {
      if (ref.mounted) {
        ref.read(appLogProvider).record(AppEvent.platformError, error: error);
      }
      return false;
    }
  }

  AppUpdateFailureKind _mapSourceFailure(UpdateSourceFailure? failure) =>
      switch (failure?.kind) {
        UpdateSourceFailureKind.network => AppUpdateFailureKind.network,
        UpdateSourceFailureKind.malformed => AppUpdateFailureKind.malformed,
        UpdateSourceFailureKind.unsupported => AppUpdateFailureKind.unsupported,
        UpdateSourceFailureKind.signature => AppUpdateFailureKind.signature,
        null => AppUpdateFailureKind.unknown,
      };

  AppUpdateFailureKind _mapDownloadFailure(
    UpdateDownloadFailureKind kind,
  ) => switch (kind) {
    UpdateDownloadFailureKind.network => AppUpdateFailureKind.download,
    UpdateDownloadFailureKind.sizeMismatch ||
    UpdateDownloadFailureKind.hashMismatch ||
    UpdateDownloadFailureKind.signatureMismatch ||
    UpdateDownloadFailureKind.invalidFile => AppUpdateFailureKind.verification,
    UpdateDownloadFailureKind.unsupported => AppUpdateFailureKind.unsupported,
    UpdateDownloadFailureKind.cancelled => AppUpdateFailureKind.download,
  };
}
