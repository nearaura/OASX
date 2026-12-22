import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/notices/notice.dart';
import 'package:oasx/state/notifications/notifications_state.dart';
import 'package:oasx/update/update_models.dart';
import 'package:oasx/update/update_notice.dart';

final class NotificationUpdateNoticePort implements UpdateNoticePort {
  const NotificationUpdateNoticePort(this.ref);

  final Ref ref;

  @override
  Future<void> publish(AppUpdateNoticeEvent event) async {
    final isOasx = event.object == UpdateObject.oasx;
    final target = event.target;
    final id = isOasx
        ? 'oasx:${target?.id ?? ''}:${event.version}:${event.build ?? ''}'
        : 'oas:${event.instanceId ?? ''}:${event.version}:${event.build ?? ''}';
    final details = <String>[
      event.version,
      if (event.build != null) '#${event.build}',
      if (isOasx && target != null) target.id,
      if (!isOasx) ...[
        if (event.hostId != null) event.hostId!,
        if (event.instanceId != null) event.instanceId!,
      ],
    ];
    final route = isOasx
        ? const NoticeRoute.oasxAbout()
        : NoticeRoute.oasUpdate(
            hostId: event.hostId ?? '',
            instanceId: event.instanceId,
          );
    final notice = Notice(
      id: id,
      kind: NoticeKind.update,
      title: (isOasx ? 'updateNoticeOasxTitle' : 'updateNoticeOasTitle').tr(),
      body: details.join(' · '),
      createdAt: event.observedAt,
      hostId: isOasx ? null : event.hostId,
      route: route,
      accountId: event.accountId,
      update: NoticeUpdate(
        object: isOasx ? NoticeUpdateObject.oasx : NoticeUpdateObject.oas,
        version: event.version,
        build: event.build,
        notes: event.notes,
        source: event.source,
        sourceUrl: event.sourceUrl,
        publishedAt: event.publishedAt,
        platform: target?.platform.wireName,
        channel: target?.channel.wireName,
        hostId: event.hostId,
        instanceId: event.instanceId,
      ),
    );
    final delivery = await ref
        .read(notificationsProvider.notifier)
        .receive(notice);
    if (!delivery.stored) {
      throw StateError('The update notice could not be stored.');
    }
  }
}
