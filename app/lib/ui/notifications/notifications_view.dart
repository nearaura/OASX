import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/notices/notice.dart';
import 'package:oasx/state/notifications/notifications_state.dart';
import 'package:oasx/themes/surfaces.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/themes/glass.dart';
import 'package:oasx/ui/themes/oasx_glyphs.dart';
import 'package:oasx/ui/themes/semantic_colors.dart';

@RoutePage(name: 'NotificationsRoute')
class NotificationsView extends ConsumerStatefulWidget {
  const NotificationsView({super.key});

  static const path = 'notificationsview';
  static final routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'home',
      id: 'notifications',
      label: 'menuNotifications'.tr(),
      title: 'menuNotifications'.tr(),
    ),
  };

  @override
  ConsumerState<NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends ConsumerState<NotificationsView> {
  _Filter _filter = _Filter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(ref.read(notificationsProvider.notifier).pruneExpired());
      }
    });
  }

  void _readAll(List<NoticeEntry> entries) {
    final controller = ref.read(notificationsProvider.notifier);
    for (final entry in entries) {
      if (entry.unread) controller.acknowledge(entry.notice.identity);
    }
  }

  Future<void> _open(Notice notice) async {
    ref.read(notificationsProvider.notifier).acknowledge(notice.identity);
    final route = notice.route;
    if (route == null) return;
    await context.router.navigatePath(route.path);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationsProvider).asData?.value;
    final entries = (state?.entries ?? const <NoticeEntry>[]).reversed.toList(
      growable: false,
    );
    final unread = state?.unreadCount ?? 0;
    final shown = entries
        .where((entry) => _filter.matches(entry.notice.kind))
        .toList(growable: false);
    final now = DateTime.now();
    return [
          _Toolbar(
            unread: unread,
            onReadAll: unread == 0 ? null : () => _readAll(entries),
          ),
          _FilterBar(
            entries: entries,
            selected: _filter,
            onSelect: (filter) => setState(() => _filter = filter),
          ),
          (shown.isEmpty
                  ? _EmptyState(
                      hint: entries.isEmpty
                          ? 'notificationsEmptyAll'.tr()
                          : 'notificationsEmptyCategory'.tr(),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                      itemCount: shown.length,
                      itemBuilder: (context, index) {
                        final entry = shown[index];
                        final controller = ref.read(
                          notificationsProvider.notifier,
                        );
                        return _NoticeCard(
                          key: ValueKey(entry.notice.identity),
                          entry: entry,
                          now: now,
                          onOpen: () => _open(entry.notice),
                          onRead: () =>
                              controller.acknowledge(entry.notice.identity),
                        ).paddingOnly(bottom: 10);
                      },
                    ))
              .expandedFlex(),
        ]
        .column()
        .constrainedBox(constraints: const BoxConstraints(maxWidth: 680))
        .center();
  }
}

enum _Filter {
  all,
  attention,
  outcome,
  bulletin,
  update;

  String get label => switch (this) {
    _Filter.all => 'notificationsFilterAll'.tr(),
    _Filter.attention => 'notificationsFilterAttention'.tr(),
    _Filter.outcome => 'notificationsFilterOutcome'.tr(),
    _Filter.bulletin => 'noticeKindAnnouncement'.tr(),
    _Filter.update => 'noticeKindUpdate'.tr(),
  };

  bool matches(NoticeKind kind) => switch (this) {
    _Filter.all => true,
    _Filter.attention =>
      kind == NoticeKind.approval || kind == NoticeKind.question,
    _Filter.outcome =>
      kind == NoticeKind.complete || kind == NoticeKind.failure,
    _Filter.bulletin =>
      kind == NoticeKind.announcement || kind == NoticeKind.host,
    _Filter.update => kind == NoticeKind.update,
  };
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({required this.unread, required this.onReadAll});

