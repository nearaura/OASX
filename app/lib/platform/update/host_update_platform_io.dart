import 'dart:io';

import 'package:oasx/platform/update/android_update_platform.dart';
import 'package:oasx/platform/update/windows_update_platform.dart';
import 'package:oasx/update/update_platform.dart';

AppUpdatePlatform createHostUpdatePlatform() {
  if (Platform.isWindows) return WindowsUpdatePlatform();
  if (Platform.isAndroid) return AndroidUpdatePlatform();
  return const UnsupportedUpdatePlatform();
}
