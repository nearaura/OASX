import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/themes/submenu_icon_style.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:oasx/ui/themes/oasx_glyphs.dart';

void main() {
  test(
    'SubmenuIconStyle resolves submenu roles without changing role constants',
    () {
      expect(AppIcons.home, OasxGlyphs.house);
      expect(
        AppIcons.resolve(AppIcons.home, SubmenuIconStyle.outline),
        OasxGlyphs.house,
      );
      expect(
        AppIcons.resolve(AppIcons.home, SubmenuIconStyle.semiBold),
        OasxGlyphs.houseSemiBold,
      );
      expect(
        AppIcons.resolve(AppIcons.home, SubmenuIconStyle.filled),
        OasxGlyphs.houseFill,
      );
      expect(AppIcons.regenerate, OasxGlyphs.arrowClockwise);
      expect(
        AppIcons.resolve(AppIcons.back, SubmenuIconStyle.filled),
        AppIcons.back,
      );
    },
  );
  test('native group scroll asset exists in the bundle directory', () {
    expect(File('assets/icons/submenu/native/Group.png').existsSync(), isTrue);
  });
  test('native icon assets are at most 100x100', () {
    final files = Directory('assets/icons/submenu/native')
        .listSync()
        .whereType<File>()
        .where((file) => file.path.toLowerCase().endsWith('.png'));
    expect(files, isNotEmpty);
    for (final file in files) {
      final bytes = file.readAsBytesSync();
      expect(
        bytes.length,
        greaterThanOrEqualTo(24),
        reason: '${file.path} is too short to be a PNG',
      );
      expect(bytes.sublist(1, 4), [0x50, 0x4E, 0x47], reason: file.path);
      final data = ByteData.sublistView(bytes);
      final width = data.getUint32(16);
      final height = data.getUint32(20);
      expect(
        width,
        lessThanOrEqualTo(100),
        reason: '${file.path} width=$width',
      );
      expect(
        height,
        lessThanOrEqualTo(100),
        reason: '${file.path} height=$height',
      );
    }
  });
}
