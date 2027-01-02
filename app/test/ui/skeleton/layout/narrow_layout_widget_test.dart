import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/l10n/locale_provider.dart';
import 'package:oasx/ui/skeleton/layout/narrow.dart';
import 'package:oasx/ui/themes/theme.dart';

import '../../../store/support/storage_test_support.dart';

void main() {
  testWidgets('窄屏正文延伸到液态玻璃底栏下，底栏使用库默认玻璃参数', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...storageOverrides(),
          l10nReadyProvider.overrideWith((ref) async {}),
        ],
        child: LiquidGlassScope(
          child: MaterialApp(
            theme: buildLightTheme(),
            home: const NarrowLayout(
              mainArea: SizedBox.expand(key: ValueKey('main-area')),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.extendBody, isTrue);

    final barRect = tester.getRect(
      find.byKey(const ValueKey('narrow-navigation')),
    );
    final mainRect = tester.getRect(find.byKey(const ValueKey('main-area')));
    expect(mainRect.bottom, greaterThan(barRect.top));

    final tabBar = tester.widget<GlassTabBar>(find.byType(GlassTabBar));
    expect(tabBar.settings, isNull);
  });
}
