import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/logs/app_log.dart';
import 'package:oasx/notices/modal_gate.dart';
import 'package:oasx/notices/notice.dart';
import 'package:oasx/notices/notice_decider.dart';
import 'package:oasx/notices/notice_preferences.dart';
import 'package:oasx/notices/notice_sink.dart';
import 'package:oasx/platform/notices/notice_sink_adapter.dart';
import 'package:oasx/store/store.dart';

final notificationsProvider =
    AsyncNotifierProvider<NotificationsController, NotificationsState>(
      NotificationsController.new,
    );

final notificationClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

final modalGateProvider = Provider<ModalGate>((ref) => ModalGate());

final noticeSinkProvider = Provider<NoticeSink>((ref) {
  final sink = NoticeSinkAdapter();
  ref.onDispose(sink.dispose);
  return sink;
});

final class NoticeEntry {
  const NoticeEntry({
    required this.notice,
    required this.target,
    required this.unread,
    this.dismissed = false,
    this.pending = false,
    this.hidden = false,
  });

  final Notice notice;
  final NoticeTarget target;
  final bool unread;
  final bool dismissed;
  final bool pending;
  final bool hidden;

  NoticeEntry copyWith({
    Notice? notice,
    NoticeTarget? target,
    bool? unread,
    bool? dismissed,
    bool? pending,
    bool? hidden,
  }) => NoticeEntry(
    notice: notice ?? this.notice,
    target: target ?? this.target,
    unread: unread ?? this.unread,
    dismissed: dismissed ?? this.dismissed,
    pending: pending ?? this.pending,
    hidden: hidden ?? this.hidden,
  );
}

final class NotificationsState {
  const NotificationsState({
    this.preferences = const NoticePreferences(),
    this.entries = const [],
    this.foreground = true,
    this.viewedHostId,
    this.viewedSessionId,
    this.pendingRoute,
  });

  final NoticePreferences preferences;
  final List<NoticeEntry> entries;
  final bool foreground;
  final String? viewedHostId;
  final String? viewedSessionId;
  final NoticeRoute? pendingRoute;

  int get unreadCount => entries.where((entry) => entry.unread).length;
  List<NoticeEntry> get banners => entries
      .where(
        (entry) =>
            foreground &&
            entry.target == NoticeTarget.inApp &&
            preferences.allows(entry.notice.kind) &&
            !entry.hidden &&
            !entry.dismissed,
      )
      .toList(growable: false);

  NotificationsState copyWith({
    NoticePreferences? preferences,
    List<NoticeEntry>? entries,
    bool? foreground,
    String? viewedHostId,
    String? viewedSessionId,
    bool clearViewedTarget = false,
    NoticeRoute? pendingRoute,
    bool clearPendingRoute = false,
  }) => NotificationsState(
    preferences: preferences ?? this.preferences,
    entries: entries ?? this.entries,
    foreground: foreground ?? this.foreground,
    viewedHostId: clearViewedTarget ? null : viewedHostId ?? this.viewedHostId,
    viewedSessionId: clearViewedTarget
        ? null
        : viewedSessionId ?? this.viewedSessionId,
    pendingRoute: clearPendingRoute ? null : pendingRoute ?? this.pendingRoute,
  );
}

class NotificationsController extends AsyncNotifier<NotificationsState> {
  final _seen = <String>{};
  final _resolved = <String>{};
  String? _pendingLaunchTap;
  final _consumedTaps = <String>{};
  bool _permissionGranted = false;
  Future<void> _preferenceWrites = Future.value();
  Future<void> _pinnedWrites = Future.value();

  // 更新与公告跨启动保留半年，到期整条删除且不提供手动删除。 见 docs/openspec/changes/add-notification-system/design.md$3
  static const _pinnedNoticesKey = 'oasx.notice.pinned';

