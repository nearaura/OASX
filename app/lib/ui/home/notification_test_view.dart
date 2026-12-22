import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/notices/modal_gate.dart';
import 'package:oasx/notices/notice.dart';
import 'package:oasx/state/community/star_prompt_state.dart';
import 'package:oasx/state/notifications/notifications_state.dart';
import 'package:oasx/ui/common/app_overlay.dart';
import 'package:oasx/ui/common/feedback.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';

@RoutePage(name: 'NotificationTestRoute')
class NotificationTestView extends ConsumerStatefulWidget {
  const NotificationTestView({super.key});

  static const path = 'notificationtestview';
  static final routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'home',
      id: 'notification_test',
      label: 'menuNotificationTest'.tr(),
      title: 'menuNotificationTest'.tr(),
    ),
  };

  @override
  ConsumerState<NotificationTestView> createState() =>
      _NotificationTestViewState();
}

class _NotificationTestViewState extends ConsumerState<NotificationTestView> {
  bool _viewingTarget = false;
  bool _backgroundDelivery = false;
  int _nextId = 0;
  final _owner = 'notification-test-${DateTime.now().microsecondsSinceEpoch}';
  bool _disposed = false;
  bool _requestingModal = false;
  ModalGate? _gate;

  Future<void> _send(NoticeKind kind, {String? title, String? body}) async {
    final id = 'manual-${kind.name}-${_nextId++}';
    final notice = Notice(
      id: id,
      kind: kind,
      title:
          title ??
          switch (kind) {
            NoticeKind.complete => 'noticeTestCompleteTitle'.tr(),
            NoticeKind.failure => 'noticeTestFailureTitle'.tr(),
            NoticeKind.approval => 'noticeTestApprovalTitle'.tr(),
            NoticeKind.question => 'noticeTestQuestionTitle'.tr(),
            NoticeKind.announcement => 'noticeTestAnnouncementTitle'.tr(),
            NoticeKind.update => 'noticeTestUpdateTitle'.tr(),
            NoticeKind.host => 'noticeTestHostTitle'.tr(),
          },
      body: body ?? 'noticeTestDefaultBody'.tr(),
      createdAt: DateTime.now(),
      hostId: 'oas1',
      sessionId: 'notification-test',
      route: const NoticeRoute(hostId: 'oas1', sessionId: 'notification-test'),
      accountId: 'notification-test-$_owner',
    );
    final delivery = await ref
        .read(notificationsProvider.notifier)
        .receive(notice);
    if (mounted && delivery.degradedReason != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'noticeTestSystemUnavailable'.tr().replaceAll(
              '{reason}',
              '${delivery.degradedReason}',
            ),
          ),
        ),
      );
    }
  }

  void _syncVisibility() {
    ref
        .read(notificationsProvider.notifier)
        .setVisibility(
          foreground: !_backgroundDelivery,
          hostId: _backgroundDelivery || !_viewingTarget ? null : 'oas1',
          sessionId: _backgroundDelivery || !_viewingTarget
              ? null
              : 'notification-test',
        );
  }

  Future<void> _showModal() async {
    // 连点或对话框还在打开时再点一次时直接忽略，避免重复申请模态许可。 见 docs/openspec/changes/skeleton/design.md
    if (_requestingModal) return;
    _requestingModal = true;
    ref.read(notificationsProvider.notifier).setVisibility(foreground: true);
    final ModalGate gate = ref.read(modalGateProvider);
    _gate = gate;
    ModalPermit? permit;
    try {
      permit = await gate.acquire(_owner);
      if (!mounted || _disposed) return;
      await showAppDialog<void>(
        context: context,
        builder: (dialogContext) =>
            [
              Text(
                'noticeTestModalTitle'.tr(),
                style: Theme.of(dialogContext).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Text('noticeTestModalBody'.tr()),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text('commonClose'.tr()),
              ).align(alignment: Alignment.centerRight),
            ].column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
            ),
      );
    } on ModalCancelled {
      // 页面关闭时，等待请求由 dispose 取消。 见 docs/openspec/changes/skeleton/design.md
    } finally {
      _requestingModal = false;
      if (permit != null) gate.release(permit);
      if (mounted) _syncVisibility();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _gate?.cancel(_owner);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notices = ref.watch(notificationsProvider).asData?.value;
    return Material(
      type: MaterialType.transparency,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: Text('noticeTestViewingTitle'.tr()),
            subtitle: Text('noticeTestViewingSubtitle'.tr()),
            value: _viewingTarget,
            onChanged: (value) {
              setState(() => _viewingTarget = value);
              _syncVisibility();
            },
          ),
          SwitchListTile(
            title: Text('noticeTestBackgroundTitle'.tr()),
            subtitle: Text('noticeTestBackgroundSubtitle'.tr()),
            value: _backgroundDelivery,
            onChanged: (value) {
              setState(() => _backgroundDelivery = value);
              _syncVisibility();
            },
          ),
          for (final kind in NoticeKind.values)
            ListTile(
              title: Text(
                'noticeTestTrigger'.tr().replaceAll('{kind}', _label(kind)),
              ),
              trailing: const Icon(Icons.notifications_active_outlined),
              onTap: () => _send(kind),
            ),
          ListTile(
            title: Text('noticeTestLongUpdateTitle'.tr()),
            subtitle: Text('noticeTestLongUpdateSubtitle'.tr()),
            trailing: const Icon(Icons.notes_rounded),
            onTap: () => _send(
              NoticeKind.update,
              title: 'noticeTestLongUpdateNoticeTitle'.tr(),
              body: _longUpdateBody,
            ),
          ),
          ListTile(
            title: Text('noticeTestTriggerFeedback'.tr()),
            onTap: () => showFeedback(context, 'feedbackSaved'.tr()),
          ),
          ListTile(
            title: Text('noticeTestRequestModal'.tr()),
            onTap: _showModal,
          ),
          ListTile(
            title: Text('noticeTestTriggerStarPrompt'.tr()),
            subtitle: Text('noticeTestStarPromptSubtitle'.tr()),
            trailing: const Icon(Icons.star_border_rounded),
            onTap: () => ref.read(starPromptPreviewProvider.notifier).request(),
          ),
          ListTile(
            title: Text(
              'noticeTestUnreadCount'.tr().replaceAll(
                '{count}',
                '${notices?.unreadCount ?? 0}',
              ),
            ),
            trailing: TextButton(
              onPressed: () {
                for (final entry in notices?.entries ?? const <NoticeEntry>[]) {
                  if (entry.unread) {
                    ref
                        .read(notificationsProvider.notifier)
                        .acknowledge(entry.notice.identity);
                  }
                }
              },
              child: Text('notificationsMarkAllRead'.tr()),
            ),
          ),
        ],
      ),
    );
  }

  String _label(NoticeKind kind) => switch (kind) {
    NoticeKind.complete => 'noticeTestKindComplete'.tr(),
    NoticeKind.failure => 'noticeTestKindFailure'.tr(),
    NoticeKind.approval => 'noticeTestKindApproval'.tr(),
    NoticeKind.question => 'noticeKindQuestion'.tr(),
    NoticeKind.announcement => 'noticeKindAnnouncement'.tr(),
    NoticeKind.update => 'noticeTestKindUpdate'.tr(),
    NoticeKind.host => 'noticeTestKindHost'.tr(),
  };
}

String get _longUpdateBody => 'noticeTestLongUpdateBody'.tr();
