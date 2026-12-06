import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:archive/archive.dart';
import 'theme_pack.dart';
import 'builtin_themes.dart';

const themeArchiveLimit = 34 * 1024 * 1024;
const themeAssetLimit = 32 * 1024 * 1024;

class InstalledTheme {
  InstalledTheme(this.pack, Map<String, Uint8List> assets)
    : assets = Map.unmodifiable(assets);
  final ThemePack pack;
  final Map<String, Uint8List> assets;
}

Future<InstalledTheme> validateThemeArchive(Uint8List bytes) async {
  if (bytes.length > themeArchiveLimit) {
    throw const FormatException('主题压缩包超过 34 MB');
  }
  final directory = ZipDirectory()..read(InputMemoryStream(bytes));
  if (directory.fileHeaders.isEmpty || directory.fileHeaders.length > 16) {
    throw const FormatException('主题包应包含 1–16 个文件');
  }
  var total = 0;
  final names = <String>{};
  for (final header in directory.fileHeaders) {
    final name = header.filename;
    total += header.uncompressedSize;
    if (!safeAssetName(name) ||
        !names.add(name.toLowerCase()) ||
        (header.externalFileAttributes >> 16) & 0xf000 == 0xa000) {
      throw const FormatException('主题文件名无效、重复或包含链接');
    }
    final limit = name == 'theme.json'
        ? 128 * 1024
        : (name.toLowerCase().endsWith('.ttf') ||
                  name.toLowerCase().endsWith('.otf')
              ? 16 * 1024 * 1024
              : 8 * 1024 * 1024);
    if (header.uncompressedSize > limit ||
        total > themeAssetLimit + 128 * 1024) {
      throw const FormatException('主题解压后超过资源上限');
    }
  }
  final archive = ZipDecoder().decodeBytes(bytes);
  final files = <String, Uint8List>{};
  for (final file in archive) {
    if (!file.isFile) throw const FormatException('素材必须平铺在 ZIP 顶层');
    final data = file.readBytes();
    if (data == null ||
        data.length != file.size ||
        getCrc32(data) != file.crc32) {
      throw const FormatException('主题文件校验失败');
    }
    files[file.name] = data;
  }
  final manifest = files.remove('theme.json');
  if (manifest == null) throw const FormatException('主题包缺少 theme.json');
  final decoded = jsonDecode(utf8.decode(manifest));
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('主题清单必须是对象');
  }
  final pack = ThemePack.parse(decoded, builtIns: builtInThemes);
  final required = {...pack.imageAssets, ...pack.fontAssets};
  if (required.length != files.length || !required.containsAll(files.keys)) {
    throw const FormatException('素材必须全部被清单引用，且不能缺失');
  }
  for (final name in pack.imageAssets) {
    final data = files[name];
    if (data == null) throw FormatException('缺少图片：$name');
    final buffer = await ui.ImmutableBuffer.fromUint8List(data);
    ui.ImageDescriptor? descriptor;
    try {
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      if (descriptor.width > 4096 ||
          descriptor.height > 4096 ||
          descriptor.width * descriptor.height > 4194304) {
        throw FormatException('图片尺寸超过上限：$name');
      }
      final codec = await descriptor.instantiateCodec();
      try {
        final frame = await codec.getNextFrame();
        frame.image.dispose();
      } finally {
        codec.dispose();
      }
    } finally {
      descriptor?.dispose();
      buffer.dispose();
    }
    final tag = String.fromCharCodes(data.take(12));
    final lower = name.toLowerCase();
    final matches =
        (lower.endsWith('.png') &&
            data.length >= 8 &&
            data[0] == 137 &&
            tag.substring(1).startsWith('PNG')) ||
        (lower.endsWith('.gif') && tag.startsWith('GIF8')) ||
        (lower.endsWith('.webp') &&
            tag.startsWith('RIFF') &&
            tag.endsWith('WEBP'));
    if (!matches) throw FormatException('图片格式与扩展名不符：$name');
  }
  if (pack.fontAssets.length > 4) throw const FormatException('最多四个字体');
  for (final name in pack.fontAssets) {
    final data = files[name];
    if (data == null || data.length < 12) throw FormatException('字体无效：$name');
    final tag = String.fromCharCodes(data.take(4));
    if (tag != 'OTTO' &&
        tag != 'true' &&
        !(data[0] == 0 && data[1] == 1 && data[2] == 0 && data[3] == 0)) {
      throw FormatException('字体格式无效：$name');
    }
  }
  return InstalledTheme(pack, files);
}

Uint8List exportTheme(InstalledTheme theme) {
  final archive = Archive();
  final manifest = utf8.encode(encodeTheme(theme.pack));
  archive.add(ArchiveFile('theme.json', manifest.length, manifest));
  for (final e in theme.assets.entries) {
    archive.add(ArchiveFile(e.key, e.value.length, e.value));
  }
  return Uint8List.fromList(ZipEncoder().encode(archive));
}
