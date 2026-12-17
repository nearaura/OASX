import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';
import 'package:win32/win32.dart';

import 'autostart_client.dart';

const _runKeyPath = r'Software\Microsoft\Windows\CurrentVersion\Run';
const _approvalKeyPath =
    r'Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run';
const _valueName = 'OASX';

/// 任务管理器把启动项标为禁用时写入的首字节。格式未公开，Windows 11 实测为
/// `0x03`；其余值与缺失一律按启用处理。
const _approvalDisabled = 0x03;

AutostartClient createAutostartClient() => Platform.isWindows
    ? const WindowsAutostartClient()
    : const UnsupportedAutostartClient();

/// Windows 用当前用户的 `Run` 项实现开机自启。打包构建（MSIX）下注册表写入会被
/// 虚拟化，因此显式报告 [AutostartSupport.packaged] 而不写注册表。
final class WindowsAutostartClient implements AutostartClient {
  const WindowsAutostartClient();

  @override
  Future<AutostartStatus> read() async {
    if (_isPackaged()) {
      return const AutostartStatus(
        support: AutostartSupport.packaged,
        enabled: false,
      );
    }
    return AutostartStatus(
      support: AutostartSupport.supported,
      enabled: isEnabledAtStartup(
        command: _readStringValue(_runKeyPath, _valueName),
        approval: _readBinaryValue(_approvalKeyPath, _valueName),
        executablePath: Platform.resolvedExecutable,
      ),
    );
  }

  @override
  Future<AutostartStatus> setEnabled(bool enabled) async {
    if (_isPackaged()) {
      throw const AutostartError('Microsoft Store 打包版本不支持开机自启');
    }
    if (enabled) {
      _writeStringValue(
        _runKeyPath,
        _valueName,
        startupCommandFor(Platform.resolvedExecutable),
      );
      // 清掉任务管理器的停用标记，否则登录时仍不会启动。
      _deleteValue(_approvalKeyPath, _valueName);
    } else {
      _deleteValue(_runKeyPath, _valueName);
    }
    return read();
  }
}

/// `Run` 项的值：带引号的绝对路径，支持含空格的安装目录；不附加启动参数。
@visibleForTesting
String startupCommandFor(String executablePath) => '"$executablePath"';

@visibleForTesting
String? executablePathOf(String? command) {
  if (command == null) return null;
  final trimmed = command.trim();
  if (trimmed.isEmpty) return null;
  if (!trimmed.startsWith('"')) return trimmed;
  final end = trimmed.indexOf('"', 1);
  return end == -1 ? trimmed.substring(1) : trimmed.substring(1, end);
}

/// 生效条件：`Run` 值指向当前可执行文件，且没有被任务管理器标记为禁用。
@visibleForTesting
bool isEnabledAtStartup({
  required String? command,
  required List<int>? approval,
  required String executablePath,
}) {
  final registered = executablePathOf(command);
  if (registered == null) return false;
  if (!_samePath(registered, executablePath)) return false;
  return !isDisabledByApproval(approval);
}

@visibleForTesting
bool isDisabledByApproval(List<int>? approval) =>
    approval != null &&
    approval.isNotEmpty &&
    approval.first == _approvalDisabled;

/// `GetCurrentPackageFullName` 的返回值映射；未知返回值返回 null，由调用方报错。
@visibleForTesting
bool? isPackagedFromProbe(int code) {
  if (code == ERROR_INSUFFICIENT_BUFFER) return true;
  if (code == APPMODEL_ERROR_NO_PACKAGE) return false;
  return null;
}

/// `REG_SZ` 按 UTF-16LE 存放，遇到终止符 0 停止。
@visibleForTesting
String decodeUtf16Le(List<int> bytes) {
  final units = <int>[];
  for (var i = 0; i + 1 < bytes.length; i += 2) {
    final unit = bytes[i] | (bytes[i + 1] << 8);
    if (unit == 0) break;
    units.add(unit);
  }
  return String.fromCharCodes(units);
}

