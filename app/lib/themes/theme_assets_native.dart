import 'dart:io';
import 'dart:typed_data';

Future<Uint8List> readThemeAssetBytes(String path) => File(path).readAsBytes();
Future<bool> themeAssetExists(String path) => File(path).exists();
