import 'dart:io';
import 'dart:typed_data';

/// 原生侧把素材当真实文件；Web 侧由条件导出返回 null，素材走字节读取。
typedef ThemeAssetFile = File;

ThemeAssetFile? themeAssetFile(String path) => File(path);

Future<Uint8List> readThemeAssetBytes(String path) => File(path).readAsBytes();
Future<bool> themeAssetExists(String path) => File(path).exists();
