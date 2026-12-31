import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/store/store.dart';

// 引导标记与恢复约定。 见 docs/openspec/changes/root-gate/design.md$5.3
abstract final class OnboardingKeys {
  static const done = 'onboarding.done';
  static const version = '1';
}

final onboardingDoneProvider = NotifierProvider<OnboardingController, bool>(
  OnboardingController.new,
);

final class OnboardingController extends Notifier<bool> {
  late Future<void> _restored;

  Future<void> restored() => _restored;

  @override
  bool build() {
    _restored = _restore(ref.watch(storageReadyProvider.future));
    return false;
  }

  Future<void> _restore(Future<StructuredStore> ready) async {
    final store = await ready;
    final record = await store.read(OnboardingKeys.done);
    if (record == null || !ref.mounted) return;
    if (record.destroyKey != OnboardingKeys.version ||
        record.expireAt?.isBefore(DateTime.now()) == true) {
      await store.delete(OnboardingKeys.done);
      return;
    }
    final done = record.valueJson == '1';
    if (record.expireAt != null) await _write(store, done);
    if (ref.mounted) state = done;
  }

  Future<void> complete() => _setDone(true);

  Future<void> reset() => _setDone(false);

  Future<void> _setDone(bool done) async {
    await _restored;
    final store = await ref.read(storageReadyProvider.future);
    await _write(store, done);
    if (ref.mounted) state = done;
  }

  Future<void> _write(StructuredStore store, bool done) => store.write(
    OnboardingKeys.done,
    done ? '1' : '0',
    domain: 'riverpod',
    destroyKey: OnboardingKeys.version,
  );
}
