import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/common/component/list_page_row.dart';
import 'package:oasx/ui/common/component/overview_card.dart';
import 'package:oasx/ui/common/component/page_hero.dart';
import 'package:oasx/ui/common/component/read_list_status.dart';
import 'package:oasx/ui/common/component/row_marks.dart';
import 'package:oasx/ui/common/component/status_chip.dart';
import 'package:oasx/ui/common/component/tile_grid.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/home/component_gallery/component_showcase_section.dart';
import 'package:oasx/ui/themes/theme.dart';

@RoutePage(name: 'ComponentGalleryRowsRoute')
class ComponentRowsView extends StatefulWidget {
  const ComponentRowsView({super.key});

  static const path = 'componentrowsview';
  static final routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'home',
      id: 'component_gallery_rows',
      label: 'menuComponentRows'.tr(),
      title: 'menuComponentRows'.tr(),
    ),
  };

  @override
  State<ComponentRowsView> createState() => _ComponentRowsViewState();
}

class _ComponentRowsViewState extends State<ComponentRowsView> {
  var _switch = true;
  var _read = ReadListStatus.current;

  @override
  Widget build(BuildContext context) => ComponentGalleryPage(
    title: 'menuComponentRows'.tr(),
    intro: 'galleryRowsIntro'.tr(),
    sections: [
      ComponentShowcaseSection(
        title: 'ListPageRow / ListPageCard',
        note: 'galleryRowsNoteList'.tr(),
        children: [
          ListPageCard(
            title: 'galleryRowsSingleDouble'.tr(),
            children: [
              ListPageRow(
                icon: Icons.timer_outlined,
                title: 'galleryRowsAutomationTask'.tr(),
                meta: 'galleryRowsThreeItems'.tr(),
                onTap: () {},
              ),
              ListPageRow(
                icon: Icons.dns_outlined,
                title: 'galleryRowsBackgroundTasks'.tr(),
                subtitle: 'galleryRowsRunningWaiting'.tr(),
                value: 'statusRunning'.tr(),
                metaColor: OasxColors.of(context).success,
                onTap: () {},
              ),
              ListPageRow(
                title: 'galleryRowsSwitchRow'.tr(),
                subtitle: 'galleryRowsSwitchNote'.tr(),
                trailing: Switch(
                  value: _switch,
                  onChanged: (value) => setState(() => _switch = value),
                ),
              ),
              ListPageRow(
                title: 'galleryRowsDangerRow'.tr(),
                danger: true,
                icon: Icons.delete_outline,
                onTap: () {},
              ),
              ListPageRow(
                title: 'galleryRowsCustomLeading'.tr(),
                leading: const RowCheck(),
                meta: 'galleryBreadcrumbSelected'.tr(),
                onTap: () {},
              ),
            ],
          ),
          ListPageRow(
            title: 'galleryRowsWithBadgeAndNote'.tr(),
            titleNote: 'galleryRowsSynonym'.tr(),
            badge: StatusChip(
              tone: StatusTone.busy,
              label: 'galleryRowsInstalling'.tr(),
            ),
            chevron: false,
            subtitle: 'galleryRowsBadgeLayoutNote'.tr(),
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'ReadListStatus',
        note: 'galleryRowsNoteReadStatus'.tr(),
        children: [
          ComponentStateRow(
            label: 'galleryRowsHeadingLabel'.tr(),
            child: Text(
              readListHeading('galleryRowsLoaded12'.tr(), _read),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          [
            for (final status in ReadListStatus.values)
              TextButton(
                onPressed: () => setState(() => _read = status),
                child: Text(status.name),
              ),
          ].row(),
        ],
      ),
      ComponentShowcaseSection(
        title: 'OverviewCard / OverviewFooter',
        note: 'galleryRowsNoteOverview'.tr(),
        children: [
          OverviewCard(
            leading: const OverviewGlyph(Icons.smartphone_outlined),
            title: Text('galleryRowsPhoneControl'.tr()),
            subtitle: Text('galleryRowsCanControlPhone'.tr()),
            footer: OverviewFooter(
              tone: StatusTone.ok,
              text: 'galleryRowsAccessibilityOn'.tr(),
            ),
            onTap: () {},
            onFooterTap: () {},
          ),
          OverviewCard(
            leading: OverviewGlyph(
              Icons.language,
              circle: (
                fill: OasxColors.of(context).infoContainer,
                ink: OasxColors.of(context).info,
              ),
            ),
            title: Text('galleryRowsWebVersion'.tr()),
            subtitle: Text('galleryRowsOpenInBrowser'.tr()),
            trailing: Switch(
              value: _switch,
              onChanged: (value) => setState(() => _switch = value),
            ),
          ),
          [
            const Text('OverviewChevron:'),
            const SizedBox(width: 8),
            const OverviewChevron(),
          ].row(crossAxisAlignment: CrossAxisAlignment.center),
        ],
      ),
      ComponentShowcaseSection(
        title: 'PageHero / HeroStat',
        note: 'galleryRowsNoteHero'.tr(),
        children: [
          PageHero(
            leading: const OverviewGlyph(Icons.memory),
            title: 'galleryRowsLocalEngine'.tr(),
            subtitle: Text(
              'galleryRowsRunningWithMemory'.tr().replaceAll(
                '{value}',
                '1.2 GB',
              ),
            ),
            stats: [
              ('galleryRowsTwoHours'.tr(), 'galleryRowsUptime'.tr()),
              ('34', 'galleryRowsConversations'.tr()),
              ('1.2 GB', 'galleryRowsUsage'.tr()),
            ],
            trailing: StatusChip(
              tone: StatusTone.ok,
              label: 'galleryRowsNormal'.tr(),
            ),
          ),
          PageHero(
            title: 'galleryRowsTitleOnly'.tr(),
            titleMaxLines: 1,
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 8),
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'TileGrid / FeatureCard',
        note: 'galleryRowsNoteGrid'.tr(),
        children: [
          TileGrid(
            padding: EdgeInsets.zero,
            children: [
              FeatureCard(
                icon: Icons.auto_awesome,
                title: 'galleryRowsAutomationTask'.tr(),
                subtitle: 'galleryRowsScheduledRecurring'.tr(),
                onTap: () {},
              ),
              FeatureCard(
                icon: Icons.language,
                badge: 'galleryRowsWebVersion'.tr(),
                title: 'galleryRowsRemoteAccess'.tr(),
                subtitle: 'galleryRowsOpenInBrowser'.tr(),
                onTap: () {},
              ),
              FeatureCard(
                icon: Icons.extension_outlined,
                corner: const RowExpandArrow(open: false),
                title: 'galleryRowsPlugins'.tr(),
                subtitle: 'galleryRowsInstalledAvailable'.tr(),
                onTap: () {},
                circle: (
                  fill: OasxColors.of(context).infoContainer,
                  ink: OasxColors.of(context).info,
                ),
              ),
              FeatureCard(
                icon: Icons.block,
                title: 'galleryDisabled'.tr(),
                subtitle: 'galleryRowsDisabledNote'.tr(),
                enabled: false,
              ),
              FeatureCard(
                art: const Icon(Icons.auto_awesome, size: 36),
                title: 'galleryRowsArtTitle'.tr(),
                subtitle: 'galleryRowsArtSubtitle'.tr(),
                onTap: () {},
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
