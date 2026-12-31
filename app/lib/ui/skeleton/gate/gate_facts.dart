import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/onboarding_state.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/ui/skeleton/gate/gate.dart';

// 登录域接线。 见 docs/openspec/changes/root-gate/design.md$5.3
final hasCredentialsProvider = FutureProvider<bool>((ref) async => false);

final gateFactsProvider = FutureProvider<GateFacts>(retry: (_, _) => null, (
  ref,
) async {
  await ref.watch(storageReadyProvider.future);
  await ref.watch(onboardingDoneProvider.notifier).restored();
  final hasCredentials = await ref.watch(hasCredentialsProvider.future);
  return GateFacts(
    onboardingDone: ref.read(onboardingDoneProvider),
    hasCredentials: hasCredentials,
  );
});
