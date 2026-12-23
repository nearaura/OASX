import 'package:oasx/platform/update/unsupported_update_platform.dart';
import 'package:oasx/update/update_platform.dart';

AppUpdatePlatform createHostUpdatePlatform() =>
    createUnsupportedUpdatePlatform();
