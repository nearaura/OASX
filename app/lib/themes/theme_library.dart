import 'dart:convert';
import 'dart:typed_data';
import 'package:shared_preferences/shared_preferences.dart';
import 'theme_pack_validator.dart';

class ThemeLibrary {
  ThemeLibrary(this.preferences);
  final SharedPreferences preferences;
  static const prefix = 'oasx.theme.pack.';
  List<String> get ids =>
      preferences
          .getKeys()
          .where((k) => k.startsWith(prefix))
          .map((k) => k.substring(prefix.length))
          .toList()
        ..sort();

  Future<InstalledTheme> install(Uint8List bytes) async {
    final validated = await validateThemeArchive(bytes);
    final persisted = base64Encode(exportTheme(validated));
    if (!await preferences.setString(
      '$prefix${validated.pack.id}',
      persisted,
    )) {
      throw StateError('无法保存主题，请检查存储空间');
    }
    return validated;
  }

  Future<InstalledTheme> load(String id) async {
    final stored = preferences.getString('$prefix$id');
    if (stored == null) throw const FormatException('主题已不存在，请重新导入');
    return validateThemeArchive(base64Decode(stored));
  }

  Future<void> remove(String id) async {
    if (!await preferences.remove('$prefix$id')) throw StateError('主题删除失败');
  }
}