  @override
  Future<NotificationsState> build() async {
    final store = await ref.watch(storageReadyProvider.future);
    final record = await store.read(NoticePreferences.storageKey);
    var preferences = const NoticePreferences();
    if (record != null) {
      final json = jsonDecode(record.valueJson) as Map<String, Object?>;
      preferences = NoticePreferences.fromJson(json);
    }
    final pinned = await _restorePinnedNotices(store);
    final sink = ref.watch(noticeSinkProvider);
    String? launchTap;
    try {
      launchTap = await sink.initialize();
      _permissionGranted = await sink.isPermissionGranted();
    } on Object catch (error) {
      ref.read(appLogProvider).record(AppEvent.platformError, error: error);
      _permissionGranted = false;
    }
    final tap = _pendingLaunchTap ?? launchTap;
    _pendingLaunchTap = null;
    final tapped = pinned
        .where((entry) => entry.notice.identity == tap)
        .firstOrNull;
    if (tapped != null) _consumedTaps.add(tapped.notice.identity);
    final subscription = sink.taps.listen(_handleSystemTap);
    ref.onDispose(subscription.cancel);
    return NotificationsState(
      preferences: preferences,
      entries: [
        for (final entry in pinned)
          if (identical(entry, tapped))
            entry.copyWith(unread: false, dismissed: true)
          else
            entry,
      ],
      pendingRoute: tapped?.notice.route,
    );
  }

  // 恢复上次进程留下的更新与公告；其余类别仍是进程内状态，退出即丢弃。 见 docs/openspec/changes/add-notification-system/design.md$3
  Future<List<NoticeEntry>> _restorePinnedNotices(StructuredStore store) async {
    final record = await store.read(_pinnedNoticesKey);
    if (record == null) return const [];
    try {
      final json = jsonDecode(record.valueJson) as Map<String, Object?>;
      final now = ref.read(notificationClockProvider)();
      final entries = <NoticeEntry>[];
      for (final item in json['entries']! as List<Object?>) {
        try {
          final entry = _decodePinnedEntry(item! as Map<String, Object?>);
          if (_isExpired(entry.notice.createdAt, now)) continue;
          entries.add(entry);
        } on Object catch (error) {
          // 单条损坏只跳过该条，其余有效常驻记录继续恢复。 见 docs/openspec/changes/release-and-update/design.md
          ref.read(appLogProvider).record(AppEvent.platformError, error: error);
        }
      }
      for (final entry in entries) {
        _seen.add(entry.notice.identity);
      }
      if (entries.length != (json['entries']! as List<Object?>).length) {
        try {
          await _writePinnedEntries(store, entries);
        } on Object catch (error) {
          ref.read(appLogProvider).record(AppEvent.platformError, error: error);
        }
      }
      return entries;
    } on Object catch (error) {
      ref.read(appLogProvider).record(AppEvent.platformError, error: error);
      return const [];
    }
  }

  Future<void> _writePinnedEntries(
    StructuredStore store,
    List<NoticeEntry> entries,
  ) async {
    if (entries.isEmpty) {
      await store.delete(_pinnedNoticesKey);
      return;
    }
    await store.write(
      _pinnedNoticesKey,
      jsonEncode({
        'version': 2,
        'entries': [for (final entry in entries) _encodePinnedEntry(entry)],
      }),
      domain: 'notifications',
    );
  }

  // 串行落盘：每次写入当前列表里的常驻条目，删完就清掉整条记录。 见 docs/openspec/changes/add-notification-system/design.md$3
  Future<bool> _persistPinnedNotices({bool prune = true}) {
    if (prune) {
      final before = state.requireValue;
      final removed = _removeExpiredPinned();
      for (final entry in removed) {
        if (entry.target == NoticeTarget.system) {
          unawaited(_cancelNotice(entry.notice.identity, before));
        }
      }
    }
    final write = _pinnedWrites
        .then((_) async {
          final entries = state.requireValue.entries
              .where((entry) => entry.notice.pinned)
              .toList(growable: false);
          final store = await ref.read(storageReadyProvider.future);
          await _writePinnedEntries(store, entries);
          return true;
        })
        .catchError((Object error) {
          ref.read(appLogProvider).record(AppEvent.platformError, error: error);
          return false;
        });
    _pinnedWrites = write.then((_) {});
    return write;
  }

