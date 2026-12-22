import 'package:oasx/platform/update/host_update_platform_stub.dart'
    if (dart.library.io) 'package:oasx/platform/update/host_update_platform_io.dart'
    as implementation;
import 'package:oasx/update/update_platform.dart';

AppUpdatePlatform createHostUpdatePlatform() =>
    implementation.createHostUpdatePlatform();
