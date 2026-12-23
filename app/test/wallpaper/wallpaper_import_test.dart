import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/wallpaper/wallpaper_import.dart';

import '../l10n/support/memory_blob_store.dart';

void main() {
  test('像素尺寸与边缘色在 Web 解码路径下也能读到', () async {
    final bytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAIAAAD91JpzAAAAEElEQVR4nGP8zwACTGCSAQANHQEDgslx/wAAAABJRU5ErkJggg==',
    );
    final previous = FilePickerPlatform.instance;
    addTearDown(() => FilePickerPlatform.instance = previous);
    FilePickerPlatform.instance = _Picker(_File(bytes));
    final blobs = MemoryBlobStore();

    final result = await importWallpaper(blobs);

    expect(result.problem, isNull);
    final wallpaper = result.wallpaper!;
    expect(wallpaper.width, 2);
    expect(wallpaper.height, 2);
    expect(wallpaper.edge, 0xFFFF0000);
    expect(blobs.files[wallpaper.path], bytes);
  });
}

final class _Picker extends FilePickerPlatform {
  _Picker(this.file);

  final PlatformFile file;

  @override
  Future<List<PlatformFile>> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => [file];
}

final class _File extends PlatformFile {
  _File(this.bytes);

  final Uint8List bytes;

  @override
  String get name => 'wallpaper.png';

  @override
  Uri get uri => Uri.parse('blob:test');

  @override
  Never get xFile => throw UnimplementedError();

  @override
  int? lengthSync() => bytes.length;

  @override
  Future<int?> length() async => bytes.length;

  @override
  Future<Uint8List> readAsBytes() async => bytes;

  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(bytes);
}
