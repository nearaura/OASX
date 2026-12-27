import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/themes/submenu_icon_style.dart';
import 'package:oasx/ui/submenu/tree_node.dart';
import 'package:oasx/ui/submenu/tree_view.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:oasx/ui/themes/app_theme.dart';
import 'package:oasx/ui/themes/interaction/pressable.dart';
import 'package:oasx/ui/themes/motion.dart';
import 'package:oasx/ui/themes/oasx_glyphs.dart';
import 'package:oasx/ui/themes/semantic_colors.dart';

const _home = TreeNodeData(id: 'home', label: '主页', path: '/homeview', icon: AppIcons.home);

const _branch = TreeNodeData(id: 'components', label: '组件', icon: AppIcons.panel, children: [TreeNodeData(id: 'basics', label: '基础组件', path: '/componentbasicsview', icon: AppIcons.plugin)]);

Future<void> _pumpTree(WidgetTester tester, {required List<TreeNodeData> nodes, String? selectedId, Set<String> expandedIds = const {}, SubmenuIconStyle iconStyle = SubmenuIconStyle.semiBold, bool showLeafDisclosure = false, bool disableAnimations = false, double width = 360, double height = 400, ValueChanged<TreeNodeData>? onLeafTap, ValueChanged<TreeNodeData>? onBranchTap}) async {await tester.pumpWidget(MaterialApp(theme: buildLightTheme(fluid: true), home: Builder(builder: (context) => MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: disableAnimations), child: Scaffold(body: SizedBox(width: width, height: height, child: TreeView(nodes: nodes, selectedId: selectedId, expandedIds: expandedIds, iconStyle: iconStyle, showLeafDisclosure: showLeafDisclosure, onLeafTap: onLeafTap ?? (_) {}, onBranchTap: onBranchTap ?? (_) {}))))))); await tester.pumpAndSettle();}

Finder _row(String id) => find.byKey(ValueKey('submenu-row-$id'));

TextStyle? _labelStyle(WidgetTester tester, Finder row) {final text = tester.widget<Text>(find.descendant(of: row, matching: find.byType(Text)).first); return text.style;}

void main() {
  test('SubmenuIconStyle resolves submenu roles without changing role constants', () {expect(AppIcons.home, OasxGlyphs.house); expect(AppIcons.resolve(AppIcons.home, SubmenuIconStyle.outline), OasxGlyphs.house); expect(AppIcons.resolve(AppIcons.home, SubmenuIconStyle.semiBold), OasxGlyphs.houseSemiBold); expect(AppIcons.resolve(AppIcons.home, SubmenuIconStyle.filled), OasxGlyphs.houseFill); expect(AppIcons.regenerate, OasxGlyphs.arrowClockwise); expect(AppIcons.resolve(AppIcons.back, SubmenuIconStyle.filled), AppIcons.back);});
  test('native group scroll asset exists in the bundle directory', () {expect(File('assets/icons/submenu/native/Group.png').existsSync(), isTrue);});
  test('native icon assets are at most 100x100', () {final files = Directory('assets/icons/submenu/native').listSync().whereType<File>().where((file) => file.path.toLowerCase().endsWith('.png')); expect(files, isNotEmpty); for (final file in files) {final bytes = file.readAsBytesSync(); expect(bytes.length, greaterThanOrEqualTo(24), reason: '${file.path} is too short to be a PNG'); expect(bytes.sublist(1, 4), [0x50, 0x4E, 0x47], reason: file.path); final data = ByteData.sublistView(bytes); final width = data.getUint32(16); final height = data.getUint32(20); expect(width, lessThanOrEqualTo(100), reason: '${file.path} width=$width'); expect(height, lessThanOrEqualTo(100), reason: '${file.path} height=$height');}});
}