bool _samePath(String a, String b) =>
    a.replaceAll('/', r'\').toLowerCase() ==
    b.replaceAll('/', r'\').toLowerCase();

bool _isPackaged() {
  final length = calloc<Uint32>();
  try {
    final result = GetCurrentPackageFullName(length, null);
    final packaged = isPackagedFromProbe(result);
    if (packaged == null) {
      throw AutostartError('无法判断当前是否为打包版本（错误码 $result）');
    }
    return packaged;
  } finally {
    calloc.free(length);
  }
}

String? _readStringValue(String path, String name) {
  final raw = _readRawValue(path, name);
  if (raw == null || raw.type != REG_SZ) return null;
  return decodeUtf16Le(raw.bytes);
}

List<int>? _readBinaryValue(String path, String name) {
  final raw = _readRawValue(path, name);
  if (raw == null || raw.type != REG_BINARY) return null;
  return raw.bytes;
}

({int type, List<int> bytes})? _readRawValue(String path, String name) {
  final key = _openKey(path, KEY_READ);
  if (key == null) return null;
  try {
    final namePtr = name.toNativeUtf16();
    final typePtr = calloc<Uint32>();
    final sizePtr = calloc<Uint32>();
    try {
      var result = RegQueryValueEx(
        key,
        PCWSTR(namePtr),
        typePtr,
        nullptr,
        sizePtr,
      );
      if (result == ERROR_FILE_NOT_FOUND) return null;
      if (result != ERROR_SUCCESS) {
        throw AutostartError('读取注册表值失败：$name（错误码 $result）');
      }
      final size = sizePtr.value;
      final type = typePtr.value;
      if (size == 0) return (type: type, bytes: const <int>[]);
      final dataPtr = calloc<Uint8>(size);
      try {
        result = RegQueryValueEx(
          key,
          PCWSTR(namePtr),
          typePtr,
          dataPtr,
          sizePtr,
        );
        if (result != ERROR_SUCCESS) {
          throw AutostartError('读取注册表值失败：$name（错误码 $result）');
        }
        return (type: type, bytes: dataPtr.asTypedList(sizePtr.value).toList());
      } finally {
        calloc.free(dataPtr);
      }
    } finally {
      calloc.free(namePtr);
      calloc.free(typePtr);
      calloc.free(sizePtr);
    }
  } finally {
    RegCloseKey(key);
  }
}

void _writeStringValue(String path, String name, String value) {
  final key = _openKey(path, KEY_SET_VALUE);
  if (key == null) throw AutostartError('注册表项不存在：$path');
  try {
    final namePtr = name.toNativeUtf16();
    final valuePtr = value.toNativeUtf16();
    try {
      final result = RegSetValueEx(
        key,
        PCWSTR(namePtr),
        REG_SZ,
        valuePtr.cast<Uint8>(),
        (value.length + 1) * 2,
      );
      if (result != ERROR_SUCCESS) {
        throw AutostartError('写入注册表值失败：$name（错误码 $result）');
      }
    } finally {
      calloc.free(namePtr);
      calloc.free(valuePtr);
    }
  } finally {
    RegCloseKey(key);
  }
}

void _deleteValue(String path, String name) {
  final key = _openKey(path, KEY_SET_VALUE);
  if (key == null) return;
  try {
    final namePtr = name.toNativeUtf16();
    try {
      final result = RegDeleteValue(key, PCWSTR(namePtr));
      if (result != ERROR_SUCCESS && result != ERROR_FILE_NOT_FOUND) {
        throw AutostartError('删除注册表值失败：$name（错误码 $result）');
      }
    } finally {
      calloc.free(namePtr);
    }
  } finally {
    RegCloseKey(key);
  }
}

HKEY? _openKey(String path, REG_SAM_FLAGS access) {
  final pathPtr = path.toNativeUtf16();
  final keyPtr = calloc<Pointer>();
  try {
    final result = RegOpenKeyEx(
      HKEY_CURRENT_USER,
      PCWSTR(pathPtr),
      0,
      access,
      keyPtr,
    );
    if (result == ERROR_FILE_NOT_FOUND) return null;
    if (result != ERROR_SUCCESS) {
      throw AutostartError('打开注册表项失败：$path（错误码 $result）');
    }
    return HKEY(keyPtr.value);
  } finally {
    calloc.free(pathPtr);
    calloc.free(keyPtr);
  }
}
