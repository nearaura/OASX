import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/onboarding_state.dart';
import 'package:oasx/store/store.dart';

import '../ui/skeleton/gate_test_support.dart';

void main() {
  test('完成与重置等待落盘，标记不带过期时间', () async {
    final store = GateTestStore();
    final container = ProviderContainer.test(
      overrides: [structuredStoreProvider.overrideWithValue(store)],
    );
    final controller = container.read(onboardingDoneProvider.notifier);
    await controller.complete();
    expect(container.read(onboardingDoneProvider), isTrue);
    expect(store.records[OnboardingKeys.done]?.valueJson, '1');
    expect(store.records[OnboardingKeys.done]?.expireAt, isNull);
    await controller.reset();
    expect(container.read(onboardingDoneProvider), isFalse);
    expect(store.records[OnboardingKeys.done]?.valueJson, '0');
  });

  test('旧的未过期标记恢复后保留完成值并去掉过期时间', () async {
    final store = GateTestStore();
    await store.write(
      OnboardingKeys.done,
      '1',
      domain: 'riverpod',
      destroyKey: '1',
      expireAt: DateTime.now().add(const Duration(hours: 1)),
    );
    final container = ProviderContainer.test(
      overrides: [structuredStoreProvider.overrideWithValue(store)],
    );
    await container.read(onboardingDoneProvider.notifier).restored();
    expect(container.read(onboardingDoneProvider), isTrue);
    expect(store.records[OnboardingKeys.done]?.expireAt, isNull);
  });

  test('读取失败明确失败，写入失败保留当前状态', () async {
    final store = GateTestStore();
    final container = ProviderContainer.test(
      overrides: [structuredStoreProvider.overrideWithValue(store)],
    );
    final controller = container.read(onboardingDoneProvider.notifier);
    await controller.restored();
    store.failWrites = true;
    await expectLater(
      controller.complete(),
      throwsA(isA<StorageUnavailable>()),
    );
    expect(container.read(onboardingDoneProvider), isFalse);
    final failedStore = GateTestStore()..failReads = true;
    final failed = ProviderContainer.test(
      overrides: [structuredStoreProvider.overrideWithValue(failedStore)],
    );
    await expectLater(
      failed.read(onboardingDoneProvider.notifier).restored(),
      throwsA(isA<StorageUnavailable>()),
    );
  });
}
