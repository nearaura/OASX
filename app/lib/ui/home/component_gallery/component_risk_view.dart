import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/common/component/risk_notice.dart';
import 'package:oasx/ui/common/component/third_party_licenses.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/home/component_gallery/component_showcase_section.dart';
import 'package:oasx/ui/themes/interaction/ui_trace.dart';

@RoutePage(name: 'ComponentGalleryRiskRoute')
class ComponentRiskView extends StatefulWidget {
  const ComponentRiskView({super.key});

  static const path = 'componentriskview';
  static final routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'home',
      id: 'component_gallery_risk',
      label: 'menuComponentRisk'.tr(),
      title: 'menuComponentRisk'.tr(),
    ),
  };

  @override
  State<ComponentRiskView> createState() => _ComponentRiskViewState();
}

class _ComponentRiskViewState extends State<ComponentRiskView> {
  final _silenced = <String>{};
  var _silence = true;
  String? _result;

  static RiskNotice get _medium => RiskNotice(
    id: 'demo.auto-review',
    level: RiskLevel.medium,
    title: 'galleryRiskAutoReviewTitle'.tr(),
    body: 'galleryRiskAutoReviewBody'.tr(),
    action: 'galleryRiskAutoReviewAction'.tr(),
  );

  static RiskNotice get _high => RiskNotice(
    id: 'demo.full-access',
    level: RiskLevel.high,
    title: 'galleryRiskFullAccessTitle'.tr(),
    body: 'galleryRiskFullAccessBody'.tr(),
    action: 'galleryRiskFullAccessAction'.tr(),
  );

  Future<void> _ask(RiskNotice notice) async {
    final proceed = await confirmRisk(
      context,
      notice,
      isSilenced: _silenced.contains,
      silence: (id) => _silenced.add(id),
      onAsk: () => setState(() => _result = 'galleryRiskAskAiOpened'.tr()),
    );
    if (!mounted) return;
    setState(
      () => _result = proceed
          ? 'galleryRiskAllowed'.tr()
          : 'galleryRiskCancelled'.tr(),
    );
  }

  @override
  Widget build(BuildContext context) => ComponentGalleryPage(
    title: 'menuComponentRisk'.tr(),
    intro: 'galleryRiskIntro'.tr(),
    sections: [
      ComponentShowcaseSection(
        title: 'confirmRisk / RiskNoticeSheet',
        note: 'galleryRiskNoteConfirm'.tr(),
        children: [
          [
            FilledButton.tonal(
              onPressed: () => _ask(_high),
              child: Text('galleryRiskAlwaysConfirm'.tr()),
            ),
            FilledButton.tonal(
              onPressed: () => _ask(_medium),
              child: Text(
                _silenced.contains(_medium.id)
                    ? 'galleryRiskFirstConfirmSilenced'.tr()
                    : 'galleryRiskFirstConfirm'.tr(),
              ),
            ),
          ].row(spacing: 8),
          if (_result case final result?)
            Text(result, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
      ComponentShowcaseSection(
        title: 'SilenceToggle',
        note: 'galleryRiskNoteSilence'.tr(),
        children: [
          SilenceToggle(
            value: _silence,
            onChanged: (value) => setState(() => _silence = value),
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'RiskChoice',
        note: 'galleryRiskNoteChoice'.tr(),
        children: [
          for (final choice in RiskChoice.values)
            ComponentStateRow(
              label: choice.name,
              child: Text(switch (choice) {
                RiskChoice.proceed => 'galleryRiskContinue'.tr(),
                RiskChoice.proceedSilenced =>
                  'galleryRiskContinueSilenced'.tr(),
                RiskChoice.ask => 'galleryRiskAskAi'.tr(),
              }, style: Theme.of(context).textTheme.bodySmall),
            ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'registerThirdPartyLicenses',
        note: 'galleryRiskNoteLicense'.tr(),
        children: [
          FilledButton.tonal(
            onPressed: () {
              registerThirdPartyLicenses();
              showLicensePage(
                context: context,
                applicationName: 'OASX',
                applicationVersion: 'galleryRiskComponentShowcase'.tr(),
              );
            },
            child: Text('galleryRiskOpenLicense'.tr()),
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'UiTrace / uiTrace',
        note: 'galleryRiskNoteTrace'.tr(),
        children: [
          UiTrace(
            scope: 'component_gallery',
            child: Text(
              'galleryRiskTraceText'.tr(),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          FilledButton.tonal(
            onPressed: () =>
                uiTrace('component_gallery', 'tap', {'result': 'ok'}),
            child: Text('galleryRiskTapTrace'.tr()),
          ),
        ],
      ),
    ],
  );
}
