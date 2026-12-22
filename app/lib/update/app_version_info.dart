import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/update/app_version.dart';
import 'package:package_info_plus/package_info_plus.dart';

final appVersionProvider = FutureProvider<AppVersionInfo>((ref) async {
  final info = await PackageInfo.fromPlatform();
  final version =
      AppVersion.tryParse(info.version) ?? const AppVersion(0, 0, 0);
  final build = int.tryParse(info.buildNumber);
  return AppVersionInfo(
    version: build == null ? version : version.withBuild(build),
  );
});

final class AppVersionInfo {
  const AppVersionInfo({required this.version});

  final AppVersion version;
}
