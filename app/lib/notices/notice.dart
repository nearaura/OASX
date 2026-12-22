import 'dart:convert';

enum NoticeKind {
  complete,
  failure,
  approval,
  question,
  announcement,
  update,
  host,
}

enum NoticeTone { info, success, warning, danger }

enum NoticeRouteDestination { host, oasxAbout, oasUpdate }

final class NoticeRoute {
  const NoticeRoute({
    required this.hostId,
    this.sessionId,
    this.instanceId,
    this.destination = NoticeRouteDestination.host,
  });

  const NoticeRoute.oasxAbout()
    : hostId = '',
      sessionId = null,
      instanceId = null,
      destination = NoticeRouteDestination.oasxAbout;

  const NoticeRoute.oasUpdate({
    required this.hostId,
    this.instanceId,
    this.sessionId,
  }) : destination = NoticeRouteDestination.oasUpdate;

  final String hostId;
  final String? sessionId;
  final String? instanceId;
  final NoticeRouteDestination destination;

  String get path => switch (destination) {
    NoticeRouteDestination.host =>
      '/instances/${Uri.encodeComponent(hostId)}/overview',
    NoticeRouteDestination.oasxAbout => '/settings/aboutview',
    NoticeRouteDestination.oasUpdate =>
      '/instances/${Uri.encodeComponent(instanceId ?? hostId)}/update',
  };
}

enum NoticeUpdateObject { oasx, oas }

final class NoticeUpdate {
  const NoticeUpdate({
    required this.object,
    required this.version,
    this.build,
    this.notes = '',
    this.source,
    this.sourceUrl,
    this.publishedAt,
    this.platform,
    this.channel,
    this.hostId,
    this.instanceId,
  });

  final NoticeUpdateObject object;
  final String version;
  final String? build;
  final String notes;
  final String? source;
  final String? sourceUrl;
  final DateTime? publishedAt;
  final String? platform;
  final String? channel;
  final String? hostId;
  final String? instanceId;
}

final class Notice {
  const Notice({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
    this.hostId,
    this.sessionId,
    this.route,
    this.accountId,
    this.update,
  });

  final String id;
  final NoticeKind kind;
  final String title;
  final String body;
  final DateTime createdAt;
  final String? hostId;
  final String? sessionId;
  final NoticeRoute? route;
  final String? accountId;
  final NoticeUpdate? update;

  String get identity => jsonEncode([accountId, hostId, id]);

  NoticeTone get tone => switch (kind) {
    NoticeKind.complete => NoticeTone.success,
    NoticeKind.failure => NoticeTone.danger,
    NoticeKind.approval || NoticeKind.question => NoticeTone.warning,
    NoticeKind.announcement ||
    NoticeKind.update ||
    NoticeKind.host => NoticeTone.info,
  };

  bool get requiresAttention =>
      kind == NoticeKind.approval || kind == NoticeKind.question;

  // 更新与公告是常驻条目：保留半年，到期删除整条记录，不提供手动删除。 见 docs/openspec/changes/release-and-update/design.md
  bool get pinned =>
      kind == NoticeKind.update || kind == NoticeKind.announcement;
}
