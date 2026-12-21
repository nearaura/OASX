import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/common/component/breadcrumb_row.dart';
import 'package:oasx/ui/common/component/capsule_chip.dart';
import 'package:oasx/ui/common/component/row_marks.dart';
import 'package:oasx/ui/common/component/search_capsule.dart';
import 'package:oasx/ui/common/component/segmented_pill.dart';
import 'package:oasx/ui/common/component/status_chip.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/home/component_gallery/component_showcase_section.dart';

@RoutePage(name: 'ComponentGalleryBasicsRoute')
class ComponentBasicsView extends StatefulWidget {
  const ComponentBasicsView({super.key});

  static const path = 'componentbasicsview';
  static final routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'home',
      id: 'component_gallery_basics',
      label: 'menuComponentBasics'.tr(),
      title: 'menuComponentBasics'.tr(),
    ),
  };

  @override
  State<ComponentBasicsView> createState() => _ComponentBasicsViewState();
}

class _ComponentBasicsViewState extends State<ComponentBasicsView> {
  var _tone = StatusTone.ok;
  var _filter = 0;
  var _pill = 0;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filters = [
      'notificationsFilterAll'.tr(),
      'galleryFilterProductivity'.tr(),
      'galleryFilterEntertainment'.tr(),
    ];
    return ComponentGalleryPage(
      title: 'menuComponentBasics'.tr(),
      intro: 'galleryBasicsIntro'.tr(),
      sections: [
        ComponentShowcaseSection(
          title: 'StatusDot / StatusChip',
          note: 'galleryBasicsNoteStatus'.tr(),
          children: [
            for (final tone in StatusTone.values)
              ComponentStateRow(
                label: tone.name,
                child: StatusChip(tone: tone, label: statusLabel(tone)),
              ),
            ComponentStateRow(
              label: 'galleryTappable'.tr(),
              child: StatusChip(
                tone: _tone,
                label: statusLabel(_tone),
                onTap: () => setState(() {
                  _tone = StatusTone
                      .values[(_tone.index + 1) % StatusTone.values.length];
                }),
              ),
            ),
            ComponentStateRow(
              label: 'galleryDot'.tr(),
              child: [
                for (final tone in StatusTone.values)
                  StatusDot(tone: tone).paddingOnly(right: 12),
              ].row(),
            ),
          ],
        ),
        ComponentShowcaseSection(
          title: 'CapsuleChoiceChip',
          note: 'galleryBasicsNoteChips'.tr(),
          children: [
            [
              for (final label in filters)
                CapsuleChoiceChip(
                  label: label,
                  selected: _filter == filters.indexOf(label),
                  onSelected: () =>
                      setState(() => _filter = filters.indexOf(label)),
                ),
            ].row(spacing: 8),
          ],
        ),
        ComponentShowcaseSection(
          title: 'SegmentedPill',
          note: 'galleryBasicsNoteSegmented'.tr(),
          children: [
            SegmentedPill<int>(
              segments: [
                PillSegment(0, 'commonFollowSystem'.tr()),
                PillSegment(1, 'appearanceLight'.tr()),
                PillSegment(2, 'appearanceDark'.tr()),
              ],
              selected: _pill,
              onChanged: (value) => setState(() => _pill = value),
            ),
            ComponentStateRow(
              label: 'galleryNaturalWidth'.tr(),
              child: SegmentedPill<int>(
                segments: [
                  PillSegment(0, 'commonOn'.tr()),
                  PillSegment(1, 'commonOff'.tr()),
                ],
                selected: _pill == 0 ? 0 : 1,
                expand: false,
                onChanged: (value) => setState(() => _pill = value),
              ),
            ),
          ],
        ),
        ComponentShowcaseSection(
          title: 'SearchCapsule / SearchCapsuleButton',
          note: 'galleryBasicsNoteSearch'.tr(),
          children: [
            SearchCapsule(
              controller: _search,
              hint: 'gallerySearchSettingsHint'.tr(),
              onChanged: (_) => setState(() {}),
              onClear: () => setState(_search.clear),
            ),
            SearchCapsuleButton(
              hint: 'gallerySearchSettingsHint'.tr(),
              onTap: () {},
            ),
          ],
        ),
        ComponentShowcaseSection(
          title: 'BreadcrumbRow / BreadcrumbCapsule',
          note: 'galleryBasicsNoteBreadcrumb'.tr(),
          children: [
            BreadcrumbRow(
              crumbs: [
                (label: 'menuTools'.tr(), path: '/tools'),
                (
                  label: 'galleryBreadcrumbAutomation'.tr(),
                  path: '/tools/automation',
                ),
                (
                  label: 'galleryBreadcrumbNewTask'.tr(),
                  path: '/tools/automation/new',
                ),
              ],
              onTap: (_) {},
            ),
            [
              BreadcrumbCapsule(
                label: 'galleryBreadcrumbSelected'.tr(),
                current: true,
                onTap: () {},
              ),
              const SizedBox(width: 8),
              BreadcrumbCapsule(
                label: 'galleryTappable'.tr(),
                current: false,
                onTap: () {},
              ),
            ].row(),
          ],
        ),
        ComponentShowcaseSection(
          title: 'RowCheck / RowExpandArrow',
          note: 'galleryBasicsNoteRowCheck'.tr(),
          children: [
            [
              const RowCheck(),
              const RowCheck(visible: false),
              const SizedBox(width: 16),
              const RowExpandArrow(open: true),
              const SizedBox(width: 16),
              const RowExpandArrow(open: false),
            ].row(),
          ],
        ),
      ],
    );
  }
}

String statusLabel(StatusTone tone) => switch (tone) {
  StatusTone.ok => 'statusRunning'.tr(),
  StatusTone.busy => 'statusConnecting'.tr(),
  StatusTone.warn => 'statusAttention'.tr(),
  StatusTone.error => 'statusFailed'.tr(),
  StatusTone.idle => 'statusStopped'.tr(),
};
