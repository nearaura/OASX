import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/ui/common/app_overlay.dart';
import 'package:oasx/ui/common/component/discard_guard.dart';
import 'package:oasx/ui/common/component/empty_view.dart';
import 'package:oasx/ui/common/component/progress_halo.dart';
import 'package:oasx/ui/common/component/sheet_navigator.dart';
import 'package:oasx/ui/common/component/sheet_title_bar.dart';
import 'package:oasx/ui/common/component/smooth_size.dart';
import 'package:oasx/ui/common/component/undo_notice_window.dart';
import 'package:oasx/ui/common/feedback.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/common/style/style_gap.dart';
import 'package:oasx/ui/home/component_gallery/component_showcase_section.dart';
import 'package:oasx/ui/themes/theme.dart';

@RoutePage(name: 'ComponentGalleryFeedbackRoute')
class ComponentFeedbackView extends StatefulWidget {
  const ComponentFeedbackView({super.key});

  static const path = 'componentfeedbackview';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'home',
      id: 'component_gallery_feedback',
      label: '反馈与空态',
      title: '反馈与空态',
    ),
  };

  @override
  State<ComponentFeedbackView> createState() => _ComponentFeedbackViewState();
}

class _ComponentFeedbackViewState extends State<ComponentFeedbackView> {
  final _edits = TextEditingController();
  final _log = <String>[];
  double? _progress = 0.65;
  var _grown = false;

  @override
  void dispose() {
    _edits.dispose();
    super.dispose();
  }

  void _note(String line) => setState(() {
    _log.insert(0, line);
    if (_log.length > 4) _log.removeLast();
  });

