// 设置 › 壁纸：默认背景或用户自己的图，并排两部小手机；取景、模糊、提亮 / 压暗、换图。 模糊 / 提亮 / 压暗松手后立即重烘，不需要单独的预览入口。 ╭──────╮    ╭──────╮ │ ◖══◗ │    │▒◖══◗▒│      两部手机按屏幕形状，居中间隔 12， │  ▭▭  │    │▒ ▭▭ ▒│      各占卡片内宽的三分之一；在用的那部描主色边 ╰──────╯    ╰──────╯ 默认         自定义 调整位置                                 ›     ┐ 模糊                                   30%     │ ━━━━━━━━━●──────────────────────────────       │ 只在自定义壁纸使用时出现 提亮（浅色）/ 压暗（深色）              20%     │ ━━━━━━●─────────────────────────────────       │ 更换图片                                 ›     ┘ 自定义那部手机显示真实的小烘焙图，拖动滑块时重烘；松手后背后的壁纸才重烘一次。 见 docs/openspec/changes/add-wallpaper-background/design.md

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/appearance_state.dart';
import 'package:oasx/state/wallpaper/wallpaper_state.dart';
import 'package:oasx/themes/surfaces.dart';
import 'package:oasx/ui/common/component/expand_reveal.dart';
import 'package:oasx/ui/common/feedback.dart';
import 'package:oasx/ui/common/wallpaper/wallpaper_backdrop.dart';
import 'package:oasx/ui/common/wallpaper/wallpaper_editor_page.dart';
import 'package:oasx/ui/common/wallpaper/wallpaper_providers.dart';
import 'package:oasx/ui/settings/settings_widgets.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:oasx/ui/themes/backdrop.dart';
import 'package:oasx/ui/themes/interaction/pressable.dart';
import 'package:oasx/ui/themes/motion.dart';
import 'package:oasx/ui/themes/semantic_colors.dart';
import 'package:oasx/ui/themes/wallpaper/wallpaper_render.dart';
import 'package:oasx/wallpaper/custom_wallpaper.dart';
import 'package:oasx/wallpaper/wallpaper_import.dart';

// 卡片里的那一块。 见 docs/openspec/changes/add-wallpaper-background/design.md
class WallpaperSection extends ConsumerStatefulWidget {
  const WallpaperSection({super.key});

  @override
  ConsumerState<WallpaperSection> createState() => _WallpaperSectionState();
}

class _WallpaperSectionState extends ConsumerState<WallpaperSection> {
  bool _busy = false;

  // 拖动滑块时的壁纸；没在拖时为 null。 见 docs/openspec/changes/add-wallpaper-background/design.md
  CustomWallpaper? _draft;

  // 拖动卡片填充滑块时的草稿；松手后才写外观设置。 见 docs/openspec/changes/theme/design.md
  double? _cardFillDraft;

  // 自定义手机里的小烘焙图，以及它是从哪张图、哪一屏烘的。 见 docs/openspec/changes/add-wallpaper-background/design.md
  ui.Image? _thumb;
  (CustomWallpaper, WallpaperFrame)? _thumbFor;
  bool _broken = false;
  bool _baking = false;
  (CustomWallpaper, WallpaperFrame)? _next;

  @override
  void dispose() {
    _thumb?.dispose();
    super.dispose();
  }

  // 手机里显示用的像素密度：大约是它实际显示的大小。 见 docs/openspec/changes/add-wallpaper-background/design.md
  double _density(BuildContext context) =>
      math.min(1.0, 0.3 * MediaQuery.devicePixelRatioOf(context));

  // 给 [wallpaper] 烘手机里的小图，已经有同一张就跳过；烘焙中只留最新的一次。 见 docs/openspec/changes/add-wallpaper-background/design.md
  void _want(CustomWallpaper wallpaper, WallpaperFrame frame) {
    final key = (wallpaper, frame);
    if (_thumbFor == key && (_thumb != null || _broken)) return;
    if (_baking) {
      _next = key;
      return;
    }
    unawaited(_bake(key));
  }

