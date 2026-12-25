import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';
import 'package:oasx/ui/themes/motion.dart';

// 全 App 弹对话框的唯一入口,用法同 `showDialog`。 标准档就是 `showDialog`;灵动档(`AppMotion.fluid`)下多一段 10% 的缩放, 收起时快速缩小淡出,不多离屏层。形态参考 dsh-go 的 `app_dialog`,见 `THIRD_PARTY_NOTICES.md`。 见 docs/openspec/changes/component-system/design.md
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  final backgroundKey = LiquidGlassScope.of(context);
  final fluid = AppMotion.fluid(context);
  return showDialog<T>(
    context: context,
    barrierColor: Theme.of(context).colorScheme.scrim.withValues(alpha: .18),
    animationStyle: fluid
        ? AnimationStyle(
            duration: AppMotion.popCurve.duration,
            reverseDuration: AppMotion.quick,
            // 路由整体先淡入;弹簧要走满,淡入不用等它。 见 docs/openspec/changes/component-system/design.md
            curve: const Interval(0, 0.35, curve: Curves.easeOut),
            reverseCurve: Curves.easeOut,
          )
        : null,
    builder: (context) {
      // 外层只负责路由和定位，表面、阴影和描边全部由液态玻璃层绘制。 见 docs/openspec/changes/add-notification-system/design.md$6
      final dialog = Dialog(
        backgroundColor: Colors.transparent,
        constraints: const BoxConstraints(maxWidth: 560),
        elevation: 0,
        shape: const Border(),
        clipBehavior: Clip.none,
        child: LiquidSurface.overlay(
          backgroundKey: backgroundKey,
          child: builder(context).paddingAll(16),
        ),
      );
      return fluid ? _DialogPop(child: dialog) : dialog;
    },
  );
}

// 灵动档的弹出缩放:只跟路由动画走,路由收完即停。 见 docs/openspec/changes/component-system/design.md
class _DialogPop extends StatefulWidget {
  const _DialogPop({required this.child});

  final Widget child;

  @override
  State<_DialogPop> createState() => _DialogPopState();
}

class _DialogPopState extends State<_DialogPop> {
  static const _from = 0.9;

  CurvedAnimation? _curved;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context)?.animation;
    if (route == null || _curved?.parent == route) return;
    _curved?.dispose();
    _curved = CurvedAnimation(
      parent: route,
      curve: AppMotion.popCurve,
      reverseCurve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _curved?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = _curved;
    if (curved == null) return widget.child;
    return ScaleTransition(
      scale: Tween(begin: _from, end: 1.0).animate(curved),
      child: widget.child,
    );
  }
}

Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  final backgroundKey = LiquidGlassScope.of(context);
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    // 外层不画描边、不做圆角裁切，底部弹层的圆角和边框由玻璃层统一提供。 见 docs/openspec/changes/add-notification-system/design.md$6
    shape: const Border(),
    clipBehavior: Clip.none,
    builder: (context) => LiquidSurface.overlay(
      backgroundKey: backgroundKey,
      child: builder(context)
          .padding(
            EdgeInsets.fromLTRB(
              16,
              16,
              16,
              16 + MediaQuery.viewInsetsOf(context).bottom,
            ),
          )
          .safeArea(),
    ),
  );
}

Future<T?> showAppMenu<T>({
  required BuildContext context,
  required List<(String, T)> items,
}) => showAppDialog<T>(
  context: context,
  builder: (context) => [
    for (final (label, value) in items)
      ListTile(title: Text(label), onTap: () => Navigator.pop(context, value)),
  ].column(mainAxisSize: MainAxisSize.min),
);
