import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/common/component/list_page_row.dart';
import 'package:oasx/ui/common/component/option_hover.dart';
import 'package:oasx/ui/settings/settings_widgets.dart';
import 'package:oasx/ui/themes/theme.dart';

Widget _host(Widget child) => MaterialApp(
  theme: buildLightTheme(),
  home: Scaffold(
    body: SingleChildScrollView(
      child: Center(child: SizedBox(width: 320, child: child)),
    ),
  ),
);

Future<TestGesture> _mouse(WidgetTester tester) async {
  final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await gesture.addPointer(location: Offset.zero);
  addTearDown(gesture.removePointer);
  await tester.pump();
  return gesture;
}

Finder _optionAt(int index) => find.byType(OptionHoverSurface).at(index);

Finder _overlayOf(Finder option) =>
    find.descendant(of: option, matching: find.byType(AnimatedOpacity));

List<double> _opacities(WidgetTester tester) {
  final count = find.byType(OptionHoverSurface).evaluate().length;
  return [
    for (var index = 0; index < count; index++)
      tester.widget<AnimatedOpacity>(_overlayOf(_optionAt(index))).opacity,
  ];
}

void _expectOnlyOption(WidgetTester tester, int active) {
  final opacities = _opacities(tester);
  for (var index = 0; index < opacities.length; index++) {
    expect(opacities[index], index == active ? 1 : 0, reason: 'option $index');
  }
}

void _expectNoOption(WidgetTester tester) {
  expect(_opacities(tester), everyElement(0));
}

void main() {
  testWidgets('settings group highlights only the hovered option', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SettingsSection(
          title: '提醒',
          children: [
            SettingsTile(title: '提醒一', onTap: _noop),
            SettingsTile(title: '提醒二', onTap: _noop),
            SettingsTile(title: '提醒三', onTap: _noop),
            SettingsTile(title: '提醒四', onTap: _noop),
          ],
        ),
      ),
    );

    final card = tester.getRect(find.byType(GlassSurface));
    final options = find.byType(OptionHoverSurface);
    expect(options, findsNWidgets(4));
    _expectNoOption(tester);

    final gesture = await _mouse(tester);
    await gesture.moveTo(tester.getCenter(find.text('提醒一')));
    await tester.pumpAndSettle();
    _expectOnlyOption(tester, 0);

    final first = _optionAt(0);
    final firstRect = tester.getRect(first);
    final overlay = _overlayOf(first);
    expect(tester.getRect(overlay), firstRect);
    expect(firstRect.top, card.top);
    expect(firstRect.width, card.width);
    expect(firstRect.height, 57);
    expect(firstRect.height, lessThan(card.height));
    expect(
      tester
          .widget<ColoredBox>(
            find.descendant(of: overlay, matching: find.byType(ColoredBox)),
          )
          .color,
      Theme.of(tester.element(first)).hoverColor,
    );

    await gesture.moveTo(tester.getCenter(find.text('提醒三')));
    await tester.pumpAndSettle();
    _expectOnlyOption(tester, 2);
    expect(
      tester.getRect(_optionAt(2)),
      tester.getRect(_overlayOf(_optionAt(2))),
    );
    expect(tester.getRect(_optionAt(2)).height, 54);

    await gesture.moveTo(tester.getCenter(find.text('提醒四')));
    await tester.pumpAndSettle();
    _expectOnlyOption(tester, 3);
    final last = tester.getRect(_optionAt(3));
    expect(last.bottom, card.bottom);
    expect(last.height, 57);

    final rowInks = tester.widgetList<InkWell>(
      find.descendant(
        of: find.byType(GlassSurface),
        matching: find.byType(InkWell),
      ),
    );
    expect(rowInks, isNotEmpty);
    expect(
      rowInks.every((ink) => ink.hoverColor == Colors.transparent),
      isTrue,
    );

    await gesture.moveTo(const Offset(1, 1));
    await tester.pumpAndSettle();
    _expectNoOption(tester);
  });

  testWidgets('list page card highlights only the hovered option', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const ListPageCard(
          children: [
            ListPageRow(title: '列表一', onTap: _noop),
            ListPageRow(title: '列表二', onTap: _noop),
          ],
        ),
      ),
    );

    final card = tester.getRect(find.byType(GlassSurface));
    expect(find.byType(OptionHoverSurface), findsNWidgets(2));
    final gesture = await _mouse(tester);
    await gesture.moveTo(tester.getCenter(find.text('列表一')));
    await tester.pumpAndSettle();
    _expectOnlyOption(tester, 0);
    expect(tester.getRect(_optionAt(0)).height, 56);
    expect(tester.getRect(_optionAt(0)).height, lessThan(card.height));
    expect(tester.getRect(_optionAt(0)).width, card.width);

    expect(
      tester.getRect(_optionAt(0)).bottom,
      tester.getRect(_optionAt(1)).top,
    );
    await gesture.moveTo(tester.getCenter(find.text('列表二')));
    await tester.pumpAndSettle();
    _expectOnlyOption(tester, 1);
    expect(tester.getRect(_optionAt(1)).bottom, card.bottom);
  });

  testWidgets('standalone rows keep their own hover feedback', (tester) async {
    await tester.pumpWidget(
      _host(const SettingsTile(title: '单独设置行', onTap: _noop)),
    );
    expect(tester.widget<InkWell>(find.byType(InkWell)).hoverColor, isNull);

    await tester.pumpWidget(
      _host(const ListPageRow(title: '单独列表行', onTap: _noop)),
    );
    expect(tester.widget<InkWell>(find.byType(InkWell)).hoverColor, isNull);
  });
}

void _noop() {}