  Future<void> pruneExpired() async {
    final removed = _removeExpiredPinned();
    if (removed.isEmpty) return;
    await _persistPinnedNotices(prune: false);
  }

  List<NoticeEntry> _removeExpiredPinned() {
    final current = state.asData?.value;
    if (current == null) return const [];
    final now = ref.read(notificationClockProvider)();
    final expired = current.entries
        .where(
          (entry) =>
              entry.notice.pinned && _isExpired(entry.notice.createdAt, now),
        )
        .toList(growable: false);
    if (expired.isEmpty) return expired;
    for (final entry in expired) {
      _seen.remove(entry.notice.identity);
    }
    state = AsyncData(
      current.copyWith(
        entries: [
          for (final entry in current.entries)
            if (!expired.contains(entry)) entry,
        ],
      ),
    );
    return expired;
  }

  bool _isExpired(DateTime createdAt, DateTime now) =>
      !now.isBefore(_addCalendarMonths(createdAt, 6));

  DateTime _addCalendarMonths(DateTime value, int months) {
    final monthIndex = value.year * 12 + value.month - 1 + months;
    final year = monthIndex ~/ 12;
    final month = monthIndex % 12 + 1;
    final lastDay = DateTime(year, month + 1, 0).day;
    final day = value.day > lastDay ? lastDay : value.day;
    return value.isUtc
        ? DateTime.utc(
            year,
            month,
            day,
            value.hour,
            value.minute,
            value.second,
            value.millisecond,
            value.microsecond,
          )
        : DateTime(
            year,
            month,
            day,
            value.hour,
            value.minute,
            value.second,
            value.millisecond,
            value.microsecond,
          );
  }

  Map<String, Object?> _encodePinnedEntry(NoticeEntry entry) {
    final notice = entry.notice;
    final route = notice.route;
    final update = notice.update;
    return {
      'id': notice.id,
      'kind': notice.kind.name,
      'title': notice.title,
      'body': notice.body,
      'createdAt': notice.createdAt.toIso8601String(),
      'hostId': notice.hostId,
      'sessionId': notice.sessionId,
      'accountId': notice.accountId,
      'route': route == null
          ? null
          : {
              'hostId': route.hostId,
              'sessionId': route.sessionId,
              'destination': route.destination.name,
            },
      'update': update == null
          ? null
          : {
              'object': update.object.name,
              'version': update.version,
              'build': update.build,
              'notes': update.notes,
              'source': update.source,
              'sourceUrl': update.sourceUrl,
              'publishedAt': update.publishedAt?.toIso8601String(),
              'platform': update.platform,
              'channel': update.channel,
            },
      'unread': entry.unread,
    };
  }

  NoticeEntry _decodePinnedEntry(Map<String, Object?> json) {
    final kind = NoticeKind.values.byName(json['kind']! as String);
    final update = _decodeUpdate(json['update']);
    final route = _decodeRoute(json['route']);
    return NoticeEntry(
      notice: Notice(
        id: json['id']! as String,
        kind: kind,
        title: json['title']! as String,
        body: json['body']! as String,
        createdAt: DateTime.parse(json['createdAt']! as String),
        hostId: json['hostId'] as String?,
        sessionId: json['sessionId'] as String?,
        accountId: json['accountId'] as String?,
        route: kind == NoticeKind.update && update == null ? null : route,
        update: update,
      ),
      target: NoticeTarget.inApp,
      unread: json['unread'] as bool? ?? false,
      // 恢复出来的常驻条目直接进列表，不再补一次启动横幅。 见 docs/openspec/changes/add-notification-system/design.md$3
      dismissed: true,
    );
  }

  NoticeRoute? _decodeRoute(Object? raw) {
    if (raw is! Map<String, Object?>) return null;
    final destination = NoticeRouteDestination.values
        .where((value) => value.name == raw['destination'])
        .firstOrNull;
    return NoticeRoute(
      hostId: raw['hostId']! as String,
      sessionId: raw['sessionId'] as String?,
      destination: destination ?? NoticeRouteDestination.host,
    );
  }

