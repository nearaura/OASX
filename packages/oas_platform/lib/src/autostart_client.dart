import 'autostart_client_stub.dart'
    if (dart.library.io) 'autostart_client_io.dart'
    as platform;

/// 当前构建对开机自启的支持程度。
enum AutostartSupport {
  /// 可以读取和修改当前用户的开机自启。
  supported,

  /// 当前是 MSIX/Store 打包构建：注册表写入会被虚拟化，登录时不会启动。
  packaged,

  /// 当前平台没有实现开机自启。
  unsupportedPlatform,
}

final class AutostartStatus {
  const AutostartStatus({required this.support, required this.enabled});

  final AutostartSupport support;
  final bool enabled;
}

/// 读写失败时抛出；消息里带操作与系统错误码，不静默回退到默认值。
final class AutostartError implements Exception {
  const AutostartError(this.message);

  final String message;

  @override
  String toString() => 'AutostartError: $message';
}

abstract interface class AutostartClient {
  /// 读取系统当前状态，不修改任何配置。
  Future<AutostartStatus> read();

  /// 启用或禁用，并按系统回读结果返回；失败抛 [AutostartError]。
  Future<AutostartStatus> setEnabled(bool enabled);
}

/// 能力不可用时的显式实现：读取返回不支持，写入直接失败。
final class UnsupportedAutostartClient implements AutostartClient {
  const UnsupportedAutostartClient();

  @override
  Future<AutostartStatus> read() async => const AutostartStatus(
    support: AutostartSupport.unsupportedPlatform,
    enabled: false,
  );

  @override
  Future<AutostartStatus> setEnabled(bool enabled) async =>
      throw const AutostartError('当前平台不支持开机自启');
}

AutostartClient createAutostartClient() => platform.createAutostartClient();
