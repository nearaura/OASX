import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/common/component/bleed.dart';
import 'package:oasx/ui/common/component/edge_fade.dart';
import 'package:oasx/ui/common/component/expand_reveal.dart';
import 'package:oasx/ui/common/component/fade_in.dart';
import 'package:oasx/ui/common/component/keyboard_motion.dart';
import 'package:oasx/ui/common/component/overscroll_forwarder.dart';
import 'package:oasx/ui/common/component/scroll_edge_fade.dart';
import 'package:oasx/ui/common/component/side_insets.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/home/component_gallery/component_showcase_section.dart';
import 'package:oasx/ui/themes/theme.dart';

@RoutePage(name: 'ComponentGalleryLayoutRoute')
class ComponentLayoutView extends StatefulWidget {
  const ComponentLayoutView({super.key});

  static const path = 'componentlayoutview';
  static final routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'home',
      id: 'component_gallery_layout',
      label: 'menuComponentLayout'.tr(),
      title: 'menuComponentLayout'.tr(),
    ),
  };

  @override
  State<ComponentLayoutView> createState() => _ComponentLayoutViewState();
}

class _ComponentLayoutViewState extends State<ComponentLayoutView> {
  var _open = false;

  @override
  Widget build(BuildContext context) => ComponentGalleryPage(
    title: 'menuComponentLayout'.tr(),
    intro: 'galleryLayoutIntro'.tr(),
    sections: [
      ComponentShowcaseSection(
        title: 'ExpandReveal',
        note: 'galleryLayoutNoteReveal'.tr(),
        children: [
          FilledButton.tonal(
            onPressed: () => setState(() => _open = !_open),
            child: Text(_open ? 'galleryCollapse'.tr() : 'galleryExpand'.tr()),
          ),
          ExpandReveal(
            open: _open,
            child: Text('galleryRevealContent'.tr())
                .paddingAll(8)
                .container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.onSurface
                        .withValues(alpha: 0.05),
                    borderRadius: AppShape.radiusSm,
                  ),
                ),
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'FadeSlideIn / FadeInList',
        note: 'galleryLayoutNoteFade'.tr(),
        children: [
          for (var i = 0; i < 4; i++)
            FadeSlideIn(
              index: i,
              child: Text(
                'galleryItemNumber'.tr().replaceAll('{number}', '${i + 1}'),
              ).paddingSymmetric(vertical: 4),
            ),
          FadeInList(
            spacing: 4,
            children: [
              Text('galleryFadeInOne'.tr()),
              Text('galleryFadeInTwo'.tr()),
              Text('galleryFadeInThree'.tr()),
            ],
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'Bleed',
        note: 'galleryLayoutNoteBleed'.tr(),
        children: [
          [
            for (final label in [
              'galleryFirstRow'.tr(),
              'gallerySecondRow'.tr(),
            ])
              Bleed(
                horizontal: 8,
                child: InkWell(
                  onTap: () {},
                  child: Text(label)
                      .paddingSymmetric(horizontal: 8, vertical: 10),
                ),
              ),
          ].column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'SideSafeArea / MirroredSideInsets',
        note: 'galleryLayoutNoteInsets'.tr(),
        children: [
          Builder(
            builder: (context) {
              final media = MediaQuery.of(context);
              final inset = sideInsetFor(media.padding);
              return [
                Text(
                  'gallerySideInsetValue'
                      .tr()
                      .replaceAll('{inset}', inset.toStringAsFixed(1))
                      .replaceAll(
                        '{mirror}',
                        '${MirroredSideInsets.mirror(media.padding)}',
                      ),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                SideSafeArea(
                  child:
                      Text(
                        'gallerySideSafeAreaText'.tr(),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ).container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.onSurface
                              .withValues(alpha: 0.05),
                          borderRadius: AppShape.radiusSm,
                        ),
                      ),
                ),
                MirroredSideInsets(
                  child: Text(
                    'galleryMirroredInsetsText'.tr(),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ].column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
              );
            },
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'ScrollEdgeFade',
        note: 'galleryLayoutNoteScrollFade'.tr(),
        children: [
          ScrollEdgeFade(
            child: ListView.builder(
              shrinkWrap: true,
              physics: const ClampingScrollPhysics(),
              itemCount: 8,
              itemBuilder: (context, index) => Text(
                'galleryScrollRow'.tr().replaceAll('{number}', '${index + 1}'),
              ).paddingSymmetric(vertical: 8),
            ),
          ).sizedBox(height: 140),
        ],
      ),
      ComponentShowcaseSection(
        title: 'HorizontalEdgeFade / EdgeFadeScrollBehavior',
        note: 'galleryLayoutNoteHorizontalFade'.tr(),
        children: [
          HorizontalEdgeFade(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 12,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) =>
                  Text(
                    'galleryColumn'.tr().replaceAll('{number}', '${index + 1}'),
                  ).container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.onSurface
                          .withValues(alpha: 0.05),
                      borderRadius: AppShape.radiusSm,
                    ),
                  ),
            ),
          ).sizedBox(height: 44),
          ScrollConfiguration(
            behavior: const EdgeFadeScrollBehavior(),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 12,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) => Text(
                'galleryBehaviorColumn'.tr().replaceAll(
                  '{number}',
                  '${index + 1}',
                ),
              ),
            ),
          ).sizedBox(height: 32),
        ],
      ),
      ComponentShowcaseSection(
        title: 'OverscrollForwarder',
        note: 'galleryLayoutNoteOverscroll'.tr(),
        children: [
          OverscrollForwarder(
                child: ListView.builder(
                  shrinkWrap: true,
                  physics: const ClampingScrollPhysics(),
                  itemCount: 6,
                  itemBuilder: (context, index) => Text(
                    'galleryInnerItem'.tr().replaceAll(
                      '{number}',
                      '${index + 1}',
                    ),
                  ).paddingSymmetric(vertical: 6),
                ),
              )
              .sizedBox(height: 120)
              .container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Theme.of(context).colorScheme.onSurface
                        .withValues(alpha: 0.12),
                  ),
                  borderRadius: AppShape.radiusSm,
                ),
              ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'EasedKeyboardInset',
        note: 'galleryLayoutNoteKeyboard'.tr(),
        children: [
          EasedKeyboardInset(
            child: TextField(
              decoration: InputDecoration(
                labelText: 'galleryKeyboardFocusHint'.tr(),
                isDense: true,
              ),
            ),
          ),
        ],
      ),
    ],
  );
}