  Future<void> _bake((CustomWallpaper, WallpaperFrame) key) async {
    _baking = true;
    final density = _density(context);
    final image = await ref
        .read(wallpaperRendererProvider)
        .bake(key.$1, key.$2, density: density);
    _baking = false;
    if (!mounted) {
      image?.dispose();
      return;
    }
    setState(() {
      _thumb?.dispose();
      _thumb = image;
      _thumbFor = key;
      _broken = image == null;
    });
    final next = _next;
    _next = null;
    if (next != null && next != key) _want(next.$1, next.$2);
  }

  Future<void> _choose() async {
    if (_busy) return;
    setState(() => _busy = true);
    WallpaperImportProblem? problem;
    try {
      problem = await ref.read(customWallpaperProvider.notifier).choose();
    } on Object catch (error) {
      debugPrint('wallpaper: choose failed: $error');
      problem = WallpaperImportProblem.unreadable;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    final text = problem == null
        ? 'wallpaperReplaced'.tr()
        : _problemText(problem);
    if (text != null && mounted) showFeedback(context, text);
  }

  // 首次点选「自定义」：先选随包默认图，不直接弹文件选择器。 见 docs/openspec/changes/add-wallpaper-background/design.md
  Future<void> _chooseDefault() async {
    if (_busy) return;
    setState(() => _busy = true);
    WallpaperImportProblem? problem;
    try {
      problem = await ref.read(customWallpaperProvider.notifier).useDefault();
    } on Object catch (error) {
      debugPrint('wallpaper: use default failed: $error');
      problem = WallpaperImportProblem.unreadable;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    final text = problem == null ? null : _problemText(problem);
    if (text != null && mounted) showFeedback(context, text);
  }

  String? _problemText(WallpaperImportProblem problem) => switch (problem) {
    WallpaperImportProblem.cancelled => null,
    WallpaperImportProblem.unavailable => 'wallpaperPickUnavailable'.tr(),
    WallpaperImportProblem.tooLarge => 'wallpaperTooLarge'.tr(),
    WallpaperImportProblem.unsupported => 'wallpaperUnsupported'.tr(),
    WallpaperImportProblem.unreadable => 'wallpaperUnreadable'.tr(),
  };

  @override
  Widget build(BuildContext context) {
    final stored = ref.watch(customWallpaperProvider).value;
    final notifier = ref.read(customWallpaperProvider.notifier);
    final appearance = ref.read(appearanceProvider.notifier);
    final wallpaper = _draft ?? stored;
    final on = stored != null && stored.on;
    final brightness = Theme.of(context).brightness;
    final cardFill = _cardFillDraft ?? OasxSurfaces.of(context).card.fill.a;
    final frame = WallpaperBackdrop.frameOf(context);
    if (wallpaper != null) _want(wallpaper, frame);
    return [
      WallpaperPicker(
        custom: stored,
        thumb: wallpaper == null ? null : _thumb,
        broken: _broken,
        busy: _busy,
        onDefault: () => unawaited(notifier.use(false)),
        onCustom: stored == null
            ? () => unawaited(_chooseDefault())
            : () => unawaited(notifier.use(true)),
      ),
      ExpandReveal(
        open: on,
        child:
            [
              SettingsTile(
                key: const ValueKey('wallpaper-frame'),
                title: 'wallpaperAdjustPosition'.tr(),
                subtitle: 'wallpaperAdjustPositionSubtitle'.tr(),
                onTap: stored == null
                    ? null
                    : () => unawaited(showWallpaperEditor(context, stored)),
              ),
              SettingsSliderTile(
                key: const ValueKey('wallpaper-blur'),
                title: 'wallpaperBlur'.tr(),
                subtitle: 'wallpaperBlurSubtitle'.tr(),
                value: wallpaper?.blur ?? CustomWallpaper.defaultBlur,
                onChanged: (v) => setState(
                  () => _draft = (_draft ?? stored)?.copyWith(blur: v),
                ),
                onChangeEnd: (v) {
                  setState(() => _draft = null);
                  unawaited(notifier.setBlur(v));
                },
              ),
              SettingsSliderTile(
                key: const ValueKey('wallpaper-tone'),
                title: brightness == Brightness.dark
                    ? 'wallpaperDarken'.tr()
                    : 'wallpaperLighten'.tr(),
                subtitle: 'wallpaperToneSubtitle'.tr(),
                value:
                    wallpaper?.toneFor(brightness) ??
                    CustomWallpaper.defaultLighten,
                onChanged: (v) => setState(
                  () => _draft = (_draft ?? stored)?.withTone(brightness, v),
                ),
                onChangeEnd: (v) {
                  setState(() => _draft = null);
                  unawaited(notifier.setTone(brightness, v));
                },
              ),
              SettingsSliderTile(
                key: const ValueKey('card-fill'),
                title: 'appearanceCardFill'.tr(),
                subtitle: 'appearanceCardFillSubtitle'.tr(),
                value: cardFill,
                onChanged: (v) => setState(() => _cardFillDraft = v),
                onChangeEnd: (v) {
                  setState(() => _cardFillDraft = null);
                  unawaited(appearance.setCardFill(brightness, v));
                },
              ),
              SettingsTile(
                key: const ValueKey('wallpaper-replace'),
                title: 'wallpaperReplace'.tr(),
                subtitle: 'wallpaperReplaceSubtitle'.tr(),
                onTap: _busy ? null : () => unawaited(_choose()),
              ),
            ].column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 2,
            ),
      ),
    ].column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
    );
  }
}

