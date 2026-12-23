import 'dart:io';

import 'package:oasx/platform/update/android_update_platform.dart';
import 'package:oasx/platform/update/unsupported_update_platform.dart';
import 'package:oasx/platform/update/update_downloader.dart';
import 'package:oasx/platform/update/windows_update_platform.dart';
import 'package:oasx/update/update_platform.dart';
import 'package:oasx/update/update_signature.dart';

AppUpdatePlatform createHostUpdatePlatform() {
  final downloader = createPlatformUpdateDownloader();
  final verifier = Ed25519UpdateSignatureVerifier();
  if (Platform.isWindows) {
    return WindowsUpdatePlatform(
      downloaderOverride: downloader,
      verifierOverride: verifier,
    );
  }
  if (Platform.isAndroid) {
    return AndroidUpdatePlatform(
      downloaderOverride: downloader,
      verifierOverride: verifier,
    );
  }
  return createUnsupportedUpdatePlatform();
}
