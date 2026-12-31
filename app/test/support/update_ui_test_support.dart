import 'package:oasx/state/update/app_update_state.dart';

final class TestAppUpdateController extends AppUpdateController {
  TestAppUpdateController(
    this.initial, {
    this.checkResult = AppUpdateCheckResult.upToDate,
    this.autoCheckAvailable = false,
  });

  // ignore: riverpod_lint/avoid_public_notifier_properties
  final AppUpdateState initial;
  // ignore: riverpod_lint/avoid_public_notifier_properties
  AppUpdateCheckResult checkResult;
  // ignore: riverpod_lint/avoid_public_notifier_properties
  bool autoCheckAvailable;

  // ignore: riverpod_lint/avoid_public_notifier_properties
  int checkCalls = 0;
  // ignore: riverpod_lint/avoid_public_notifier_properties
  bool lastManual = false;
  // ignore: riverpod_lint/avoid_public_notifier_properties
  int autoCheckCalls = 0;
  // ignore: riverpod_lint/avoid_public_notifier_properties
  bool? autoCheckValue;
  // ignore: riverpod_lint/avoid_public_notifier_properties
  int startDownloadCalls = 0;
  // ignore: riverpod_lint/avoid_public_notifier_properties
  int cancelDownloadCalls = 0;
  // ignore: riverpod_lint/avoid_public_notifier_properties
  int installCalls = 0;
  // ignore: riverpod_lint/avoid_public_notifier_properties
  int requestPermissionCalls = 0;
  // ignore: riverpod_lint/avoid_public_notifier_properties
  int cancelPermissionCalls = 0;
  // ignore: riverpod_lint/avoid_public_notifier_properties
  int ignoreCalls = 0;
  // ignore: riverpod_lint/avoid_public_notifier_properties
  int unignoreCalls = 0;
  // ignore: riverpod_lint/avoid_public_notifier_properties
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
