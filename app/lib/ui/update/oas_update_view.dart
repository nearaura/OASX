import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/update/oas_update_state.dart';
import 'package:oasx/ui/common/component/empty_view.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';

@RoutePage(name: 'OasUpdateRoute')
class OasUpdateView extends ConsumerWidget {
  const OasUpdateView({required this.instanceId, super.key});

  final String instanceId;

  static const path = 'instances/:instanceId/update';
  static final routeMeta = {
    MainDestination.metaKey: MainDestination(
      id: 'oas_update',
      label: 'menuOasUpdate'.tr(),
      title: 'oasUpdateTitle'.tr(),
    ),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projection = ref.watch(oasUpdateProvider(instanceId));
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: [
        Text(
          'oasUpdateInstance'.tr().replaceAll('{instance}', instanceId),
          style: Theme.of(context).textTheme.labelLarge
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        20.0.gapVertical,
        projection.when(
          loading: () => EmptyView(
            icon: Icons.hourglass_empty,
            title: 'oasUpdateWaiting'.tr(),
          ),
          error: (_, _) => EmptyView(
            icon: Icons.error_outline,
            title: 'oasUpdateUnavailable'.tr(),
            message: 'oasUpdateUnavailableDetail'.tr(),
          ),
          data: (projection) => switch (projection.availability) {
            OasUpdateAvailability.unavailable => EmptyView(
              icon: Icons.system_update_alt,
              title: 'oasUpdateUnavailable'.tr(),
              message: 'oasUpdateUnavailableDetail'.tr(),
            ),
          },
        ),
        20.0.gapVertical,
        Text(
          'oasUpdateScope'.tr(),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ].column(mainAxisSize: MainAxisSize.min),
    ).center();
  }
}