  NoticeUpdate? _decodeUpdate(Object? raw) {
    if (raw is! Map<String, Object?>) return null;
    final object = NoticeUpdateObject.values
        .where((value) => value.name == raw['object'])
        .firstOrNull;
    if (object == null) return null;
    final version = raw['version'];
    if (version is! String || version.isEmpty) return null;
    return NoticeUpdate(
      object: object,
      version: version,
      build: raw['build'] as String?,
      notes: raw['notes'] as String? ?? '',
      source: raw['source'] as String?,
      sourceUrl: raw['sourceUrl'] as String?,
      publishedAt: raw['publishedAt'] is String
          ? DateTime.tryParse(raw['publishedAt']! as String)
          : null,
      platform: raw['platform'] as String?,
      channel: raw['channel'] as String?,
    );
  }

  // 连续改动串行落盘，每步都以最新状态为基础，避免两次保存互相覆盖。 见 docs/architecture.md
  Future<void> updatePreferences(
    NoticePreferences Function(NoticePreferences) change,
  ) {
    final write = _preferenceWrites.then((_) async {
      final next = change(state.requireValue.preferences);
      final store = await ref.read(storageReadyProvider.future);
      await store.write(
        NoticePreferences.storageKey,
        jsonEncode(next.toJson()),
        domain: 'notifications',
      );
      state = AsyncData(state.requireValue.copyWith(preferences: next));
    });
    _preferenceWrites = write.catchError((Object _) {});
    return write;
  }

  Future<bool> requestSystemPermission() async {
    try {
      _permissionGranted = await ref
          .read(noticeSinkProvider)
          .requestPermission();
    } on Object catch (error) {
      ref.read(appLogProvider).record(AppEvent.platformError, error: error);
      _permissionGranted = false;
    }
    return _permissionGranted;
  }

  void setVisibility({
    required bool foreground,
    String? hostId,
    String? sessionId,
  }) {
    final current = state.asData?.value;
    if (current == null) return;
    final nextHost = hostId == null || sessionId == null ? null : hostId;
    final nextSession = hostId == null || sessionId == null ? null : sessionId;
    if (current.foreground == foreground &&
        current.viewedHostId == nextHost &&
        current.viewedSessionId == nextSession) {
      return;
    }
    state = AsyncData(
      current.copyWith(
        foreground: foreground,
        viewedHostId: nextHost,
        viewedSessionId: nextSession,
        clearViewedTarget: nextHost == null,
      ),
    );
    if (current.foreground && !foreground) {
      for (final entry in current.entries) {
        if (entry.pending &&
            !entry.hidden &&
            !entry.dismissed &&
            entry.target == NoticeTarget.inApp) {
          unawaited(_migrate(entry));
        }
      }
    }
  }