  final int unread;
  final VoidCallback? onReadAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = OasxColors.of(context);
    return [
          Text(
            unread > 0
                ? 'notificationsUnreadCount'.tr().replaceAll(
                    '{count}',
                    '$unread',
                  )
                : 'notificationsNoUnread'.tr(),
            style: theme.textTheme.labelMedium?.copyWith(
              color: unread > 0 ? colors.info : colors.textTertiary,
            ),
          ),
          TextButton(
            onPressed: onReadAll,
            child: Text('notificationsMarkAllRead'.tr()),
          ),
        ]
        .row(mainAxisAlignment: MainAxisAlignment.spaceBetween)
        .padding(const EdgeInsets.fromLTRB(16, 12, 8, 4));
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.entries,
    required this.selected,
    required this.onSelect,
  });

  final List<NoticeEntry> entries;
  final _Filter selected;
  final ValueChanged<_Filter> onSelect;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: [
        for (final filter in _Filter.values)
          FilterChip(
            label: Text(
              '${filter.label} ${entries.where((entry) => filter.matches(entry.notice.kind)).length}',
            ),
            selected: selected == filter,
            onSelected: (_) => onSelect(filter),
            showCheckmark: false,
          ),
      ].row(spacing: 8).sizedBox(height: 40),
    );
  }
}

class _NoticeCard extends StatefulWidget {
  const _NoticeCard({
    required this.entry,
    required this.now,
    required this.onOpen,
    required this.onRead,
    super.key,
  });

  final NoticeEntry entry;
  final DateTime now;
  final VoidCallback onOpen;
  final VoidCallback onRead;

  @override
  State<_NoticeCard> createState() => _NoticeCardState();
}

class _NoticeCardState extends State<_NoticeCard> {
  bool _expanded = false;

  // 点卡片展开正文，同时标记已读；跳转目标只走右下角的文字按钮。 见 docs/openspec/changes/add-notification-system/design.md$3
  void _toggle() {
    setState(() => _expanded = !_expanded);
    widget.onRead();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = OasxColors.of(context);
    final notice = widget.entry.notice;
    final tone = _tone(context, notice.kind);
    return GlassSurface(
      tier: GlassTier.card,
      borderRadius: BorderRadius.circular(14),
      onTap: _toggle,
      child:
          [
                Icon(
                  _glyph(notice.kind),
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                [
                      [
                        Text(
                          _kindLabel(notice.kind),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: tone.onContainer,
                          ),
                        ).container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: tone.container,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        if (widget.entry.unread) const _UnreadDot(),
                        const Spacer(),
                        Text(
                          _shortTime(notice.createdAt, widget.now),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.textTertiary,
                          ),
                        ),
                        Icon(
                          _expanded ? OasxGlyphs.caretUp : OasxGlyphs.caretDown,
                          size: 12,
                          color: colors.textTertiary,
                        ),
                      ].row(spacing: 6),
                      Text(
                        notice.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: widget.entry.unread
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ).paddingOnly(top: 6),
                      Text(
                        notice.body,
                        maxLines: _expanded ? null : 2,
                        overflow: _expanded ? null : TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.textTertiary,
                          height: 1.5,
                        ),
                      ).paddingOnly(top: 3),
                      [
                        Icon(
                          Icons.dns_outlined,
                          size: 13,
                          color: colors.textTertiary,
                        ),
                        Text(
                          _source(notice),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.textTertiary,
                          ),
                        ).expandedFlex(),
                        if (notice.route == null)
                          Text(
                            'notificationsViewOnly'.tr(),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.textTertiary,
                            ),
                          )
                        else
                          _CardAction(
                            label: 'commonOpen'.tr(),
                            onPressed: widget.onOpen,
                          ),
                      ].row(spacing: 4).paddingOnly(top: 10),
                    ]
                    .column(crossAxisAlignment: CrossAxisAlignment.start)
                    .expandedFlex(),
              ]
              .row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 10)
              .padding(const EdgeInsets.fromLTRB(14, 12, 12, 12)),
    );
  }
}