// 默认与自定义两部小手机，居中成对；尺寸和启动画面卡片的手机一致。 见 docs/openspec/changes/add-wallpaper-background/design.md
class WallpaperPicker extends StatelessWidget {
  const WallpaperPicker({
    super.key,
    required this.custom,
    required this.thumb,
    required this.onDefault,
    required this.onCustom,
    this.broken = false,
    this.busy = false,
  });

  final CustomWallpaper? custom;

  // 自定义那张的小烘焙图；烘好前为 null。 见 docs/openspec/changes/add-wallpaper-background/design.md
  final ui.Image? thumb;

  // 图片读不出来。 见 docs/openspec/changes/add-wallpaper-background/design.md
  final bool broken;

  // 正在读入一张新图：自定义手机显示一个小转圈。 见 docs/openspec/changes/add-wallpaper-background/design.md
  final bool busy;
  final VoidCallback onDefault;
  final VoidCallback onCustom;

  static const inset = 16.0;
  static const gap = 12.0;
  static const labelGap = 8.0;
  static const ring = 2.0;
  static const ringGap = 3.0;
  static const room = ring + ringGap;
  static const radius = 14.0;

  // 手机宽 / 高：屏幕自己的形状，限制在合理范围。 见 docs/openspec/changes/add-wallpaper-background/design.md
  static double aspectFor(Size screen) => screen.height <= 0
      ? 0.5
      : (screen.width / screen.height).clamp(0.45, 0.62).toDouble();

  // 选项下面的名字：选中的用主色、字重更重。 见 docs/openspec/changes/add-wallpaper-background/design.md
  static TextStyle labelStyle(BuildContext context, {required bool selected}) {
    final theme = Theme.of(context);
    return theme.textTheme.labelMedium!.copyWith(
      color: selected
          ? theme.colorScheme.primary
          : theme.colorScheme.onSurfaceVariant,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
    );
  }

  @override
  Widget build(BuildContext context) {
    final on = custom != null && custom!.on;
    final aspect = aspectFor(MediaQuery.sizeOf(context));
    return LayoutBuilder(
      builder: (context, constraints) {
        // 卡片内宽的三分之一，和上面的主题模式手机一致。 见 docs/openspec/changes/add-wallpaper-background/design.md
        final inner = constraints.maxWidth - 2 * room;
        final width = (inner - 2 * gap) / 3;
        return [
          WallpaperPhone(
            key: const ValueKey('wallpaper-default'),
            label: 'commonDefault'.tr(),
            width: width,
            aspect: aspect,
            selected: !on,
            onTap: onDefault,
            child: const _Screen(child: AppBackdrop(child: _ChatSketch())),
          ),
          (gap - 2 * room).gapHorizontal,
          WallpaperPhone(
            key: const ValueKey('wallpaper-custom'),
            label: 'commonCustom'.tr(),
            width: width,
            aspect: aspect,
            selected: on,
            onTap: onCustom,
            child: _CustomMini(
              custom: custom,
              thumb: thumb,
              broken: broken,
              busy: busy,
            ),
          ),
        ].row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
        );
      },
    ).paddingOnly(
      left: inset - room,
      top: inset - room,
      right: inset - room,
      bottom: inset,
    );
  }
}

