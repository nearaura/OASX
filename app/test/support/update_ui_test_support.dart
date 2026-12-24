import 'package:oasx/state/update/app_update_state.dart';

final class TestAppUpdateController extends AppUpdateController {
  TestAppUpdateController(
    this.initial, {
    this.checkResult = AppUpdateCheckResult.upToDate,
    this.autoCheckAvailable = false,
  });

  final AppUpdateState initial;
  AppUpdateCheckResult checkResult;
  bool autoCheckAvailable;

  int checkCalls = 0;
  bool lastManual = false;
  int autoCheckCalls = 0;
  bool? autoCheckValue;
  int startDownloadCalls = 0;
  int cancelDownloadCalls = 0;
  int installCalls = 0;
  int requestPermissionCalls = 0;
  int cancelPermissionCalls = 0;
  int ignoreCalls = 0;
  int unignoreCalls = 0;
  int openReleasePageCalls = 0;

  @override
  Future<AppUpdateState> build() async => initial;

  @override
  Future<AppUpdateCheckResult> check({bool manual = false}) async {
    checkCalls++;
    lastManual = manual;
    return checkResult;
  }

  @override
  Future<bool> maybeAutoCheck() async {
    autoCheckCalls++;
    return autoCheckAvailable;
  }

  @override
  Future<void> setAutoCheck(bool enabled) async {
    autoCheckValue = enabled;
  }

  @override
  Future<void> startDownload() async {
    startDownloadCalls++;
  }

  @override
  void cancelDownload() {
    cancelDownloadCalls++;
  }

  @override
  Future<void> ignoreCurrent() async {
    ignoreCalls++;
  }

  @override
  Future<void> unignoreCurrent() async {
    unignoreCalls++;
  }

  @override
  Future<void> install() async {
    installCalls++;
  }

  @override
  void cancelPermissionRequest() {
    cancelPermissionCalls++;
  }

  @override
  Future<void> requestInstallPermission() async {
    requestPermissionCalls++;
  }

  @override
  Future<void> openReleasePage() async {
    openReleasePageCalls++;
  }
}
