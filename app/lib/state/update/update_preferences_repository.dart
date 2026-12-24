import 'dart:async';
import 'dart:convert';

import 'package:oasx/store/store.dart';
import 'package:oasx/update/app_version.dart';
import 'package:oasx/update/update_preferences.dart';

typedef UpdatePreferencesChange = AppUpdatePreferences Function(
  AppUpdatePreferences preferences,
);

typedef UpdatePreferencesSettled = void Function(
  AppUpdatePreferences? preferences,
);

final class UpdatePendingInstallRestore {
  const UpdatePendingInstallRestore({
    required this.preferences,
    required this.confirmed,
    this.pendingInstall,
  });

  final AppUpdatePreferences preferences;
  final bool confirmed;
  final PendingInstall? pendingInstall;
}

final class UpdatePreferencesRepository {
  UpdatePreferencesRepository(
    this._store,
    this._discardDownload,
    this._recordError,
  );

  final Future<StructuredStore> Function() _store;
  final Future<void> Function(String filePath) _discardDownload;
  final void Function(Object error) _recordError;
  Future<void> _writes = Future.value();
  AppUpdatePreferences _current = const AppUpdatePreferences();

  Future<AppUpdatePreferences> load() async {
    final store = await _store();
    final record = await store.read(AppUpdatePreferences.storageKey);
    _current = record == null
        ? const AppUpdatePreferences()
        : AppUpdatePreferences.decode(record.valueJson);
    return _current;
  }

  Future<UpdatePendingInstallRestore> restorePendingInstall(
    AppVersion currentVersion,
  ) {
    final pending = _current.pendingInstall;
    if (pending == null) {
      return Future.value(
        UpdatePendingInstallRestore(preferences: _current, confirmed: false),
      );
    }
    final confirmed = currentVersion.compareTo(pending.version) >= 0;
    final next = _current.copyWith(clearPendingInstall: true);
    return _enqueue(() async {
      try {
        await _write(next);
      } on Object catch (error) {
        _recordError(error);
      }
      try {
        await _discardDownload(pending.filePath);
      } on Object catch (error) {
        _recordError(error);
      }
      _current = next;
      return UpdatePendingInstallRestore(
        preferences: next,
        confirmed: confirmed,
        pendingInstall: pending,
      );
    });
  }

  Future<bool> update(
    UpdatePreferencesChange change, {
    UpdatePreferencesSettled? onSettled,
  }) {
    return _enqueue(() async {
      AppUpdatePreferences? next;
      var saved = false;
      try {
        next = change(_current);
        await _write(next);
        _current = next;
        saved = true;
      } on Object catch (error) {
        _recordError(error);
      }
      onSettled?.call(saved ? next : null);
      return saved;
    });
  }

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _writes = _writes.then((_) async {
      try {
        completer.complete(await action());
      } on Object catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  Future<void> _write(AppUpdatePreferences preferences) async {
    final store = await _store();
    await store.write(
      AppUpdatePreferences.storageKey,
      jsonEncode(preferences.toJson()),
      domain: 'update',
    );
  }
}