// 一对手机里的一部：屏幕裁成手机圆角、细边、选中的主色描边，名字在下面。 见 docs/openspec/changes/add-wallpaper-background/design.md
class WallpaperPhone extends StatelessWidget {
  const WallpaperPhone({
    super.key,
    required this.label,
    required this.width,
    required this.aspect,
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final String label;
  final double width;
  final double aspect;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const room = WallpaperPicker.room;
    const radius = BorderRadius.all(Radius.circular(WallpaperPicker.radius));
    final quick = AppMotion.of(context, AppMotion.quick);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        child: [
          TweenAnimationBuilder<double>(
            tween: Tween(end: selected ? 1 : 0),
            duration: quick,
            curve: AppMotion.std,
            builder: (context, t, child) => CustomPaint(
              foregroundPainter: _Ring(scheme.primary.withValues(alpha: t)),
              child: child,
            ),
            child: ClipRSuperellipse(
              borderRadius: radius,
              child: [
                child,
                DecoratedBox(
                  decoration: ShapeDecoration(
                    shape: RoundedSuperellipseBorder(
                      borderRadius: radius,
                      side: BorderSide(
                        color: scheme.outlineVariant,
                        width: 0.5,
                      ),
                    ),
                  ),
                ),
              ].stack(fit: StackFit.expand),
            ).sizedBox(width: width, height: width / aspect).paddingAll(room),
          ),
          (WallpaperPicker.labelGap - room).gapVertical,
          AnimatedDefaultTextStyle(
            duration: quick,
            style: WallpaperPicker.labelStyle(context, selected: selected),
            child: Text(label, textAlign: TextAlign.center, maxLines: 1),
          ).fittedBox(fit: BoxFit.scaleDown),
        ].column().sizedWidth(width + 2 * room),
      ),
    );
  }
}

class _Ring extends CustomPainter {
  _Ring(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (color.a == 0) return;
    const w = WallpaperPicker.ring;
    final rect = (Offset.zero & size).deflate(w / 2);
    canvas.drawRSuperellipse(
      RSuperellipse.fromRectAndRadius(
        rect,
        const Radius.circular(
          WallpaperPicker.radius + WallpaperPicker.room - w / 2,
        ),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_Ring old) => old.color != color;
}

// 整屏按真实大小画好，再缩进手机里。 见 docs/openspec/changes/add-wallpaper-background/design.md
class _Screen extends StatelessWidget {
  const _Screen({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    return child
        .sizedBox(width: screen.width, height: screen.height)
        .fitCover();
  }
}

// 还没有图：一部安静的手机加一个加号。有图：小烘焙图垫在聊天草图下。 见 docs/openspec/changes/add-wallpaper-background/design.md
class _CustomMini extends StatelessWidget {
  const _CustomMini({
    required this.custom,
    required this.thumb,
    required this.broken,
    required this.busy,
  });

  final CustomWallpaper? custom;
  final ui.Image? thumb;
  final bool broken;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final custom = this.custom;
    final thumb = this.thumb;
    final Widget body;
    if (custom == null) {
      body = busy
          ? const SizedBox.shrink().coloredBox(scheme.surfaceContainerHigh)
          : Icon(
              AppIcons.addImage,
              size: 24,
              color: scheme.onSurfaceVariant,
            ).center().coloredBox(scheme.surfaceContainerHigh);
    } else if (broken) {
      body = Text(
        'wallpaperUnreadableShort'.tr(),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: OasxColors.of(context).textTertiary),
      ).paddingAll(8).center().coloredBox(scheme.surfaceContainerHigh);
    } else if (thumb == null) {
      // 正在烘：先铺图片自己的边缘色。 见 docs/openspec/changes/add-wallpaper-background/design.md
      body = const SizedBox.expand().coloredBox(
        custom.edge == null ? scheme.surfaceContainerHigh : Color(custom.edge!),
      );
    } else {
      body = _Screen(
        child: [
          RawImage(
            image: thumb,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
          ),
          const _ChatSketch(),
        ].stack(fit: StackFit.expand),
      );
    }
    return [
      body,
      if (busy)
        const CircularProgressIndicator(strokeWidth: 2)
            .sizedBox(width: 20, height: 20)
            .center()
            .coloredBox(scheme.surface.withValues(alpha: 0.6)),
    ].stack(fit: StackFit.expand);
  }
}

// 聊天草图的线条，在屏幕真实尺寸上画。 见 docs/openspec/changes/add-wallpaper-background/design.md
class _ChatSketch extends StatelessWidget {
  const _ChatSketch();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CustomPaint(
      size: Size.infinite,
      painter: _SketchPainter(
        surfaces: OasxSurfaces.of(context),
        ink: theme.colorScheme.onSurface.withValues(
          alpha: theme.brightness == Brightness.dark ? 0.5 : 0.42,
        ),
        faint: OasxColors.of(context).textTertiary.withValues(alpha: 0.5),
        accent: theme.colorScheme.primary,
        padding: MediaQuery.viewPaddingOf(context),
      ),
    );
  }
}

