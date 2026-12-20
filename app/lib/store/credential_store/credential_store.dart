import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// 秘密值的唯一入口。普通数据库、快照和备份包都不碰它。Web 端由浏览器 WebCrypto + 同源存储实现，只能算弱保护：同一浏览器配置下的脚本 可以读到，不能当跨设备恢复凭据，也不能进备份包。 见 docs/openspec/changes/storage-architecture/design.md
abstract interface class CredentialStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);
}

// 落到系统凭据库：Android/iOS/macOS 是 Keystore/Keychain，Linux 是 libsecret，Windows 是 Credential Manager。 见 docs/openspec/changes/storage-architecture/design.md
final class PlatformCredentialStore implements CredentialStore {
  PlatformCredentialStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}