  Future<NoticeDelivery> receive(Notice notice) async {
    if (_resolved.contains(notice.identity)) {
      return const NoticeDelivery(target: NoticeTarget.none);
    }
    if (notice.pinned) return _receivePinned(notice);
    final current = state.requireValue;
    final decision = NoticeDecider().decide(
      notice: notice,
      preferences: current.preferences,
      foreground: current.foreground,
      viewedHostId: current.viewedHostId,
      viewedSessionId: current.viewedSessionId,
      seen: _seen,
    );
    if (decision.target == NoticeTarget.none) {
      return const NoticeDelivery(target: NoticeTarget.none);
    }
    var target = decision.target;
    String? degradedReason;
    if (target == NoticeTarget.system) {
      if (!_permissionGranted) {
        target = NoticeTarget.inApp;
        degradedReason = 'notificationPermissionUnavailable'.tr();
      }
    }
    final latest = state.requireValue;
    state = AsyncData(
      latest.copyWith(
        entries: [
          ...latest.entries,
          NoticeEntry(
            notice: notice,
            target: target,
            unread: true,
            pending: notice.requiresAttention,
          ),
        ],
      ),
    );
    if (target == NoticeTarget.system) {
      try {
        await ref.read(noticeSinkProvider).show(notice);
      } on Object catch (error) {
        target = NoticeTarget.inApp;
        degradedReason = error.toString();
        _replaceEntry(
          notice.identity,
          (entry) => entry.copyWith(target: NoticeTarget.inApp),
        );
      }
    }
    if (_resolved.contains(notice.identity)) {
      await ref.read(noticeSinkProvider).cancel(notice);
      return const NoticeDelivery(target: NoticeTarget.none);
    }
    final delivered = state.requireValue.entries
        .where((entry) => entry.notice.identity == notice.identity)
        .first;
    if (delivered.dismissed) {
      await ref.read(noticeSinkProvider).cancel(notice);
    }
    if (_pendingLaunchTap == notice.identity) {
      _pendingLaunchTap = null;
      acknowledge(notice.identity);
      state = AsyncData(
        state.requireValue.copyWith(pendingRoute: notice.route),
      );
    }
    if (degradedReason != null) {
      ref
          .read(appLogProvider)
          .record(AppEvent.platformError, error: StateError(degradedReason));
    }
    return NoticeDelivery(target: target, degradedReason: degradedReason);
  }

  Future<NoticeDelivery> _receivePinned(Notice notice) async {
    final removed = _removeExpiredPinned();
    if (removed.isNotEmpty) await _persistPinnedNotices(prune: false);

    final current = state.requireValue;
    final existing = current.entries
        .where((entry) => entry.notice.identity == notice.identity)
        .firstOrNull;
    final wasSeen = !_seen.add(notice.identity);
    if (existing == null) {
      state = AsyncData(
        current.copyWith(
          entries: [
            ...current.entries,
            NoticeEntry(
              notice: notice,
              target: NoticeTarget.inApp,
              unread: true,
            ),
          ],
        ),
      );
    } else {
      final merged = Notice(
        id: notice.id,
        kind: notice.kind,
        title: notice.title,
        body: notice.body,
        createdAt: existing.notice.createdAt,
        hostId: notice.hostId ?? existing.notice.hostId,
        sessionId: notice.sessionId ?? existing.notice.sessionId,
        accountId: notice.accountId ?? existing.notice.accountId,
        route: notice.route ?? existing.notice.route,
        update: notice.update ?? existing.notice.update,
      );
      _replaceEntry(notice.identity, (entry) => entry.copyWith(notice: merged));
    }
    final saved = await _persistPinnedNotices(prune: false);
    if (!saved) {
      return const NoticeDelivery(target: NoticeTarget.none, stored: false);
    }
    if (existing != null || wasSeen) {
      return const NoticeDelivery(target: NoticeTarget.none);
    }
    if (!current.preferences.allows(notice.kind)) {
      return const NoticeDelivery(target: NoticeTarget.none);
    }
    var target = state.requireValue.foreground
        ? NoticeTarget.inApp
        : NoticeTarget.system;
    String? degradedReason;
    if (target == NoticeTarget.system && !_permissionGranted) {
      target = NoticeTarget.inApp;
      degradedReason = 'notificationPermissionUnavailable'.tr();
    }
    _replaceEntry(notice.identity, (entry) => entry.copyWith(target: target));
    if (target == NoticeTarget.system) {
      try {
        await ref.read(noticeSinkProvider).show(notice);
      } on Object catch (error) {
        target = NoticeTarget.inApp;
        degradedReason = error.toString();
        _replaceEntry(
          notice.identity,
          (entry) => entry.copyWith(target: NoticeTarget.inApp),
        );
      }
    }
    if (degradedReason != null) {
      ref
          .read(appLogProvider)
          .record(AppEvent.platformError, error: StateError(degradedReason));
    }
    return NoticeDelivery(target: target, degradedReason: degradedReason);
  }

  void markInitialStateReady() {
    _pendingLaunchTap = null;
  }

