import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/overview/overview_details_state.dart';
import 'package:oasx/ui/common/style/style_gap.dart';
import 'package:oasx/ui/common/surfaces/theme_surface.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:oasx/ui/themes/semantic_colors.dart';

class OverviewPreview extends ConsumerWidget {
  const OverviewPreview({super.key, required this.instanceId});

  final String instanceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preview = ref.watch(
      overviewDetailsProvider(instanceId)
          .select((details) => details.previewImage),
    );
    final scheme = Theme.of(context).colorScheme;
    return ThemeSurface(
      key: const ValueKey('overview-preview'),
      margin: EdgeInsets.zero,
      child:
          (preview == null
                  ? [
                          Icon(
                            AppIcons.image,
                            size: 28,
                            color: OasxColors.of(context).textTertiary,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'overviewNoPreview'.tr(),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: OasxColors.of(context).textTertiary,
                                ),
                          ),
                        ]
                        .column(mainAxisSize: MainAxisSize.min)
                        .center()
                        .container(color: scheme.surface.withValues(alpha: .12))
                  : Image(
                      image: preview,
                      fit: BoxFit.contain,
                      width: double.infinity,
                      height: double.infinity,
                      excludeFromSemantics: true,
                    ))
              .aspectRatio(aspectRatio: 16 / 9),
    );
  }
}
