import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/themes/submenu_icon_style.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/common/task_icons.dart';
import 'package:oasx/ui/submenu/component_submenu_view.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:oasx/ui/themes/app_theme.dart';
import 'package:oasx/ui/themes/interaction/pressable.dart';
import 'package:oasx/ui/themes/motion.dart';
import 'package:oasx/ui/themes/semantic_colors.dart';

Finder _card(String style, String scenario) => find.byKey(ValueKey('submenu-sample-$style-$scenario'));

Finder _rowIn(Finder card, String id) => find.descendant(of: card, matching: find.byKey(ValueKey('submenu-row-$id')));

TextStyle? _labelStyle(WidgetTester tester, Finder row) {final text = tester.widget<Text>(find.descendant(of: row, matching: find.byType(Text)).first); return text.style;}

Finder _tailTextIn(Finder row) => find.descendant(of: row, matching: find.byType(Text)).last;

Future<void> _pumpShowcase(WidgetTester tester) async {tester.view.devicePixelRatio = 1; tester.view.physicalSize = const Size(1400, 900); addTearDown(tester.view.resetPhysicalSize); addTearDown(tester.view.resetDevicePixelRatio); await tester.pumpWidget(MaterialApp(theme: buildLightTheme(), home: const Scaffold(body: ComponentSubmenuView()))); await tester.pumpAndSettle();}

void main() {
  test('submenu showcase route metadata', () {final meta = ComponentSubmenuView.routeMeta[MainDestination.metaKey] as MainDestination; expect(ComponentSubmenuView.path, 'componentsubmenuview'); expect(meta.primaryMenuId, 'home'); expect(meta.id, 'component_submenu'); expect(meta.label, 'menuComponentSubmenu'); expect(meta.title, 'componentSubmenuTitle');});
}