class _SketchPainter extends CustomPainter {
  _SketchPainter({
    required this.surfaces,
    required this.ink,
    required this.faint,
    required this.accent,
    required this.padding,
  });

  final OasxSurfaces surfaces;
  final Color ink;
  final Color faint;
  final Color accent;
  final EdgeInsets padding;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final glass = Paint()..color = surfaces.chrome.fill;
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = surfaces.chrome.hairline;
    RRect pill(Rect r) =>
        RRect.fromRectAndRadius(r, Radius.circular(r.shortestSide / 2));
    void chrome(RRect r) => canvas
      ..drawRRect(r, glass)
      ..drawRRect(r, edge);
    void line(double x, double y, double width, double height, Color color) =>
        canvas.drawRRect(
          pill(Rect.fromLTWH(x, y, width, height)),
          Paint()..color = color,
        );

    // 顶栏：≡、标题胶囊、模型键。 见 docs/openspec/changes/add-wallpaper-background/design.md
    final top = padding.top + 6;
    chrome(pill(Rect.fromLTWH(12, top, 44, 44)));
    chrome(pill(Rect.fromLTWH(64, top, w * 0.46, 44)));
    line(80, top + 12, w * 0.28, 9, ink);
    line(80, top + 26, w * 0.14, 7, faint);
    chrome(pill(Rect.fromLTWH(w - 12 - 44, top, 44, 44)));

    // 用户气泡，然后是回复。 见 docs/openspec/changes/add-wallpaper-background/design.md
    final bubbleTop = top + 44 + 60;
    final bubble = RRect.fromRectAndRadius(
      Rect.fromLTWH(w - 16 - w * 0.6, bubbleTop, w * 0.6, 64),
      const Radius.circular(22),
    );
    canvas.drawRRect(bubble, Paint()..color = surfaces.userBubble);
    line(bubble.left + 18, bubbleTop + 18, w * 0.42, 10, ink);
    line(bubble.left + 18, bubbleTop + 36, w * 0.26, 10, ink);
    final reply = bubbleTop + 64 + 40;
    for (final (i, f) in const [0.82, 0.88, 0.76, 0.52].indexed) {
      line(16, reply + i * 26, (w - 32) * f, 11, ink);
    }
    line(16, reply + 4 * 26 + 8, w * 0.18, 8, faint);

    // 输入条和发送键：屏幕上唯一的一处主色。 见 docs/openspec/changes/add-wallpaper-background/design.md
    final composer = pill(
      Rect.fromLTWH(12, h - padding.bottom - 12 - 52, w - 24, 52),
    );
    chrome(composer);
    line(composer.left + 22, composer.center.dy - 5, w * 0.36, 10, faint);
    canvas.drawCircle(
      Offset(composer.right - 26, composer.center.dy),
      18,
      Paint()..color = accent,
    );
  }

  @override
  bool shouldRepaint(_SketchPainter old) =>
      old.surfaces != surfaces ||
      old.ink != ink ||
      old.faint != faint ||
      old.accent != accent ||
      old.padding != padding;
}
