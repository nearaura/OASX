// 设置 › 壁纸 › 预览：用聊天自己的材质（顶栏、输入条的 chrome 玻璃、用户气泡、工具卡、 三档文字色）在整屏壁纸上画一小段对话。点任意处或返回关闭。 见 docs/openspec/changes/add-wallpaper-background/design.md

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/themes/surfaces.dart';
import 'package:oasx/ui/common/wallpaper/wallpaper_backdrop.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:oasx/ui/themes/app_theme.dart';
import 'package:oasx/ui/themes/glass.dart';
import 'package:oasx/ui/themes/motion.dart';
import 'package:oasx/ui/themes/semantic_colors.dart';
import 'package:oasx/ui/themes/shapes.dart';

Future<void> showWallpaperPreview(BuildContext context) =>
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: AppMotion.of(context, AppMotion.standard),
        reverseTransitionDuration: AppMotion.of(context, AppMotion.quick),
        pageBuilder: (context, _, _) => const WallpaperPreviewPage(),
        transitionsBuilder: (context, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );

class WallpaperPreviewPage extends StatelessWidget {
  const WallpaperPreviewPage({super.key});

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: oasxSystemOverlay(Theme.of(context).brightness),
    child: WallpaperBackdrop(
      child:
          const Scaffold(
            backgroundColor: Colors.transparent,
            body: WallpaperSampleChat(),
          ).gestureDetector(
            key: const ValueKey('wallpaper-preview'),
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).pop(),
          ),
    ),
  );
}

// 一小段对话，按聊天的排版：顶栏的几件、问一句、答一段、输入条。 见 docs/openspec/changes/add-wallpaper-background/design.md
class WallpaperSampleChat extends StatelessWidget {
  const WallpaperSampleChat({super.key});

  static const headerHeight = 52.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = OasxColors.of(context);
    final surfaces = OasxSurfaces.of(context);
    final padding = MediaQuery.paddingOf(context);
    final body = theme.textTheme.bodyMedium?.copyWith(
      height: 1.6,
      color: scheme.onSurface,
    );
    return [
      ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          padding.top + headerHeight + 16,
          16,
          padding.bottom + 96,
        ),
        children: [
          Text(
                'wallpaperPreviewAsk'.tr(),
                style: body?.copyWith(color: surfaces.onUserBubble),
              )
              .paddingSymmetric(horizontal: 14, vertical: 10)
              .decoratedBox(
                key: const ValueKey('wallpaper-sample-bubble'),
                decoration: ShapeDecoration(
                  color: surfaces.userBubble,
                  shape: AppShape.bubble,
                ),
              )
              .constrained(maxWidth: MediaQuery.sizeOf(context).width * 0.78)
              .align(alignment: AlignmentDirectional.centerEnd),
          20.0.gapVertical,
          // 工具行，按聊天里的卡片画。 见 docs/openspec/changes/add-wallpaper-background/design.md
          GlassSurface(
            key: const ValueKey('wallpaper-sample-card'),
            tier: GlassTier.card,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: [
              Icon(AppIcons.search, size: 16, color: scheme.onSurfaceVariant),
              8.0.gapHorizontal,
              Text(
                'wallpaperPreviewTool'.tr(),
                key: const ValueKey('wallpaper-sample-tool'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ).expandedFlex(1),
            ].row(),
          ),
          14.0.gapVertical,
          Text(
            'wallpaperPreviewAnswer'.tr(),
            key: const ValueKey('wallpaper-sample-answer'),
            style: body,
          ),
          8.0.gapVertical,
          Text(
            'wallpaperPreviewNote'.tr(),
            key: const ValueKey('wallpaper-sample-note'),
            style: theme.textTheme.bodyMedium?.copyWith(
              height: 1.6,
              color: scheme.onSurfaceVariant,
            ),
          ),
          10.0.gapVertical,
          Text(
            'wallpaperPreviewJustNow'.tr(),
            key: const ValueKey('wallpaper-sample-meta'),
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.textTertiary,
            ),
          ),
        ],
      ),
      [
        _Key(icon: AppIcons.menu, color: scheme.onSurfaceVariant),
        8.0.gapHorizontal,
        GlassSurface(
          key: const ValueKey('wallpaper-sample-title'),
          tier: GlassTier.chrome,
          stadium: true,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
          child:
              [
                Text(
                  'wallpaperPreviewTitle'.tr(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(height: 1.3),
                ),
                Text(
                  'wallpaperPreviewBadge'.tr(),
                  style: theme.textTheme.labelSmall?.copyWith(
                    height: 1.25,
                    color: colors.textTertiary,
                  ),
                ),
              ].column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
              ),
        ).flex(),
        const Spacer(),
        _Key(icon: AppIcons.add, color: scheme.onSurfaceVariant),
      ].row().positioned(
        left: 12,
        right: 12,
        top: padding.top,
        height: headerHeight,
      ),
      GlassSurface(
        key: const ValueKey('wallpaper-sample-composer'),
        tier: GlassTier.chrome,
        stadium: true,
        child: [
          20.0.gapHorizontal,
          Text(
            'wallpaperPreviewComposer'.tr(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.textTertiary,
            ),
          ).expandedFlex(1),
          Icon(AppIcons.send, size: 18, color: scheme.onPrimary).container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: scheme.primary,
              shape: BoxShape.circle,
            ),
          ),
        ].row().sizedBox(height: 52),
      ).positioned(left: 12, right: 12, bottom: padding.bottom + 12),
    ].stack(fit: StackFit.expand);
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => GlassSurface(
    tier: GlassTier.chrome,
    circle: true,
    child: Icon(icon, size: 20, color: color).sizedBox(width: 44, height: 44),
  );
}
