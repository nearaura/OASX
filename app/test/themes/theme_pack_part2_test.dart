import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:oasx/state/appearance_state.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/themes/appearance_preferences.dart';
import 'package:oasx/themes/theme_pack_validator.dart';
import 'package:oasx/ui/themes/legacy_theme.dart';
import 'package:oasx/ui/themes/platform_fonts.dart';
import 'package:oasx/ui/themes/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../store/support/storage_test_support.dart';

Uint8List workshopPng(int width, int height) => Uint8List.fromList(
  image.encodePng(image.Image(width: width, height: height)),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  Map<String, Object?> seamManifest([
    Map<String, Object?> overrides = const {},
  ]) => {'schema': 1, 'id': 'seams', 'name': 'Seams', ...overrides};
  test(
    'localized text prefers the matching language and falls back to the other',
    () {
      const both = ThemeLocalizedText(zh: '你好', en: 'Hello');
      expect(both.resolve('en'), 'Hello');
      expect(both.resolve('zh'), '你好');
      expect(both.resolve('ja'), '你好');
      expect(both.resolve(null), '你好');
      expect(const ThemeLocalizedText(zh: '你好').resolve('en'), '你好');
      expect(const ThemeLocalizedText(en: 'Hello').resolve('zh'), 'Hello');
    },
  );

  test('validator accepts WebP and GIF images only when the header matches the extension', () {
    final manifest = seamManifest({
      'surfaces': {'backdropImage': 'rain.gif'},
      'components': {'assistantAvatar': 'bot.webp', 'userAvatar': 'me.png'},
    });
    Uint8List gifOf(int screen, int frame) => Uint8List.fromList([
      ...'GIF89a'.codeUnits,
      screen & 0xFF,
      screen >> 8,
      screen & 0xFF,
      screen >> 8,
      0,
      0,
      0,
      0x21,
      0xF9,
      4,
      0,
      0,
      0,
      0,
      0,
      0x2C,
      0,
      0,
      0,
      0,
      frame & 0xFF,
      frame >> 8,
      frame & 0xFF,
      frame >> 8,
      0,
      2,
      2,
      0x4C,
      0x01,
      0,
      0x3B,
    ]);
    final gif = gifOf(1, 1);
    Uint8List webpOf(int w, int h) => Uint8List.fromList([
      ...'RIFF'.codeUnits,
      22,
      0,
      0,
      0,
      ...'WEBP'.codeUnits,
      ...'VP8X'.codeUnits,
      10,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      (w - 1) & 0xFF,
      ((w - 1) >> 8) & 0xFF,
      0,
      (h - 1) & 0xFF,
      ((h - 1) >> 8) & 0xFF,
      0,
    ]);
    final webp = webpOf(64, 64);
    final png = workshopPng(8, 8);
    final validated = ThemePackValidator.validateParts(manifest, {
      'rain.gif': gif,
      'bot.webp': webp,
      'me.png': png,
    });
    expect(validated.assets.keys.toSet(), {'rain.gif', 'bot.webp', 'me.png'});
    for (final renamed in [
      {'rain.gif': webp, 'bot.webp': webp, 'me.png': png},
      {'rain.gif': gif, 'bot.webp': png, 'me.png': png},
      {'rain.gif': gif, 'bot.webp': webp, 'me.png': gif},
      {'rain.gif': gif, 'bot.webp': webpOf(5000, 16), 'me.png': png},
      {'rain.gif': gifOf(4096 + 1, 1), 'bot.webp': webp, 'me.png': png},
      {'rain.gif': gifOf(1, 8192), 'bot.webp': webp, 'me.png': png},
      {
        'rain.gif': Uint8List.fromList([
          ...'GIF89a'.codeUnits,
          1,
          0,
          1,
          0,
          0,
          0,
          0,
          0x3B,
        ]),
        'bot.webp': webp,
        'me.png': png,
      },
    ]) {
      expect(
        () => ThemePackValidator.validateParts(manifest, renamed),
        throwsA(isA<ThemeValidationException>()),
      );
    }
  });

  test('validator checks referenced PNGs and OTF/TTF fonts and rejects invalid archives', () {
    final pngBytes = workshopPng(8, 8);
    final fontBytes = Uint8List.fromList([
      0x4F,
      0x54,
      0x54,
      0x4F,
      0,
      1,
      0,
      0,
      0,
      0,
      0,
      0,
      1,
      2,
      3,
      4,
    ]);
    final manifest = {
      'schema': 1,
      'id': 'ink-scroll',
      'name': '墨卷',
      'title': {'zh': '墨卷', 'en': 'Ink Scroll'},
      'description': 'Custom font and hero illustration theme.',
      'tags': ['墨卷', 'serif'],
      'author': 'Author',
      'license': 'CC0-1.0',
      'source': 'https://source.example/ink-scroll',
      'palette': {
        'seed': '#8B3A2B',
        'tintHue': 68,
        'tintChroma': 0.25,
        'glowOpacity': 0.0,
      },
      'surfaces': {
        'preset': 'paper',
        'backdropImage': 'texture.png',
        'backdropOpacity': 0.24,
        'backdropRepeat': true,
      },
      'typography': {'readingFont': 'book.otf', 'readingLineHeight': 1.68},
      'shapes': {'cornerScale': 0.75, 'borderWidth': 1.0},
      'components': {
        'headerStyle': 'ghost',
        'composerStyle': 'solidPaper',
        'sendButtonStyle': 'ink',
        'assistantStyle': 'card',
        'useReadingFontForReply': true,
        'codeBlockStyle': 'outlined',
      },
      'emptyState': {
        'layout': 'editorial',
        'heroStyle': 'customImage',
        'heroImage': 'hero.png',
        'suggestionsDisplay': 'collapsible',
      },
    };
    final archive = Archive()
      ..add(ArchiveFile.bytes('theme.json', utf8.encode(jsonEncode(manifest))))
      ..add(ArchiveFile.bytes('texture.png', pngBytes))
      ..add(ArchiveFile.bytes('hero.png', pngBytes))
      ..add(ArchiveFile.bytes('book.otf', fontBytes));
    final zipBytes = Uint8List.fromList(ZipEncoder().encode(archive));
    final validated = ThemePackValidator.validateArchive(
      zipBytes,
      market: true,
    );
    expect(validated.pack.id, 'ink-scroll');
    expect(validated.pack.surfaces.backdropRepeat, isTrue);
    expect(
      validated.pack.components.codeBlockStyle,
      ThemeCodeBlockStyle.outlined,
    );
    expect(validated.assets.keys.toSet(), {
      'texture.png',
      'hero.png',
      'book.otf',
    });
    final badFontArchive = Archive()
      ..add(ArchiveFile.bytes('theme.json', utf8.encode(jsonEncode(manifest))))
      ..add(ArchiveFile.bytes('texture.png', pngBytes))
      ..add(ArchiveFile.bytes('hero.png', pngBytes))
      ..add(
        ArchiveFile.bytes(
          'book.otf',
          Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]),
        ),
      );
    expect(
      () => ThemePackValidator.validateArchive(
        Uint8List.fromList(ZipEncoder().encode(badFontArchive)),
      ),
      throwsA(isA<ThemeValidationException>()),
    );
  });

  test('AppearanceController activates and persists theme packs and clears on preset selection', () async {
    final container = ProviderContainer(overrides: storageOverrides());
    addTearDown(container.dispose);
    final store = await container.read(storageReadyProvider.future);
    expect(container.read(activeThemePackProvider), isNull);
    await container.read(appearanceProvider.notifier).selectThemePack('paper');
    expect(container.read(activeThemePackProvider), ThemePack.paper);
    expect(container.read(accentProvider).seed, const Color(0xFFA14732));
    await pumpEventQueue();
    expect(
      jsonDecode(
        (await store.read(AppearancePreferences.appearance))!.valueJson,
      ) as Map,
      containsPair('themePackId', 'paper'),
    );
    await container.read(appearanceProvider.notifier).selectPreset('daiqing');
    expect(container.read(activeThemePackProvider), isNull);
    expect(container.read(accentProvider), AppAccent.daiqing);
    await pumpEventQueue();
    expect(
      (jsonDecode(
        (await store.read(AppearancePreferences.appearance))!.valueJson,
      ) as Map).containsKey('themePackId'),
      isFalse,
    );
  });
}
