import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'home',
      id: 'notification_test',
      label: '通知测试',
      title: '通知测试',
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
            NoticeKind.complete => '任务已完成',
            NoticeKind.failure => '任务失败',
            NoticeKind.approval => '等待确认',
            NoticeKind.question => 'OAS 有问题要问',
            NoticeKind.announcement => '系统公告',
            NoticeKind.update => '版本更新',
            NoticeKind.host => '宿主事件',
          },
      body: body ?? '这是通知测试视图触发的临时提醒。',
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
        SnackBar(content: Text('系统通知不可用：${delivery.degradedReason}')),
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
                '模态许可测试',
                style: Theme.of(dialogContext).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              const Text('当前许可由通知测试页持有。'),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('关闭'),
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
            title: const Text('模拟正在查看目标会话'),
            subtitle: const Text('打开时事件应被抑制，切到别的页面时显示应用内横幅。'),
            value: _viewingTarget,
            onChanged: (value) {
              setState(() => _viewingTarget = value);
              _syncVisibility();
            },
          ),
          SwitchListTile(
            title: const Text('模拟后台接收提醒'),
            subtitle: const Text('事件会请求系统通知，便于验证点击和撤回。'),
            value: _backgroundDelivery,
            onChanged: (value) {
              setState(() => _backgroundDelivery = value);
              _syncVisibility();
            },
          ),
          for (final kind in NoticeKind.values)
            ListTile(
              title: Text('触发${_label(kind)}'),
              trailing: const Icon(Icons.notifications_active_outlined),
              onTap: () => _send(kind),
            ),
          ListTile(
            title: const Text('触发超长更新通知'),
            subtitle: const Text('正文是多段更新说明，用于验证卡片展开与「删除」。'),
            trailing: const Icon(Icons.notes_rounded),
            onTap: () => _send(
              NoticeKind.update,
              title: 'v0.9.0 更新说明',
              body: _longUpdateBody,
            ),
          ),
          ListTile(
            title: const Text('触发操作轻提示'),
            onTap: () => showFeedback(context, '操作已保存'),
          ),
          ListTile(title: const Text('申请模态许可'), onTap: _showModal),
          ListTile(
            title: const Text('触发求 star 提示'),
            subtitle: const Text('只预览对话框与模态等待，不写求 star 记录。'),
            trailing: const Icon(Icons.star_border_rounded),
            onTap: () => ref.read(starPromptPreviewProvider.notifier).request(),
          ),
          ListTile(
            title: Text('当前未读：${notices?.unreadCount ?? 0}'),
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
              child: const Text('全部已读'),
            ),
          ),
        ],
      ),
    );
  }

  String _label(NoticeKind kind) => switch (kind) {
    NoticeKind.complete => '任务完成',
    NoticeKind.failure => '任务失败',
    NoticeKind.approval => '待审批',
    NoticeKind.question => '提问',
    NoticeKind.announcement => '公告',
    NoticeKind.update => '版本更新',
    NoticeKind.host => '宿主事件',
  };
}

const _longUpdateBody = '''
本次更新包含 14 项改动，覆盖通知中心、连接稳定性、存储与界面细节。

通知中心
· 重做通知列表：改成卡片流，未读数、类型和来源一眼可见
· 新增「更新」分类，更新和公告常驻列表，需要手动删除才会消失
· 未读通知标题加重，正文默认折叠两行，点开卡片展开全文
· 「全部已读」只清未读，不会移除任何条目

连接与同步
· 弱网重连后重新拉取一次会话快照，避免界面停在旧状态
· 修复切换实例后仍收到上一个实例通知的问题
· 心跳超时改为指数退避，最多重试 6 次

存储
· 过期键清理改为分批执行，启动时不再长时间占用数据库
· 修复存储异常页在 Windows 上没有窗口标题栏的问题

界面细节
· 通知卡片左侧图标改为纯色，去掉方形底色
· 深色主题下语义色对比度提升
· 若干文案与间距调整

已知问题
· Windows 首次启动偶发窗口不居中，计划下个版本修复
· 更新通知暂不渲染富文本，保留纯文本换行
''';
