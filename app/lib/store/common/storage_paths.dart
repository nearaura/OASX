import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

abstract final class StoragePaths {
  static Future<Directory> supportRoot() async {
    final directory = await getApplicationSupportDirectory();
    return directory.create(recursive: true);
  }

  static Future<Directory> dbDir() => _subdirectory('db');

  static Future<Directory> blobsDir() => _subdirectory('blobs');

  static Future<Directory> _subdirectory(String name) async {
    final root = await supportRoot();
    return Directory(path.join(root.path, name)).create(recursive: true);
  }
}