  Future<void> _undoDemo() async {
    final messenger = ScaffoldMessenger.of(context);
    final intent = reserveUndoNotice(messenger);
    final closed = Completer<void>();
    var undone = false;
    var committed = false;
    final lease = intent.claim(
      identity: Object(),
      canUndo: () => !undone && !committed,
      cancel: () => undone = true,
      commit: () {
        committed = true;
        return true;
      },
      windowClosed: closed.future,
    );
    if (lease == null) {
      _note('上一个撤销窗口还没结束');
      return;
    }
    final notice = messenger.showSnackBar(
      SnackBar(
        content: const Text('已归档 1 个会话'),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: '撤销',
          onPressed: () {
            undone = true;
            if (!closed.isCompleted) closed.complete();
            _note('已撤销');
          },
        ),
      ),
    );
    lease.attach(messenger, notice);
    unawaited(
      notice.closed.then((_) {
        if (!closed.isCompleted) closed.complete();
      }),
    );
    _note('已归档(等窗口结束)');
  }

  @override
  Widget build(BuildContext context) => ComponentGalleryPage(
    title: '反馈与空态',
    intro: '轻提示、空态、进度光环、尺寸过渡、撤销窗口、弹层外壳与离开确认。',
    sections: [
      ComponentShowcaseSection(
        title: 'showFeedback',
        note: '排队显示;带 action 的插队立刻显示,并按字数多留一点时间。',
        children: [
          [
            FilledButton.tonal(
              onPressed: () => showFeedback(context, '操作已保存'),
              child: const Text('普通提示'),
            ),
            FilledButton.tonal(
              onPressed: () => showFeedback(
                context,
                '已删除 1 个任务',
                action: FeedbackAction(
                  label: '撤销',
                  onTap: () => _note('撤销了一次删除'),
                ),
              ),
              child: const Text('带撤销'),
            ),
          ].row(spacing: 8),
          Text(
            '时长: ${feedbackDurationFor('操作已保存').inMilliseconds}ms / '
            '${feedbackDurationFor('这是一句明显更长的提示，用来验证按字数加时').inMilliseconds}ms',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'UndoNoticeWindow',
        note: '同一 Messenger 只有一个撤销窗口;新的有效占用会立刻结束旧的。',
        children: [
          FilledButton.tonal(onPressed: _undoDemo, child: const Text('演示撤销窗口')),
          for (final line in _log)
            Text(line, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
      ComponentShowcaseSection(
        title: 'DiscardGuard',
        note: 'isDirty 为真时问「放弃修改？」;只保留返回与手势,弹层拖动那一层不属于 OASX。',
        children: [
          DiscardGuard(
            listenable: _edits,
            isDirty: () => _edits.text.isNotEmpty,
            child: TextField(
              controller: _edits,
              decoration: const InputDecoration(
                labelText: '改点东西,再点下面的按钮',
                isDense: true,
              ),
            ),
          ),
          FilledButton.tonal(
            onPressed: () async {
              final leave = await DiscardGuard.confirmLeave(context);
              if (context.mounted) _note(leave ? '可以离开' : '留下了');
            },
            child: const Text('尝试离开'),
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'EmptyView',
        note: '空态 / 失败 / 还没有:一处圆底图形、一行标题、一句说明、最多一个按钮。',
        children: [
          EmptyView(
            icon: Icons.schedule,
            title: '还没有自动化任务',
            message: '定时让它帮你跑一遍',
            actionLabel: '新建',
            onAction: () => _note('新建'),
          ),
          const EmptyView(
            icon: Icons.wifi_off,
            title: '连不上',
            message: '检查网络后重试',
            compact: true,
          ),
          const EmptyView(
            art: Icon(Icons.extension_outlined, size: 40),
            title: '用 art 换掉圆底',
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'ProgressHalo',
        note: 'value 为 null 时是短弧慢转;数值变化 480ms 过渡;减少动画时静止。',
        children: [
          [
            ProgressHalo(
              value: _progress,
              child: Text('${(_progress! * 100).round()}%'),
            ),
            const SizedBox(width: 16),
            const ProgressHalo(size: 96, strokeWidth: 3),
          ].row(),
          [
            TextButton(
              onPressed: () => setState(() {
                _progress = _progress == null ? 0.65 : null;
              }),
              child: Text(_progress == null ? '回到确定态' : '切到不确定态'),
            ),
            TextButton(
              onPressed: () => setState(() {
                _progress = ((_progress ?? 0) + 0.2).clamp(0.0, 1.0);
              }),
              child: const Text('加 20%'),
            ),
          ].row(),
        ],
      ),
      ComponentShowcaseSection(
        title: 'SmoothSize',
        note: '零时长(关闭动画)时直接布局,不会在 performLayout 里重新标脏。',
        children: [
          SmoothSize(
            duration: AppMotion.of(context, AppMotion.standard),
            curve: AppMotion.std,
            child: Text(_grown ? '展开的内容' : '收起的内容')
                .center()
                .sizedBox(height: _grown ? 96 : 40),
          ).container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.onSurface
                  .withValues(alpha: 0.05),
              borderRadius: AppShape.radiusSm,
            ),
          ),
          TextButton(
            onPressed: () => setState(() => _grown = !_grown),
            child: const Text('切换高度'),
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'showAppSheet / SheetNavigator / SheetTitleBar',
        note: '弹层内自己持有页面栈:进二级页是 push,标题栏据此把关闭换成返回。',
        children: [
          FilledButton.tonal(
            onPressed: () => showAppSheet<void>(
              context: context,
              builder: (context) =>
                  SheetNavigator(root: (_) => const _SheetDemoRoot()),
            ),
            child: const Text('打开弹层'),
          ),
        ],
      ),
    ],
  );
}

class _SheetDemoRoot extends StatelessWidget {
  const _SheetDemoRoot();

  @override
  Widget build(BuildContext context) {
    final sheet = SheetNavigator.of(context);
    return [
      const SheetTitleBar('弹层标题'),
      [
        const SheetSectionLabel('一整组'),
        const Text('标题栏在根页画关闭,进二级页画返回;按键与标题首行同一中线。')
            .paddingDirectional(horizontal: SheetTitleBar.inset, vertical: 8),
        FilledButton.tonal(
          onPressed: () => sheet.push((_) => const _SheetDemoPage()),
          child: const Text('进二级页'),
        ).paddingDirectional(horizontal: SheetTitleBar.inset),
      ].column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
      ),
    ].column(mainAxisSize: MainAxisSize.min, spacing: 4);
  }
}

class _SheetDemoPage extends StatelessWidget {
  const _SheetDemoPage();

  @override
  Widget build(BuildContext context) => [
    SheetTitleBar(
      '二级页',
      actions: [
        SheetIconButton(
          icon: Icons.check,
          tooltip: '完成',
          onPressed: () => Navigator.pop(context),
        ),
      ],
    ),
    const Text('选完这一层就 pop 回上一页,弹层本身不动。')
        .paddingDirectional(horizontal: SheetTitleBar.inset, vertical: 8),
  ].column(mainAxisSize: MainAxisSize.min, spacing: 4);
}
