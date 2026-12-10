import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/themes/theme_assets.dart';
import 'package:oasx/themes/theme_pack.dart';
import 'package:oasx/themes/theme_pack_validator.dart';
import 'package:shared_preferences/shared_preferences.dart';

final themeLibraryProvider = Provider<ThemeLibrary>((ref) => ThemeLibrary());
final userThemesProvider = FutureProvider<List<ThemePack>>(
  (ref) => ref.watch(themeLibraryProvider).list(),
);
final themePackByIdProvider = FutureProvider.family<ThemePack?, String?>((
  ref,
  id,
) async {
  if (id == null || id.isEmpty) return null;
  final builtIn = ThemePack.builtInById(id);
  if (builtIn != null) return builtIn;
  if (!isUserThemeId(id)) return null;
  try {
    return await ref.watch(themeLibraryProvider).load(id);
  } on Object {
    return null;
  }
});
final themeLoadedFontsProvider =
    FutureProvider.family<Map<String, String>, String?>((ref, id) async {
      return ThemeFonts.instance.loadFor(
        await ref.watch(themePackByIdProvider(id).future),
      );
    });

class ThemeFonts {
  ThemeFonts._();
  static final instance = ThemeFonts._();
  final Map<String, String> _loaded = {};
  void forget(String themeId) =>
      _loaded.removeWhere((key, _) => key.startsWith('$themeId::'));
  Future<Map<String, String>> loadFor(ThemePack? pack) async {
    if (pack == null || pack.folderPath == null) return const {};
    final result = <String, String>{};
    for (final name in pack.referencedFonts) {
      final key = '${pack.id}::$name';
      final existing = _loaded[key];
      if (existing != null) {
        result[name] = existing;
        continue;
      }
      try {
        final bytes = await readThemeAssetBytes('${pack.folderPath}/$name');
        if (!isValidThemeFontBytes(bytes)) continue;
        final family = 'oasx-theme-${pack.id}-${pack.assetRevision}-$name';
        await (FontLoader(
          family,
        )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
        _loaded[key] = family;
        result[name] = family;
      } on Object {
        // docs/openspec/changes/theme/code-structure.md：字体角色回退。
      }
    }
    return Map.unmodifiable(result);
  }
}

class ThemeLibrary {
  static const prefix = 'oasx.theme.web.';
  Future<void> _queue = Future.value();
  Future<T> _exclusive<T>(Future<T> Function() body) {
    final run = _queue.then((_) => body());
    _queue = run.then((_) {}, onError: (_) {});
    return run;
  }

  Future<List<ThemePack>> list() async {
    final prefs = await SharedPreferences.getInstance();
    final result = <ThemePack>[];
    for (final key in prefs.getKeys().where((key) => key.startsWith(prefix))) {
      try {
        result.add(await load(key.substring(prefix.length)));
      } on Object {
        // docs/openspec/changes/theme/code-structure.md：损坏包不列入可用主题。
      }
    }
    return result;
  }

  Future<ThemePack> load(String id) async {
    final builtIn = ThemePack.builtInById(id);
    if (builtIn != null) return builtIn;
    final record = await _read(id);
    return ThemePack.parse(
      Map<String, Object?>.from(record['json'] as Map),
      folderPath: 'theme://$id',
    ).copyWith(id: id, assetRevision: record['revision'] as int);
  }

  Future<Map<String, Object?>> _read(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString('$prefix$id');
    if (text == null) throw const FormatException('主题已不存在');
    return Map<String, Object?>.from(jsonDecode(text) as Map);
  }

  Future<({String id, bool replaced})> installBytes(
    Uint8List bytes, {
    bool replaceExisting = false,
  }) => _exclusive(() async {
    final checked = ThemePackValidator.validateArchive(bytes);
    final id = userThemeIdFor(checked.pack.id);
    final prefs = await SharedPreferences.getInstance();
    final replaced = prefs.containsKey('$prefix$id');
    if (replaced && !replaceExisting) {
      throw const FormatException('theme_exists');
    }
    await _write(id, checked);
    return (id: id, replaced: replaced);
  });

  Future<void> _write(String id, ValidatedThemePack checked) async {
    final prefs = await SharedPreferences.getInstance();
    final record = jsonEncode({
      'json': checked.json,
      'assets': checked.assets.map(
        (key, value) => MapEntry(key, base64Encode(value)),
      ),
      'revision': DateTime.now().microsecondsSinceEpoch,
    });
    if (!await prefs.setString('$prefix$id', record)) {
      throw StateError('主题保存失败');
    }
    ThemeFonts.instance.forget(id);
  }

  Future<ThemePack> saveCustom(
    ThemePack pack, {
    Map<String, Uint8List> assets = const {},
    bool allowOverwrite = true,
    String? editingLocalId,
  }) => _exclusive(() async {
    final publicId = editingLocalId == null
        ? pack.publicId
        : publicThemeIdFor(editingLocalId);
    final id = userThemeIdFor(publicId);
    final prefs = await SharedPreferences.getInstance();
    if (!allowOverwrite && prefs.containsKey('$prefix$id')) {
      throw const FormatException('theme_exists');
    }
    final merged = <String, Uint8List>{...assets};
    for (final name in {...pack.referencedImages, ...pack.referencedFonts}) {
      if (!merged.containsKey(name)) {
        merged[name] = await readThemeAssetBytes(
          '${pack.folderPath ?? 'theme://$id'}/$name',
        );
      }
    }
    final checked = ThemePackValidator.validateParts({
      ...pack.toJson(),
      'id': publicId,
    }, merged);
    await _write(id, checked);
    return load(id);
  });

  Future<Uint8List> exportBytes(String id) async {
    final pack = await load(id);
    final archive = Archive()
      ..add(
        ArchiveFile.bytes(
          'theme.json',
          utf8.encode(jsonEncode({...pack.toJson(), 'id': pack.publicId})),
        ),
      );
    for (final name in {...pack.referencedImages, ...pack.referencedFonts}) {
      archive.add(
        ArchiveFile.bytes(
          name,
          await readThemeAssetBytes('${pack.folderPath}/$name'),
        ),
      );
    }
    final bytes = Uint8List.fromList(ZipEncoder().encode(archive));
    ThemePackValidator.validateArchive(bytes);
    return bytes;
  }

  Future<void> remove(String id) => _exclusive(() async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.remove('$prefix$id')) throw StateError('主题删除失败');
    ThemeFonts.instance.forget(id);
  });
}

const themeAvatarDecodeWidth = 96;
