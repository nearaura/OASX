import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/state/onboarding_state.dart';

import 'package:oasx/ui/common/feedback.dart';
import 'package:oasx/ui/common/layout/independent_layout.dart';

@RoutePage()
class OnboardingPage extends ConsumerWidget {
  const OnboardingPage({super.key});

  static const path = '/onboarding';

  Future<void> _complete(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(onboardingDoneProvider.notifier).complete();
    } on Exception {
      if (!context.mounted) return;
      showFeedback(context, 'onboardingSaveFailed'.tr());
      return;
    }
    if (!context.mounted) return;
    final navigation = ref.read(navigationProvider.notifier);
    if (!navigation.back()) navigation.open('/app/homeview');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fromConnection = ref.watch(
      navigationProvider.select((s) => s.returnPath != null),
    );
    return IndependentLayout(
      title: 'onboardingTitle'.tr(),
      content: TextField(
        keyboardType: TextInputType.url,
        decoration: InputDecoration(
          labelText: 'onboardingAddressLabel'.tr(),
          border: const OutlineInputBorder(),
        ),
      ),
      action: FilledButton(
        onPressed: () => _complete(context, ref),
        child: Text(
          fromConnection ? 'commonDone'.tr() : 'onboardingOpenDemo'.tr(),
        ),
      ),
    );
  }
}
