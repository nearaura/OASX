import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/l10n/locale_provider.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';
import 'package:oasx/ui/common/surfaces/theme_surface.dart';
import 'package:oasx/ui/skeleton/layout/medium.dart';
import 'package:oasx/ui/themes/theme.dart';

import '../../../store/support/storage_test_support.dart';

void main() {
  testWidgets('中屏抽屉二级菜单卡片贴住抽屉底部', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...storageOverrides(),
          l10nReadyProvider.overrideWith((ref) async {}),
        ],
        child: LiquidGlassScope(
          child: MaterialApp(
            theme: buildLightTheme(),
            home: const MediumLayout(
              mainArea: SizedBox.expand(key: ValueKey('main-area')),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await tester.pumpAndSettle();

    final surfaceRect = tester.getRect(find.byType(ThemeSurface));
    final safeAreaRect = tester.getRect(
      find
          .descendant(
            of: find.byType(LiquidSurface),
            matching: find.byType(SafeArea),
          )
          .first,
    );
    expect(surfaceRect.bottom, safeAreaRect.bottom);
  });

  testWidgets('中屏抽屉二级菜单卡片使用子菜单材质', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...storageOverrides(),
          l10nReadyProvider.overrideWith((ref) async {}),
        ],
        child: LiquidGlassScope(
          child: MaterialApp(
            theme: buildLightTheme(),
            home: const MediumLayout(
              mainArea: SizedBox.expand(key: ValueKey('main-area')),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await tester.pumpAndSettle();

    final surface = tester.widget<ThemeSurface>(find.byType(ThemeSurface));
    expect(surface.tier, GlassTier.submenu);
  });
}
