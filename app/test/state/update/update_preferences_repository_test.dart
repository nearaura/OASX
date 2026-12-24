import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/update/update_preferences_repository.dart';
import 'package:oasx/update/app_version.dart';
import 'package:oasx/update/update_preferences.dart';

import '../../support/memory_structured_store.dart';

void main() {
  late MemoryStructuredStore store;

  setUp(() {
    store = MemoryStructuredStore();
  });

  UpdatePreferencesRepository createRepository({
    List<String>? discarded,
    List<Object>? errors,
  }) => UpdatePreferencesRepository(
    () async => store,
    (path) async => discarded?.add(path),
    (error) => errors?.add(error),
  );

  test('偏好写入按调用顺序串行执行', () async {
    final repository = createRepository();
    await repository.load();
    final order = <String>[];

    final first = repository.update(
      (preferences) {
        order.add('first');
        return preferences.copyWith(autoCheck: false);
      },
      onSettled: (preferences) =>
          order.add('first-settled:${preferences?.autoCheck}'),
    );
    final second = repository.update(
      (preferences) {
        order.add('second');
        return preferences.copyWith(
          ignoredVersion: AppVersion.tryParse('1.2.0+1'),
        );
      },
      onSettled: (preferences) =>
          order.add('second-settled:${preferences?.autoCheck}'),
    );

    expect(await first, isTrue);
    expect(await second, isTrue);
    expect(order, [
      'first',
      'first-settled:false',
      'second',
      'second-settled:false',
    ]);
    final loaded = await repository.load();
    expect(loaded.autoCheck, isFalse);
    expect(loaded.ignoredVersion?.toString(), '1.2.0+1');
  });

  test('待安装记录按实际版本确认并清理下载文件', () async {
    final pending = PendingInstall(
      version: AppVersion.tryParse('1.2.0+202612231430')!,
      filePath: '/tmp/oasx-update-test/oasx.zip',
      assetFileName: 'oasx.zip',
      startedAt: DateTime.utc(2026, 12, 23, 12),
    );
    await store.write(
      AppUpdatePreferences.storageKey,
      jsonEncode(AppUpdatePreferences(pendingInstall: pending).toJson()),
      domain: 'update',
    );
    final discarded = <String>[];
    final repository = createRepository(discarded: discarded);
    await repository.load();

    final restored = await repository.restorePendingInstall(
      AppVersion.tryParse('1.2.0+202612231430')!,
    );

    expect(restored.pendingInstall, isNotNull);
    expect(restored.confirmed, isTrue);
    expect(restored.preferences.pendingInstall, isNull);
    expect(discarded, ['/tmp/oasx-update-test/oasx.zip']);
  });

  test('写入失败时回调空结果并记录错误', () async {
    final errors = <Object>[];
    final repository = createRepository(errors: errors);
    await repository.load();
    store.failWrites = true;
    AppUpdatePreferences? settled;

    final saved = await repository.update(
      (preferences) => preferences.copyWith(autoCheck: false),
      onSettled: (preferences) => settled = preferences,
    );

    expect(saved, isFalse);
    expect(settled, isNull);
    expect(errors, hasLength(1));
  });

  test('变更回调异常时也按保存失败处理', () async {
    final errors = <Object>[];
    final repository = createRepository(errors: errors);
    await repository.load();
    AppUpdatePreferences? settled;

    final saved = await repository.update(
      (preferences) => throw StateError('invalid change'),
      onSettled: (preferences) => settled = preferences,
    );

    expect(saved, isFalse);
    expect(settled, isNull);
    expect(errors, hasLength(1));
  });
}
