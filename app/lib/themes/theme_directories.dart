import 'dart:io';

import 'package:oasx/store/store.dart';
import 'package:path/path.dart' as path;

Future<Directory> themePackagesDirectory() async {
  final root = await nativeBlobRootPath();
  return Directory(path.join(root, 'themes')).create(recursive: true);
}
