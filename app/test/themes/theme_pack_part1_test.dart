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
  test('dialogs and bottom sheets follow the theme card radius', () {
    final themed = buildLightTheme(
      themePack: const ThemePack(
        id: 'modal-radius-18',
        name: 'Modal radius 18',
        shapes: ThemeShapeSpec(cardRadius: 18),
      ),
    );
    final dialog = themed.dialogTheme.shape as RoundedSuperellipseBorder;
    expect(dialog.borderRadius, const BorderRadius.all(Radius.circular(18)));
    final sheet = themed.bottomSheetTheme.shape as RoundedSuperellipseBorder;
    expect(
      sheet.borderRadius,
      const BorderRadius.vertical(top: Radius.circular(18)),
    );
    final drawer = themed.drawerTheme.shape as RoundedSuperellipseBorder;
    expect(
      drawer.borderRadius,
      const BorderRadius.only(
        topRight: Radius.circular(18),
        bottomRight: Radius.circular(18),
      ),
    );
  });

  test('legacy page theme no longer overrides the card shape', () {
    final themed = buildLightTheme(
      themePack: const ThemePack(
        id: 'legacy-card-radius-18',
        name: 'Legacy card radius 18',
        shapes: ThemeShapeSpec(cardRadius: 18),
      ),
    );
    final legacy = legacyPageTheme(themed);
    expect(legacy.cardTheme, same(themed.cardTheme));
    final shape = legacy.cardTheme.shape as RoundedSuperellipseBorder;
    expect(shape.borderRadius, const BorderRadius.all(Radius.circular(18)));
  });

  test('theme text keeps baseline role sizes and uses the platform font', () {
    const pack = ThemePack(
      id: 'custom-font',
      name: 'Custom font',
      typography: ThemeTypographySpec(uiFont: 'mono'),
    );
    final base = buildLightTheme().textTheme;
    final themed = buildLightTheme(themePack: pack).textTheme;
    final platform = AppPlatformFonts.current;
    expect(themed.bodyMedium!.fontFamily, platform.uiFamily);
    expect(themed.bodyMedium!.fontFamilyFallback, platform.cjkFallback);
    expect(themed.bodyMedium!.fontSize, base.bodyMedium!.fontSize);
    expect(themed.headlineMedium!.fontSize, base.headlineMedium!.fontSize);
  });

  test('theme text only requests the 400 and 700 weights', () {
    final text = buildLightTheme().textTheme;
    for (final style in [
      text.displayLarge,
      text.headlineMedium,
      text.titleLarge,
      text.titleMedium,
      text.bodyLarge,
      text.bodyMedium,
      text.labelLarge,
      text.labelSmall,
    ]) {
      expect(
        style!.fontWeight,
        anyOf(isNull, FontWeight.w400, FontWeight.w700),
        reason: '${style.fontSize}',
      );
    }
  });

  test(
    'retired typography tokens are ignored on import and dropped on export',
    () {
      final pack = ThemePack.parse(const <String, Object?>{
        'schema': 1,
        'id': 'retired',
        'name': 'Retired',
        'typography': <String, Object?>{
          'readingFont': 'serif',
          'readingLineHeight': 1.68,
          'headingWeight': 700,
          'codeScale': 0.9,
        },
      });
      expect(pack.typography.readingFont, 'serif');
      expect(pack.typography.toJson(), {'readingFont': 'serif'});
    },
  );

  testWidgets('text buttons use the same font as body text', (tester) async {
    TextTheme? textTheme;
    ButtonStyle? buttonStyle;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        home: Builder(
          builder: (context) {
            final theme = Theme.of(context);
            textTheme = theme.textTheme;
            buttonStyle = theme.textButtonTheme.style;
            return Center(
              child: TextButton(onPressed: () {}, child: const Text('重启')),
            );
          },
        ),
      ),
    );
    final style = buttonStyle!.textStyle!.resolve({})!;
    expect(style.fontFamily, textTheme!.bodyMedium!.fontFamily);
    expect(style.fontFamilyFallback, textTheme!.bodyMedium!.fontFamilyFallback);
    expect(style.fontSize, textTheme!.labelLarge!.fontSize);
  });

  test('built-in theme packs round-trip through JSON and project distinct theme styles', () {
    expect(ThemePack.builtIns.map((p) => p.id), [
      'paper',
      'bamboo-celadon',
      'terminal-noir',
      'sakura-card',
      'amber-cafe',
    ]);
    for (final pack in ThemePack.builtIns) {
      final parsed = ThemePack.parse(pack.toJson());
      expect(parsed, pack);
      final light = buildLightTheme(
        accent: AppAccent.fromThemePack(pack),
        themePack: pack,
      );
      final dark = buildDarkTheme(
        accent: AppAccent.fromThemePack(pack),
        themePack: pack,
      );
      expect(light.extension<OasxThemeStyle>()?.pack, pack);
      expect(dark.extension<OasxThemeStyle>()?.pack, pack);
    }
    final paperLight = buildLightTheme(
      accent: AppAccent.fromThemePack(ThemePack.paper),
      themePack: ThemePack.paper,
    );
    final paperSurfaces = paperLight.extension<OasxSurfaces>()!;
    expect(paperSurfaces.glowPrimary, Colors.transparent);
    expect(paperSurfaces.chrome.blurs, isFalse);
    expect(paperSurfaces.userBubble, const Color(0xFFEAE3D4));
    final paperStyle = paperLight.extension<OasxThemeStyle>()!;
    expect(paperStyle.components.headerStyle, ThemeHeaderStyle.ghost);
    expect(paperStyle.components.sendButtonStyle, ThemeSendButtonStyle.ink);
    expect(paperStyle.emptyState.heroStyle, ThemeHeroStyle.seal);
  });

  test(
    'seam fields round-trip through JSON and reject out-of-range values',
    () {
      final manifest = seamManifest({
        'palette': {
          'seed': '#2B6A58',
          'light': {
            'link': '#1A5FB4',
            'rule': '#802B6A58',
            'patternInk': '#14322A',
          },
          'dark': {
            'sendButton': '#7FC7B0',
            'onSendButton': '#0E1315',
            'cardFill': '#CC1A2521',
            'danger': '#FF6B6B',
            'syntaxKeyword': '#E0A458',
            'syntaxString': '#9CCB8B',
            'syntaxNumber': '#F2B880',
            'syntaxComment': '#997F8A80',
            'syntaxFunction': '#8FB8DE',
            'syntaxType': '#7FC7B0',
          },
        },
        'surfaces': {
          'preset': 'paper',
          'pattern': 'grid',
          'patternOpacity': 0.1,
          'patternScale': 1.5,
          'glowLayout': 'top',
          'backdropImage': 'rain.gif',
          'backdropBlur': 40,
          'backdropAlign': 'bottom',
          'backdropAnimate': false,
        },
        'typography': {'uiFont': 'serif'},
        'shapes': {
          'cornerStyle': 'bevel',
          'bubbleCorners': 'tail',
          'bubbleRadius': 20,
          'cardRadius': 0,
          'codeRadius': 6,
          'composerRadius': 36,
          'bubblePadH': 18,
          'bubblePadV': 10,
        },
        'components': {
          'assistantStyle': 'quote',
          'sendButtonStyle': 'outlined',
          'sendButtonShape': 'square',
          'codeHeaderStyle': 'plain',
          'turnDivider': 'dashed',
          'headingStyle': 'marker',
          'bulletStyle': 'diamond',
          'headerTitleFont': 'heading',
          'userLabel': {'zh': '我', 'en': 'Me'},
          'assistantLabel': {'en': 'Reply'},
          'assistantAvatar': 'bot.webp',
          'userAvatar': 'me.png',
          'composerHint': {'zh': '写点什么'},
        },
        'emptyState': {
          'heroStyle': 'seal',
          'heroGlyph': '竹韵',
          'heroScale': 1.4,
          'greeting': {'zh': '见字如面'},
          'subtitle': {'zh': '慢慢写', 'en': 'Take your time'},
        },
      });
      final pack = ThemePack.parse(manifest);
      expect(pack.palette.light.link, 0xFF1A5FB4);
      expect(pack.palette.light.rule, 0x802B6A58);
      expect(pack.surfaces.pattern, ThemeBackdropPattern.grid);
      expect(pack.typography.uiFont, 'serif');
      expect(pack.shapes.cardRadius, 0);
      expect(pack.components.turnDivider, ThemeTurnDivider.dashed);
      expect(pack.emptyState.heroGlyph, '竹韵');
      expect(pack.palette.dark.cardFill, 0xCC1A2521);
      expect(
        [
          for (final role in const [
            'Keyword',
            'String',
            'Number',
            'Comment',
            'Function',
            'Type',
          ])
            pack.palette.dark['syntax$role'],
        ],
        [
          0xFFE0A458,
          0xFF9CCB8B,
          0xFFF2B880,
          0x997F8A80,
          0xFF8FB8DE,
          0xFF7FC7B0,
        ],
      );
      expect(pack.surfaces.backdropAnimate, isFalse);
      expect(pack.referencedImages, {'rain.gif', 'bot.webp', 'me.png'});
      expect(
        ThemePack.parse(
          jsonDecode(jsonEncode(pack.toJson())) as Map<String, Object?>,
        ),
        pack,
      );
      expect(
        pack.shapes.copyWith(bubbleRadius: () => null, bubblePadH: 12),
        ThemeShapeSpec.parse({
          ...manifest['shapes']! as Map,
          'bubbleRadius': null,
          'bubblePadH': 12,
        }),
      );
      for (final (index, key) in ThemeColorOverrides.tokenKeys.indexed) {
        final one = const ThemeColorOverrides().withToken(
          key,
          0xFF000000 + index,
        );
        expect(one[key], 0xFF000000 + index);
        expect(one.toJson().keys, [key]);
        expect(one.withToken(key, null).isEmpty, isTrue);
      }
      for (final bad in <Map<String, Object?>>[
        {
          'surfaces': {'patternScale': 3.5},
        },
        {
          'surfaces': {'pattern': 'stripes'},
        },
        {
          'surfaces': {'backdropBlur': 41},
        },
        {
          'surfaces': {'backdropImage': 'photo.jpg'},
        },
        {
          'typography': {'uiFont': 12},
        },
        {
          'shapes': {'bubbleRadius': 37},
        },
        {
          'components': {'bulletStyle': 'star'},
        },
        {
          'components': {
            'userLabel': {'zh': '字' * 17},
          },
        },
        {
          'components': {
            'userLabel': {'ja': 'わたし'},
          },
        },
        {
          'emptyState': {'heroScale': 0.5},
        },
        {
          'palette': {
            'light': {'link': 'blue'},
          },
        },
      ]) {
        expect(
          () => ThemePack.parse(seamManifest(bad)),
          throwsFormatException,
          reason: '$bad',
        );
      }
    },
  );

  test('glyph and seal heroes require a 1 to 4 character heroGlyph', () {
    ThemePack parse(Map<String, Object?> emptyState) =>
        ThemePack.parse(seamManifest({'emptyState': emptyState}));
    expect(
      parse({'heroStyle': 'glyph', 'heroGlyph': '墨'}).emptyState.heroStyle,
      ThemeHeroStyle.glyph,
    );
    expect(parse({'heroGlyph': '😀a文b'}).emptyState.heroGlyph, '😀a文b');
    expect(() => parse({'heroStyle': 'glyph'}), throwsFormatException);
    expect(() => parse({'heroStyle': 'seal'}), throwsFormatException);
    expect(
      () => parse({'heroStyle': 'seal', 'heroGlyph': '一二三四五'}),
      throwsFormatException,
    );
    expect(
      () => parse({'heroStyle': 'seal', 'heroGlyph': ' '}),
      throwsFormatException,
    );
  });

  test('extends inherits a built-in look, overrides it, and drops keys set to null', () {
    final pack = ThemePack.parse(
      seamManifest({
        'extends': 'paper',
        'palette': {
          'light': {'link': '#112233', 'userBubble': null},
        },
        'components': {'assistantStyle': 'quote', 'sendButtonStyle': null},
        'typography': null,
      }),
    );
    expect(pack.id, 'seams');
    expect(pack.name, 'Seams');
    expect(pack.description, isEmpty);
    expect(pack.palette.seed, ThemePack.paper.palette.seed);
    expect(pack.palette.dark, ThemePack.paper.palette.dark);
    expect(
      pack.palette.light,
      ThemePack.paper.palette.light
          .withToken('link', 0xFF112233)
          .withToken('userBubble', null),
    );
    expect(
      pack.components,
      ThemePack.paper.components.copyWith(
        assistantStyle: ThemeAssistantStyle.quote,
        sendButtonStyle: ThemeSendButtonStyle.primary,
      ),
    );
    expect(pack.typography, const ThemeTypographySpec());
    expect(pack.emptyState, ThemePack.paper.emptyState);
    expect(pack.toJson().containsKey('extends'), isFalse);
    expect(ThemePack.parse(pack.toJson()), pack);
    expect(
      () => ThemePack.parse(seamManifest({'extends': 'not-a-built-in'})),
      throwsFormatException,
    );
  });
}
