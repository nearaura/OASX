import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/onboarding_state.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/ui/skeleton/gate/gate_facts.dart';

Future<void> runStorageStage(WidgetRef ref) async {
  await ref.read(storageReadyProvider.future);
}

void retryStorageStage(WidgetRef ref) {
  ref.invalidate(structuredStoreProvider);
  ref.invalidate(storageReadyProvider);
  ref.invalidate(onboardingDoneProvider);
  ref.invalidate(hasCredentialsProvider);
  ref.invalidate(gateFactsProvider);
}
