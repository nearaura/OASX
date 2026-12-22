import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/common/component/display_image.dart';
import 'package:oasx/ui/common/component/fluid_bits.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/home/component_gallery/component_showcase_section.dart';
import 'package:oasx/ui/themes/interaction/pressable.dart';
import 'package:oasx/ui/themes/theme.dart';

@RoutePage(name: 'ComponentGalleryMotionRoute')
class ComponentMotionView extends StatefulWidget {
  const ComponentMotionView({super.key});

  static const path = 'componentmotionview';
  static final routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'home',
      id: 'component_gallery_motion',
      label: 'menuComponentMotion'.tr(),
      title: 'menuComponentMotion'.tr(),
    ),
  };

  @override
  State<ComponentMotionView> createState() => _ComponentMotionViewState();
}

class _ComponentMotionViewState extends State<ComponentMotionView> {
  var _count = 3;
  var _swap = 0;

  @override
  Widget build(BuildContext context) => ComponentGalleryPage(
    title: 'menuComponentMotion'.tr(),
    intro: 'galleryMotionIntro'.tr(),
    sections: [
      ComponentShowcaseSection(
        title: 'Pressable',
        note: 'galleryMotionNotePressable'.tr(),
        children: [
          [
            Pressable(
              onTap: () {},
              child: Text('galleryTapMe'.tr()).center().container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: AppShape.radiusMd,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Pressable(
              onLongPress: () {},
              child: Text('galleryLongPressMe'.tr()).center().container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.onSurface
                      .withValues(alpha: 0.06),
                  borderRadius: AppShape.radiusMd,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Pressable(
              enabled: false,
              child: Text('galleryDisabled'.tr()).center().container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.onSurface
                      .withValues(alpha: 0.03),
                  borderRadius: AppShape.radiusMd,
                ),
              ),
            ),
          ].row(crossAxisAlignment: CrossAxisAlignment.center),
        ],
      ),
      ComponentShowcaseSection(
        title: 'HoldLift',
        note: 'galleryMotionNoteHold'.tr(),
        children: [
          HoldLift(
            onLongPress: () => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('galleryLongPressTriggered'.tr())),
            ),
            child: Text('galleryLongPressMe'.tr()).center().container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer
                    .withValues(alpha: 0.6),
                borderRadius: AppShape.radiusMd,
              ),
            ),
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'DrawnCheck',
        note: 'galleryMotionNoteCheck'.tr(),
        children: [
          const [
            DrawnCheck(size: 24),
            SizedBox(width: 12),
            DrawnCheck(size: 24, color: Color(0xFF34C759)),
          ].row(),
        ],
      ),
      ComponentShowcaseSection(
        title: 'FluidTextSwap / FluidFadeIn',
        note: 'galleryMotionNoteSwap'.tr(),
        children: [
          [
            FilledButton.tonal(
              onPressed: () => setState(() => _swap++),
              child: Text('gallerySwapSentence'.tr()),
            ),
            const SizedBox(width: 8),
            FluidTextSwap(
              value: 'gallerySentenceNumber'.tr().replaceAll(
                '{number}',
                '$_swap',
              ),
              child: Text(
                'gallerySentenceNumber'.tr().replaceAll('{number}', '$_swap'),
              ),
            ).expandedFlex(),
          ].row(crossAxisAlignment: CrossAxisAlignment.center),
          FluidFadeIn(child: Text('galleryFluidFadeInLabel'.tr())),
        ],
      ),
      ComponentShowcaseSection(
        title: 'RollingCount',
        note: 'galleryMotionNoteRolling'.tr(),
        children: [
          [
            FilledButton.tonal(
              onPressed: () => setState(() => _count += 1),
              child: const Icon(Icons.add),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(
              onPressed: () =>
                  setState(() => _count = (_count - 1).clamp(0, 999)),
              child: const Icon(Icons.remove),
            ),
            const SizedBox(width: 16),
            RollingCount(
              '$_count',
              style: AppType.tabular(
                Theme.of(context).textTheme.headlineSmall!,
              ),
            ),
          ].row(crossAxisAlignment: CrossAxisAlignment.center),
        ],
      ),
      ComponentShowcaseSection(
        title: 'QuietArc',
        note: 'galleryMotionNoteArc'.tr(),
        children: [
          [
            QuietArc(color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            Text(
              'galleryArcPace'.tr().replaceAll(
                '{ms}',
                '${AppMotion.breath.inMilliseconds}',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ].row(crossAxisAlignment: CrossAxisAlignment.center),
        ],
      ),
      ComponentShowcaseSection(
        title: 'imageForDisplay',
        note: 'galleryMotionNoteImage'.tr(),
        children: [
          Builder(
            builder: (context) {
              final dpr = MediaQuery.devicePixelRatioOf(context);
              const image = AssetImage('assets/images/Icon-app.png');
              return [
                Image(
                  image: imageForDisplay(
                    image,
                    width: 120,
                    height: 80,
                    pixelRatio: dpr,
                  ),
                  width: 120,
                  height: 80,
                  fit: BoxFit.cover,
                ).clipRRect(borderRadius: AppShape.radiusSm),
                const SizedBox(width: 12),
                Image(
                  image: imageForDisplay(
                    image,
                    width: 80,
                    height: 120,
                    pixelRatio: dpr,
                  ),
                  width: 80,
                  height: 120,
                  fit: BoxFit.cover,
                ).clipRRect(borderRadius: AppShape.radiusSm),
              ].row();
            },
          ),
        ],
      ),
    ],
  );
}
