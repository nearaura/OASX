import 'dart:convert';
import 'dart:typed_data';

import 'package:oasx/store/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Web 没有 `dart:io`，主题素材统一走 [BlobStore] 的 `themes/<id>/<name>`。 见 docs/openspec/changes/storage-architecture/design.md
typedef ThemeAssetFile = Object;

ThemeAssetFile? themeAssetFile(String path) => null;

BlobStore? _bound;
void bindThemeBlobStore(BlobStore store) => _bound = store;

BlobStore get _blobs {
  final store = _bound;
  if (store == null) throw StateError('theme BlobStore is not configured');
  return store;
}

Future<Uint8List> readThemeAssetBytes(String path) => _blobs.read(path);

Future<bool> themeAssetExists(String path) async {
  try {
    await _blobs.read(path);
    return true;
  } on BlobMissing {
    return false;
  }
}

// 旧 Web 版本把主题包存在 `SharedPreferences` 里；第一次列主题时搬进 BlobStore 并删掉旧键。 见 docs/openspec/changes/theme/design.md
Future<void> migrateLegacyWebThemes(BlobStore store) async {
  const prefix = 'oasx.theme.web.';
  final prefs = await SharedPreferences.getInstance();
  for (final key in prefs.getKeys().where((key) => key.startsWith(prefix))) {
    final id = key.substring(prefix.length);
    final text = prefs.getString(key);
    if (text == null) continue;
    try {
      final record = jsonDecode(text) as Map<String, dynamic>;
      final assets = (record['assets'] as Map).cast<String, String>();
      await store.writeFolder('themes/$id', {
        for (final entry in assets.entries)
          entry.key: base64Decode(entry.value),
        'theme.json': Uint8List.fromList(
          utf8.encode(jsonEncode(record['json'])),
        ),
      });
      await prefs.remove(key);
    } on Object {
      // 读不出的旧记录不阻塞其它主题，保留键等人工处理。 见 docs/openspec/changes/theme/design.md
    }
  }
}
