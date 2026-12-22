import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/update/update_models.dart';

final updateNoticePortProvider = Provider<UpdateNoticePort>(
  (ref) => const NoopUpdateNoticePort(),
);

abstract interface class UpdateNoticePort {
  Future<void> publish(AppUpdateNoticeEvent event);
}

final class NoopUpdateNoticePort implements UpdateNoticePort {
  const NoopUpdateNoticePort();

  @override
  Future<void> publish(AppUpdateNoticeEvent event) async {}
}

// The update domain's only bridge into notifications; the notification domain owns the record. 见 docs/release.md
final class AppUpdateNoticeEvent {
  const AppUpdateNoticeEvent({
    required this.object,
    required this.version,
    required this.build,
    required this.notes,
    required this.source,
    required this.observedAt,
    this.sourceUrl,
    this.target,
    this.hostId,
    this.instanceId,
    this.accountId,
    this.publishedAt,
  });

  factory AppUpdateNoticeEvent.oasx({
    required UpdateCandidate candidate,
    required UpdateTarget target,
    required DateTime observedAt,
  }) => AppUpdateNoticeEvent(
    object: UpdateObject.oasx,
    version: candidate.version.name,
    build: candidate.version.build?.toString(),
    notes: candidate.release.notes,
    source: candidate.release.sourceId,
    sourceUrl: candidate.release.releasePage?.toString(),
    publishedAt: candidate.release.publishedAt,
    observedAt: observedAt,
    target: target,
  );

  final UpdateObject object;
  final String version;
  final String? build;
  final String notes;
  final String source;
  final String? sourceUrl;
  final DateTime? publishedAt;
  final DateTime observedAt;
  final UpdateTarget? target;
  final String? hostId;
  final String? instanceId;
  final String? accountId;
}
