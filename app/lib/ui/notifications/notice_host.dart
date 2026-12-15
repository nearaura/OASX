import 'dart:async';
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/notices/notice.dart';
import 'package:oasx/state/notifications/notifications_state.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';
import 'package:oasx/ui/themes/motion.dart';
import 'package:oasx/ui/themes/semantic_colors.dart';

class NoticeHost extends ConsumerStatefulWidget {
  const NoticeHost({required this.child, required this.onRoute, super.key});

  final Widget child;
  final Future<void> Function(NoticeRoute route) onRoute;

  @override
  ConsumerState<NoticeHost> createState() => _NoticeHostState();
}

class _NoticeHostState extends ConsumerState<NoticeHost> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(notificationsProvider.notifier).markInitialStateReady();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(notificationsProvider, (previous, next) {
      final route = next.asData?.value.pendingRoute;
      if (route == null) return;
      unawaited(widget.onRoute(route));
      ref.read(notificationsProvider.notifier).clearPendingRoute();
    });
    final banners =
        ref.watch(notificationsProvider).asData?.value.banners ?? [];
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        Positioned(
          top: 12,
          left: 12,
          right: 12,
          child: SafeArea(
            bottom: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                for (final entry in banners.take(3))
                  _NoticeBanner(
                    key: ValueKey(entry.notice.identity),
                    kind: entry.notice.kind,
                    title: entry.notice.title,
                    body: entry.notice.body,
                    tone: entry.notice.tone,
                    duration: entry.notice.requiresAttention
                        ? const Duration(seconds: 5)
                        : const Duration(seconds: 1),
                    onTap: () => _activate(entry.notice),
                    onDismiss: () => ref
                        .read(notificationsProvider.notifier)
                        .dismiss(entry.notice.identity),
                    onExpire: () => ref
                        .read(notificationsProvider.notifier)
                        .expire(entry.notice.identity),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _activate(Notice notice) async {
    final controller = ref.read(notificationsProvider.notifier);
    controller.acknowledge(notice.identity);
    final route = notice.route;
    if (route == null) return;
    await widget.onRoute(route);
  }
}

const _bannerRadius = 12.0;
const _flowStroke = 2.0;

class _NoticeBanner extends StatefulWidget {
  const _NoticeBanner({
    required this.kind,
    required this.title,
    required this.body,
    required this.tone,
    required this.duration,
    required this.onTap,
    required this.onDismiss,
    required this.onExpire,
    super.key,
  });

  final NoticeKind kind;
  final String title;
  final String body;
  final NoticeTone tone;
  final Duration duration;
  final VoidCallback onTap;
  final VoidCallback onDismiss;
  final VoidCallback onExpire;

  @override
  State<_NoticeBanner> createState() => _NoticeBannerState();
}

class _NoticeBannerState extends State<_NoticeBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flow;
  Timer? _timer;
  bool? _reduced;

  @override
  void initState() {
    super.initState();
    _flow = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );
    _startTimer();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = AppMotion.reduced(context);
    if (reduced == _reduced) return;
    _reduced = reduced;
    if (reduced) {
      _flow.stop();
      _flow.value = 0.25;
    } else {
      _flow.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant _NoticeBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.body != widget.body) _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer(widget.duration, widget.onExpire);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _flow.dispose();
    super.dispose();
  }

  Color _flowColor(BuildContext context) {
    final colors = OasxColors.of(context);
    return switch (widget.kind) {
      NoticeKind.complete => colors.success,
      NoticeKind.failure => colors.danger,
      NoticeKind.approval => colors.warning,
      NoticeKind.question ||
      NoticeKind.announcement ||
      NoticeKind.host => colors.info,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final flowColor = _flowColor(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: CustomPaint(
        key: const ValueKey('notice-banner-flow'),
        foregroundPainter: _BannerFlowPainter(
          progress: _flow,
          color: flowColor,
          radius: _bannerRadius,
        ),
        child: LiquidSurface.overlay(
          radius: _bannerRadius,
          child: InkWell(
            borderRadius: BorderRadius.circular(_bannerRadius),
            onTap: widget.onTap,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                  child: Icon(switch (widget.tone) {
                    NoticeTone.success => Icons.check_circle_outline,
                    NoticeTone.warning => Icons.warning_amber_rounded,
                    NoticeTone.danger => Icons.error_outline,
                    _ => Icons.info_outline,
                  }),
                ),
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 48,
                  child: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: widget.onDismiss,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BannerFlowPainter extends CustomPainter {
  _BannerFlowPainter({
    required this.progress,
    required this.color,
    required this.radius,
  }) : super(repaint: progress);

  final Animation<double> progress;
  final Color color;
  final double radius;

  static const _tailLength = 72.0;
  static const _tailSteps = 18;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    const inset = _flowStroke / 2;
    final rrect = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(inset),
      Radius.circular((radius - inset).clamp(0, double.infinity)),
    );
    final metrics = (Path()..addRRect(rrect)).computeMetrics();
    PathMetric? metric;
    for (final candidate in metrics) {
      metric = candidate;
      break;
    }
    if (metric == null) return;
    final length = metric.length;
    if (length <= 0) return;
    final head = (progress.value % 1) * length;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _flowStroke
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < _tailSteps; i++) {
      final t0 = i / _tailSteps;
      final t1 = (i + 1) / _tailSteps;
      paint.color = color.withValues(alpha: 0.7 * t1 * t1);
      _drawArc(
        canvas,
        metric,
        length,
        head - _tailLength + _tailLength * t0,
        head - _tailLength + _tailLength * t1,
        paint,
      );
    }
    paint.color = color.withValues(alpha: 0.95);
    _drawArc(canvas, metric, length, head - 4, head, paint);
  }

  void _drawArc(
    Canvas canvas,
    PathMetric metric,
    double length,
    double from,
    double to,
    Paint paint,
  ) {
    if (to - from >= length) {
      canvas.drawPath(metric.extractPath(0, length), paint);
      return;
    }
    final a = _wrap(from, length);
    final b = _wrap(to, length);
    if (a <= b) {
      canvas.drawPath(metric.extractPath(a, b), paint);
    } else {
      canvas.drawPath(metric.extractPath(a, length), paint);
      canvas.drawPath(metric.extractPath(0, b), paint);
    }
  }

  double _wrap(double x, double length) {
    final m = x % length;
    return m < 0 ? m + length : m;
  }

  @override
  bool shouldRepaint(covariant _BannerFlowPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.radius != radius;
}
