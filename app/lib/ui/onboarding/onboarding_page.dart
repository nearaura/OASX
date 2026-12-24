import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/onboarding_state.dart';

import 'package:oasx/ui/common/feedback.dart';
import 'package:oasx/ui/common/layout/independent_layout.dart';
import 'package:oasx/ui/common/navigator/page_navigation.dart';

@RoutePage()
class OnboardingPage extends ConsumerWidget {
  const OnboardingPage({super.key, this.fromConnection = false});

  static const path = '/onboarding';

  final bool fromConnection;

  Future<void> _complete(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(onboardingDoneProvider.notifier).complete();
    } on Exception {
      if (!context.mounted) return;
      showFeedback(context, 'onboardingSaveFailed'.tr());
      return;
    }
    if (!context.mounted) return;
    final router = context.router.root;
    if (fromConnection && router.canPop()) {
      router.pop();
    } else {
      replacePathWithPageTransition(context, router, '/homeview');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
