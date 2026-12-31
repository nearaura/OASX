import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/base_messages.dart';
import 'package:oasx/l10n/connection_probe.dart';
import 'package:oasx/l10n/oas_translation_source.dart';
import 'package:oasx/l10n/translation_map.dart';
import 'package:oasx/state/locale_mode_state.dart';
import 'package:oasx/store/store.dart';

final oasConnectionProbeProvider = Provider<OasConnectionProbe>(
  (ref) => FakeConnectionProbe(),
);

final oasTranslationSourceProvider = Provider<OasTranslationSource>(
  (ref) => FakeOasTranslationSource(),
);

// 文案变化的版本号。widget watch 它即可精准重建，不整树 reassemble。 见 docs/openspec/changes/dynamic-l10n/design.md
final l10nRevisionProvider = NotifierProvider<L10nRevision, int>(
  L10nRevision.new,
);

final class L10nRevision extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final localeControllerProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);

// 启动门闩：先等语言偏好从 kv 恢复并按偏好定语言，再把本地缓存并进内存，最后异步启动 OAS 订阅，不阻塞首帧。等偏好恢复是为了不闪切语言。 见 docs/openspec/changes/dynamic-l10n/design.md
final l10nReadyProvider = FutureProvider<void>(retry: (_, _) => null, (
  ref,
) async {
  await ref.read(localeModeProvider.notifier).restored();
  final controller = ref.read(localeControllerProvider.notifier);
  controller.applyMode(ref.read(localeModeProvider));
  await controller.loadFromDisk();
  unawaited(controller.syncFromOas());
});

// 当前语言 + 翻译表。门面通过 [L10nBinding] 读它，widget 通过 revision 刷新。 见 docs/openspec/changes/dynamic-l10n/design.md
final class LocaleController extends Notifier<Locale> {
  LocaleController() : _map = TranslationMap();

  final TranslationMap _map;

  @override
  Locale build() {
    // 门闩在偏好恢复后才构建本 provider，这里读到的已是恢复值；后续偏好变化经 listen 切换。不用 watch，避免 rebuild 与 listen 重复执行。 见 docs/openspec/changes/dynamic-l10n/design.md
    ref.listen(localeModeProvider, (_, mode) => applyMode(mode));
    final initial = _localeForMode(ref.read(localeModeProvider));
    L10nBinding.install(_map, initial);
    return initial;
  }

  void setLocale(Locale locale) {
    final next = _nearestSupported(locale);
    L10nBinding.install(_map, next);
    state = next;
    ref.read(l10nRevisionProvider.notifier).bump();
  }

  // 把三选一偏好映射成实际 locale。 见 docs/openspec/changes/dynamic-l10n/design.md
  void applyMode(LocaleMode mode) => setLocale(_localeForMode(mode));

  Locale _localeForMode(LocaleMode mode) {
    switch (mode) {
      case LocaleMode.system:
        return _nearestSupported(
          WidgetsBinding.instance.platformDispatcher.locale,
        );
      case LocaleMode.chinese:
        return fallbackLocale;
      case LocaleMode.english:
        return const Locale('en', 'US');
    }
  }

  // 读 BlobStore 的 `i18n/{locale}.json`，合并进内存；缺文件用基础表。 见 docs/openspec/changes/dynamic-l10n/design.md
  Future<void> loadFromDisk() async {
    final blobs = ref.read(blobStoreProvider);
    for (final locale in _map.locales.toList()) {
      try {
        final bytes = await blobs.read(_blobPath(locale));
        final decoded = jsonDecode(utf8.decode(bytes));
        if (decoded is! Map<String, dynamic>) continue;
        final entries = <String, String>{};
        for (final entry in decoded.entries) {
          if (entry.value is String) entries[entry.key] = entry.value as String;
        }
        _map.merge(locale, entries);
      } on BlobMissing {
        // 无缓存，沿用基础表。 见 docs/openspec/changes/dynamic-l10n/design.md
      }
    }
    L10nBinding.install(_map, state);
    ref.read(l10nRevisionProvider.notifier).bump();
  }

  // 连接探针放行后订阅 OAS，每条 payload 合并内存并整目录原子写盘。订阅失败不影响启动：缓存与基础表继续可用。 见 docs/openspec/changes/dynamic-l10n/design.md
  Future<void> syncFromOas() async {
    final reachable = await ref.read(oasConnectionProbeProvider).isReachable();
    if (!reachable) return;

    try {
      await for (final payload
          in ref.read(oasTranslationSourceProvider).translations) {
        for (final entry in payload.entries) {
          _map.merge(entry.key, entry.value);
        }
        L10nBinding.install(_map, state);
        ref.read(l10nRevisionProvider.notifier).bump();

        final files = <String, Uint8List>{
          for (final locale in _map.locales)
            _fileName(locale): Uint8List.fromList(
              utf8.encode(jsonEncode(_map.table(locale))),
            ),
        };
        await ref.read(blobStoreProvider).writeFolder('i18n', files);
      }
    } on Object {
      // OTA 是增强能力，订阅或写盘失败不阻断应用。 见 docs/openspec/changes/dynamic-l10n/design.md
    }
  }

  String _blobPath(Locale locale) => 'i18n/${_fileName(locale)}';

  String _fileName(Locale locale) {
    final country = locale.countryCode;
    final name = country == null || country.isEmpty
        ? locale.languageCode
        : '${locale.languageCode}-$country';
    return '$name.json';
  }

  Locale _nearestSupported(Locale input) {
    for (final locale in baseMessages.keys) {
      if (locale.languageCode == input.languageCode &&
          (input.countryCode == null ||
              input.countryCode!.isEmpty ||
              locale.countryCode == input.countryCode)) {
        return locale;
      }
    }
    return fallbackLocale;
  }
}
