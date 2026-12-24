import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/common/component/list_page_row.dart';
import 'package:oasx/ui/common/component/overview_card.dart';
import 'package:oasx/ui/common/component/tile_grid.dart';
import 'package:oasx/ui/common/surfaces/theme_surface.dart';
import 'package:oasx/ui/settings/settings_widgets.dart';
import 'package:oasx/ui/themes/theme.dart';

Widget _host(Widget child, {ThemeData? theme}) => MaterialApp(
  theme: theme ?? buildLightTheme(),
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

BorderRadiusGeometry _cardRadius(WidgetTester tester) {
  final shapes = tester
      .widgetList<DecoratedBox>(
        find.descendant(
          of: find.byType(GlassSurface),
          matching: find.byType(DecoratedBox),
        ),
      )
      .map((box) => box.decoration)
      .whereType<ShapeDecoration>()
      .map((decoration) => decoration.shape)
      .whereType<RoundedSuperellipseBorder>();
  expect(shapes, isNotEmpty);
  return shapes.first.borderRadius;
}

Iterable<BorderRadiusGeometry> _innerCardRadii(WidgetTester tester) => tester
    .widgetList<Material>(
      find.descendant(
        of: find.byType(GlassSurface),
        matching: find.byType(Material),
      ),
    )
    .map((material) => material.shape)
    .whereType<RoundedSuperellipseBorder>()
    .map((shape) => shape.borderRadius);

void main() {
  testWidgets('glass card defaults to 12', (tester) async {
    await tester.pumpWidget(
      _host(const GlassSurface(child: SizedBox(width: 40, height: 40))),
    );
    expect(_cardRadius(tester), AppShape.radiusCard);
  });

  testWidgets('glass sheet tier follows the theme card radius', (tester) async {
    await tester.pumpWidget(
      _host(
        const GlassSurface(
          tier: GlassTier.sheet,
          child: SizedBox(width: 40, height: 40),
        ),
      ),
    );
    expect(_cardRadius(tester), AppShape.radiusCard);

    await tester.pumpWidget(
      _host(
        const GlassSurface(
          tier: GlassTier.sheet,
          child: SizedBox(width: 40, height: 40),
        ),
        theme: buildLightTheme(
          themePack: const ThemePack(
            id: 'sheet-radius-18',
            name: 'Sheet radius 18',
            shapes: ThemeShapeSpec(cardRadius: 18),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(_cardRadius(tester), const BorderRadius.all(Radius.circular(18)));
  });

  testWidgets('settings group card uses 12', (tester) async {
    await tester.pumpWidget(
      _host(const SettingsSection(children: [SettingsTile(title: '示例')])),
    );
    expect(_cardRadius(tester), AppShape.radiusCard);
  });

  testWidgets('new component cards use 12', (tester) async {
    await tester.pumpWidget(
      _host(const ListPageCard(children: [ListPageRow(title: '示例')])),
    );
    expect(_cardRadius(tester), AppShape.radiusCard);

    await tester.pumpWidget(
      _host(
        const OverviewCard(
          leading: SizedBox(width: 52, height: 52),
          title: Text('示例'),
        ),
      ),
    );
    expect(_cardRadius(tester), AppShape.radiusCard);

    await tester.pumpWidget(
      _host(
        const TileGrid(
          children: [FeatureCard(icon: Icons.home, title: '示例')],
        ),
      ),
    );
    expect(_cardRadius(tester), AppShape.radiusCard);
  });

  testWidgets('new cards follow the theme card radius', (tester) async {
    final theme = buildLightTheme(
      themePack: const ThemePack(
        id: 'card-radius-18',
        name: 'Card radius 18',
        shapes: ThemeShapeSpec(cardRadius: 18),
      ),
    );
    const expected = BorderRadius.all(Radius.circular(18));

    await tester.pumpWidget(
      _host(
        const GlassSurface(child: SizedBox(width: 40, height: 40)),
        theme: theme,
      ),
    );
    expect(_cardRadius(tester), expected);

    await tester.pumpWidget(
      _host(
        const ListPageCard(children: [ListPageRow(title: '示例')]),
        theme: theme,
      ),
    );
    expect(_cardRadius(tester), expected);
    expect(_innerCardRadii(tester), isNotEmpty);
    expect(_innerCardRadii(tester), everyElement(expected));

    await tester.pumpWidget(
      _host(
        const SettingsSection(children: [SettingsTile(title: '示例')]),
        theme: theme,
      ),
    );
    expect(_cardRadius(tester), expected);
    expect(_innerCardRadii(tester), isNotEmpty);
    expect(_innerCardRadii(tester), everyElement(expected));

    await tester.pumpWidget(
      _host(
        const ThemeSurface(child: SizedBox(width: 40, height: 40)),
        theme: theme,
      ),
    );
    expect(_cardRadius(tester), expected);
  });
}