// 卡片里的文字按钮，样式与正文同一套字号，不用填充或描边。 见 docs/openspec/changes/add-notification-system/specs/notifications/spec.md
class _CardAction extends StatelessWidget {
  const _CardAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = OasxColors.of(context);
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: Size.zero,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
        textStyle: Theme.of(context).textTheme.labelSmall,
      ),
      child: Text(label, style: TextStyle(color: colors.info)),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.hint});

  final String hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = OasxColors.of(context);
    return [
      Icon(OasxGlyphs.bell, size: 26, color: colors.onInfoContainer)
          .container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: colors.infoContainer,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
          )
          .paddingOnly(bottom: 14),
      Text(
        'notificationsEmptyTitle'.tr(),
        style: theme.textTheme.titleSmall,
      ).paddingOnly(bottom: 6),
      Text(
        hint,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall?.copyWith(color: colors.textTertiary),
      ),
    ].column(mainAxisSize: MainAxisSize.min).center();
  }
}

class _UnreadDot extends StatelessWidget {
  const _UnreadDot();

  @override
  Widget build(BuildContext context) => Container(
    width: 7,
    height: 7,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primary,
      shape: BoxShape.circle,
    ),
  );
}

IconData _glyph(NoticeKind kind) => switch (kind) {
  NoticeKind.complete => OasxGlyphs.checkCircle,
  NoticeKind.failure => OasxGlyphs.xCircleFill,
  NoticeKind.approval => OasxGlyphs.warningCircle,
  NoticeKind.question => OasxGlyphs.question,
  NoticeKind.announcement => OasxGlyphs.megaphone,
  NoticeKind.update => OasxGlyphs.arrowCircleUp,
  NoticeKind.host => OasxGlyphs.tray,
};

({Color container, Color onContainer}) _tone(
  BuildContext context,
  NoticeKind kind,
) {
  final colors = OasxColors.of(context);
  return switch (kind) {
    NoticeKind.complete => (
      container: colors.successContainer,
      onContainer: colors.onSuccessContainer,
    ),
    NoticeKind.failure => (
      container: colors.dangerContainer,
      onContainer: colors.onDangerContainer,
    ),
    NoticeKind.approval => (
      container: colors.warningContainer,
      onContainer: colors.onWarningContainer,
    ),
    NoticeKind.question ||
    NoticeKind.announcement ||
    NoticeKind.update ||
    NoticeKind.host => (
      container: colors.infoContainer,
      onContainer: colors.onInfoContainer,
    ),
  };
}

String _kindLabel(NoticeKind kind) => switch (kind) {
  NoticeKind.complete => 'noticeKindComplete'.tr(),
  NoticeKind.failure => 'noticeKindFailure'.tr(),
  NoticeKind.approval => 'noticeKindApproval'.tr(),
  NoticeKind.question => 'noticeKindQuestion'.tr(),
  NoticeKind.announcement => 'noticeKindAnnouncement'.tr(),
  NoticeKind.update => 'noticeKindUpdate'.tr(),
  NoticeKind.host => 'noticeKindHost'.tr(),
};

// 今天只给时刻，昨天给「昨天」，年内更早给月日。 见 docs/openspec/changes/add-notification-system/specs/notifications/spec.md
String _shortTime(DateTime time, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(time.year, time.month, time.day);
  final delta = today.difference(day).inDays;
  if (delta <= 0) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
  if (delta == 1) return 'notificationsYesterday'.tr();
  if (time.year == now.year) {
    return 'notificationsMonthDay'
        .tr()
        .replaceAll('{month}', '${time.month}')
        .replaceAll('{day}', '${time.day}');
  }
  return '${time.year}/${time.month}/${time.day}';
}

String _source(Notice notice) {
  final update = notice.update;
  if (update != null) {
    final object = update.object == NoticeUpdateObject.oasx ? 'OASX' : 'OAS';
    final details = update.object == NoticeUpdateObject.oasx
        ? [update.platform, update.channel].whereType<String>()
        : [
            update.hostId ?? notice.hostId,
            update.instanceId,
          ].whereType<String>();
    final label = details.where((value) => value.isNotEmpty).join(' / ');
    return label.isEmpty ? object : '$object · $label';
  }
  final host = notice.hostId;
  final session = notice.sessionId;
  if (host == null && session == null) return 'notificationsSourceSystem'.tr();
  if (session == null) return host!;
  return '$host / $session';
}
