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

const _home = TreeNodeData(
  id: 'home',
  label: '主页',
  path: '/homeview',
  icon: AppIcons.home,
);

const _tools = TreeNodeData(
  id: 'tools',
  label: '工具',
  path: '/toolview',
  icon: AppIcons.tool,
);

const _branch = TreeNodeData(
  id: 'components',
  label: '组件',
  icon: AppIcons.panel,
  children: [
    TreeNodeData(
      id: 'basics',
      label: '基础组件',
      path: '/componentbasicsview',
      icon: AppIcons.plugin,
    ),
  ],
);

Future<void> _pumpTree(
  WidgetTester tester, {
  required List<TreeNodeData> nodes,
  String? selectedId,
  Set<String> expandedIds = const {},
  SubmenuIconStyle iconStyle = SubmenuIconStyle.semiBold,
  bool showLeafDisclosure = false,
  bool disableAnimations = false,
  double width = 360,
  double height = 400,
  ValueChanged<TreeNodeData>? onLeafTap,
  ValueChanged<TreeNodeData>? onBranchTap,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: buildLightTheme(fluid: true),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(disableAnimations: disableAnimations),
          child: Scaffold(
            body: SizedBox(
              width: width,
              height: height,
              child: TreeView(
                nodes: nodes,
                selectedId: selectedId,
                expandedIds: expandedIds,
                iconStyle: iconStyle,
                showLeafDisclosure: showLeafDisclosure,
                onLeafTap: onLeafTap ?? (_) {},
                onBranchTap: onBranchTap ?? (_) {},
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _row(String id) => find.byKey(ValueKey('submenu-row-$id'));

String _labelText(WidgetTester tester, Finder row) {
  final text = tester.widget<Text>(
    find.descendant(of: row, matching: find.byType(Text)).first,
  );
  return text.data!;
}

TextStyle? _labelStyle(WidgetTester tester, Finder row) {
  final text = tester.widget<Text>(
    find.descendant(of: row, matching: find.byType(Text)).first,
  );
  return text.style;
}

void main() {
  testWidgets(
    'disabled rows use the theme disabled foreground and stay clickable',
    (tester) async {
      final events = <String>[];
      await _pumpTree(
        tester,
        nodes: const [
          TreeNodeData(
            id: 'disabled',
            label: '停用',
            path: '/disabled',
            icon: AppIcons.home,
            disabled: true,
          ),
        ],
        selectedId: 'disabled',
        onLeafTap: (node) => events.add('leaf:${node.id}'),
      );
      final row = _row('disabled');
      final disabledColor = OasxColors.of(tester.element(find.byType(TreeView)))
          .textDisabled;
      expect(_labelStyle(tester, row)?.color, disabledColor);
      expect(_labelStyle(tester, row)?.fontWeight, FontWeight.w700);
      final iconElement = tester.element(
        find.descendant(
          of: row,
          matching: find.byIcon(
            AppIcons.resolve(AppIcons.home, SubmenuIconStyle.semiBold),
          ),
        ),
      );
      expect(IconTheme.of(iconElement).color, disabledColor);
      await tester.tap(row);
      await tester.pump();
      expect(events, ['leaf:disabled']);
    },
  );

  testWidgets('press feedback uses theme Pressable without local scale', (
    tester,
  ) async {
    await _pumpTree(
      tester,
      nodes: const [_home, _branch],
      selectedId: 'home',
      showLeafDisclosure: true,
    );
    final row = _row('home');
    final rowPressable = find.ancestor(
      of: row,
      matching: find.byType(Pressable),
    );
    final rowScale = find.descendant(
      of: rowPressable,
      matching: find.byType(ScaleTransition),
    );
    expect(tester.widget<Pressable>(rowPressable).scale, AppMotion.pressScale);
    expect(tester.widget<Pressable>(rowPressable).onTap, isNull);
    final branchRow = _row('components');
    expect(
      find.descendant(of: branchRow, matching: find.byType(Pressable)),
      findsNothing,
    );
    expect(
      find.descendant(of: row, matching: find.byType(IconButton)),
      findsNothing,
    );
    expect(tester.widget<TextButton>(row).style?.overlayColor, isNotNull);
    expect(tester.widget<TextButton>(row).style?.splashFactory, isNull);
    final rowGesture = await tester.startGesture(tester.getCenter(row));
    await tester.pump(AppMotion.press + const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ScaleTransition>(rowScale).scale.value,
      closeTo(AppMotion.pressScale, 0.002),
    );
    await rowGesture.up();
    await tester.pumpAndSettle();
    expect(
      tester.widget<ScaleTransition>(rowScale).scale.value,
      closeTo(1, 0.002),
    );
    final branchPressable = find.ancestor(
      of: branchRow,
      matching: find.byType(Pressable),
    );
    final branchScale = find.descendant(
      of: branchPressable,
      matching: find.byType(ScaleTransition),
    );
    final indicator = find.byKey(
      const ValueKey('submenu-indicator-components'),
    );
    final indicatorGesture = await tester.startGesture(
      tester.getCenter(indicator),
    );
    await tester.pump(AppMotion.press + const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ScaleTransition>(branchScale).scale.value,
      closeTo(AppMotion.pressScale, 0.002),
    );
    await indicatorGesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('scrolling cancels the row press', (tester) async {
    final events = <String>[];
    await _pumpTree(
      tester,
      nodes: [
        _home,
        for (var i = 0; i < 20; i++)
          TreeNodeData(
            id: 'leaf-$i',
            label: '叶子 $i',
            path: '/leaf-$i',
            icon: AppIcons.home,
          ),
      ],
      selectedId: 'home',
      height: 200,
      onLeafTap: (node) => events.add('leaf:${node.id}'),
    );
    final row = _row('home');
    final rowPressable = find.ancestor(
      of: row,
      matching: find.byType(Pressable),
    );
    final rowScale = find.descendant(
      of: rowPressable,
      matching: find.byType(ScaleTransition),
    );
    final gesture = await tester.startGesture(tester.getCenter(row));
    await tester.pump(AppMotion.press + const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ScaleTransition>(rowScale).scale.value,
      closeTo(AppMotion.pressScale, 0.002),
    );
    await gesture.moveBy(const Offset(0, 100));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ScaleTransition>(rowScale).scale.value,
      closeTo(1, 0.002),
    );
    await gesture.up();
    await tester.pumpAndSettle();
    expect(events, isEmpty);
  });

  testWidgets('reduced motion keeps the row at its resting scale', (
    tester,
  ) async {
    await _pumpTree(
      tester,
      nodes: const [_home],
      selectedId: 'home',
      disableAnimations: true,
    );
    final row = _row('home');
    final rowPressable = find.ancestor(
      of: row,
      matching: find.byType(Pressable),
    );
    final rowScale = find.descendant(
      of: rowPressable,
      matching: find.byType(ScaleTransition),
    );
    final gesture = await tester.startGesture(tester.getCenter(row));
    await tester.pump(AppMotion.press + const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(tester.widget<ScaleTransition>(rowScale).scale.value, 1);
    await gesture.up();
    await tester.pumpAndSettle();
  });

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

  testWidgets('native style uses the game scroll asset for branch nodes', (
    tester,
  ) async {
    await _pumpTree(
      tester,
      nodes: const [_branch],
      iconStyle: SubmenuIconStyle.native,
    );
    final branchRow = _row('components');
    final branchImage = find.descendant(
      of: branchRow,
      matching: find.byType(Image),
    );
    expect(branchImage, findsOneWidget);
    expect(
      (tester.widget<Image>(branchImage).image as AssetImage).assetName,
      'assets/icons/submenu/native/Group.png',
    );
    expect(
      find.descendant(
        of: branchRow,
        matching: find.byIcon(
          AppIcons.resolve(AppIcons.folder, SubmenuIconStyle.semiBold),
        ),
      ),
      findsNothing,
    );
  });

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
