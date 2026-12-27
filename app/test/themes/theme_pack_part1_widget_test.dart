import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:oasx/ui/themes/legacy_theme.dart';
import 'package:oasx/ui/themes/platform_fonts.dart';
import 'package:oasx/ui/themes/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

Uint8List workshopPng(int width, int height) => Uint8List.fromList(
  image.encodePng(image.Image(width: width, height: height)),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  Map<String, Object?> seamManifest([
    Map<String, Object?> overrides = const {},
  ]) => {'schema': 1, 'id': 'seams', 'name': 'Seams', ...overrides};
  

  

  

  

  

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

  

  

  

  
}