  Future<void> _migrate(NoticeEntry entry) async {
    final id = entry.notice.identity;
    final current = state.requireValue;
    if (!current.preferences.allows(entry.notice.kind)) return;
    _replaceEntry(id, (entry) => entry.copyWith(target: NoticeTarget.system));
    try {
      if (!_permissionGranted) {
        throw StateError('system notification permission unavailable');
      }
      await ref.read(noticeSinkProvider).show(entry.notice);
      final latest = state.requireValue.entries
          .where((entry) => entry.notice.identity == id)
          .firstOrNull;
      if (latest == null || !latest.pending || latest.dismissed) {
        await ref.read(noticeSinkProvider).cancel(entry.notice);
        return;
      }
      _replaceEntry(id, (entry) => entry.copyWith(target: NoticeTarget.system));
    } on Object catch (error) {
      ref.read(appLogProvider).record(AppEvent.platformError, error: error);
      _replaceEntry(id, (entry) => entry.copyWith(target: NoticeTarget.inApp));
    }
  }

  Future<void> resolve(String id) async {
    _resolved.add(id);
    final entry = state.requireValue.entries
        .where((entry) => entry.notice.identity == id)
        .firstOrNull;
    if (entry == null) return;
    _replaceEntry(id, (entry) => entry.copyWith(pending: false, hidden: true));
    // 只有真正提交过系统通知的条目才需要撤回；应用内条目没有可撤回的通知。 见 docs/architecture.md
    if (entry.target == NoticeTarget.system) {
      await _cancelNotice(id, state.requireValue);
    }
  }

  void _replaceEntry(String id, NoticeEntry Function(NoticeEntry) update) {
    state = AsyncData(
      state.requireValue.copyWith(
        entries: [
          for (final entry in state.requireValue.entries)
            entry.notice.identity == id ? update(entry) : entry,
        ],
      ),
    );
  }

  void expire(String id) =>
      _replaceEntry(id, (entry) => entry.copyWith(hidden: true));

  void acknowledge(String id) {
    final current = state.requireValue;
    final entry = current.entries
        .where((entry) => entry.notice.identity == id)
        .firstOrNull;
    state = AsyncData(
      current.copyWith(
        entries: [
          for (final entry in current.entries)
            entry.notice.identity == id
                ? entry.copyWith(unread: false, dismissed: true)
                : entry,
        ],
      ),
    );
    // 只有真正提交过系统通知的条目才需要撤回；应用内条目没有可撤回的通知。 见 docs/architecture.md
    if (entry?.target == NoticeTarget.system) {
      unawaited(_cancelNotice(id, current));
    }
    if (entry?.notice.pinned ?? false) {
      unawaited(_persistPinnedNotices().then((_) {}));
    }
  }

  void dismiss(String id) {
    final current = state.requireValue;
    state = AsyncData(
      current.copyWith(
        entries: [
          for (final entry in current.entries)
            entry.notice.identity == id
                ? entry.copyWith(dismissed: true)
                : entry,
        ],
      ),
    );
  }

  void clearPendingRoute() {
    state = AsyncData(state.requireValue.copyWith(clearPendingRoute: true));
  }

  void _handleSystemTap(String id) {
    if (state.hasValue) {
      _matchTap(id);
    } else {
      _pendingLaunchTap = id;
    }
  }

  void _matchTap(String id) {
    final entry = state.requireValue.entries
        .where((candidate) => candidate.notice.identity == id)
        .firstOrNull;
    if (entry == null || !_consumedTaps.add(id)) return;
    acknowledge(id);
    state = AsyncData(
      state.requireValue.copyWith(pendingRoute: entry.notice.route),
    );
  }

  Notice _findNotice(String id, NotificationsState current) => current.entries
      .where((entry) => entry.notice.identity == id)
      .first
      .notice;

  Future<void> _cancelNotice(String id, NotificationsState current) async {
    try {
      await ref.read(noticeSinkProvider).cancel(_findNotice(id, current));
    } on Object catch (error) {
      ref.read(appLogProvider).record(AppEvent.platformError, error: error);
    }
  }
}
