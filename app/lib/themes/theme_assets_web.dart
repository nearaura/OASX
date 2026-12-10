import 'dart:convert';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

/// Web 没有 dart:io 的 File，素材统一走 [readThemeAssetBytes]。
typedef ThemeAssetFile = Object;

ThemeAssetFile? themeAssetFile(String path) => null;

Future<Uint8List> readThemeAssetBytes(String path) async {
  final uri = Uri.parse(path);
  final id = uri.host;
  final name = uri.pathSegments.single;
  final prefs = await SharedPreferences.getInstance();
  final text = prefs.getString('oasx.theme.web.$id');
  if (text == null) throw const FormatException('主题已不存在');
  final record = jsonDecode(text) as Map<String, dynamic>;
  return base64Decode((record['assets'] as Map)[name] as String);
}

Future<bool> themeAssetExists(String path) async {
  try {
    await readThemeAssetBytes(path);
    return true;
  } on Object {
    return false;
  }
}
