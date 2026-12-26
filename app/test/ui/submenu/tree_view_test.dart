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
    'rows fill the whole width and keep the leaf indicator inside the row',
    (tester) async {
      await _pumpTree(
        tester,
        nodes: const [_home, _tools, _branch],
        selectedId: 'home',
        expandedIds: const {'components'},
        showLeafDisclosure: true,
      );

      final homeRow = _row('home');
      final toolsRow = _row('tools');
      final branchRow = _row('components');
      for (final row in [homeRow, toolsRow, branchRow]) {
        expect(tester.getSize(row).height, 32);
        expect(tester.getSize(row).width, 360);
      }
      expect(
        find.byKey(const ValueKey('submenu-toggle-components')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('submenu-enter-home')), findsNothing);
      expect(
        find.descendant(of: homeRow, matching: find.byType(IconButton)),
        findsNothing,
      );
      expect(
        find.descendant(of: branchRow, matching: find.byType(IconButton)),
        findsNothing,
      );

      expect(
        find.descendant(
          of: homeRow,
          matching: find.byIcon(
            AppIcons.resolve(AppIcons.home, SubmenuIconStyle.semiBold),
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: branchRow,
          matching: find.byIcon(
            AppIcons.resolve(AppIcons.folder, SubmenuIconStyle.semiBold),
          ),
        ),
        findsOneWidget,
      );
      final branchIndicator = find.byKey(
        const ValueKey('submenu-indicator-components'),
      );
      expect(
        find.descendant(of: branchRow, matching: branchIndicator),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: branchRow,
          matching: find.byIcon(AppIcons.disclosure),
        ),
        findsNothing,
      );
      expect(tester.widget<RotatedBox>(branchIndicator).quarterTurns, 2);
      expect(
        find.descendant(
          of: homeRow,
          matching: find.byIcon(AppIcons.disclosure),
        ),
        findsOneWidget,
      );

      final content = tester.widget<Padding>(
        find.byKey(const ValueKey('submenu-content-basics')),
      );
      expect(content.padding, const EdgeInsets.only(left: 20, right: 4));

      expect(_labelText(tester, homeRow), '主页');
      expect(_labelStyle(tester, homeRow)?.fontSize, 14);
      expect(_labelStyle(tester, homeRow)?.fontWeight, FontWeight.w700);
      expect(
        tester
            .widget<Icon>(
              find.descendant(
                of: homeRow,
                matching: find.byIcon(AppIcons.disclosure),
              ),
            )
            .size,
        14,
      );
      expect(_labelStyle(tester, toolsRow)?.fontSize, 14);
      expect(_labelStyle(tester, toolsRow)?.fontWeight, FontWeight.w400);
      expect(
        _labelStyle(tester, homeRow)?.color,
        isNot(_labelStyle(tester, toolsRow)?.color),
      );

      final selectedSemantics = tester
          .widgetList<Semantics>(
            find.ancestor(of: homeRow, matching: find.byType(Semantics)),
          )
          .where((widget) => widget.properties.selected == true);
      expect(selectedSemantics, hasLength(1));
      final expandedSemantics = tester
          .widgetList<Semantics>(
            find.ancestor(of: branchRow, matching: find.byType(Semantics)),
          )
          .where((widget) => widget.properties.expanded == true);
      expect(expandedSemantics, hasLength(1));

      final homeButton = tester.widget<TextButton>(homeRow);
      expect(homeButton.style?.backgroundColor, isNull);
      expect(homeButton.style?.overlayColor, isNotNull);
      expect(
        homeButton.style?.foregroundColor?.resolve({}),
        _labelStyle(tester, homeRow)?.color,
      );
      expect(homeButton.style?.splashFactory, isNull);
      final leftIcon = tester.widget<Icon>(
        find.descendant(
          of: homeRow,
          matching: find.byIcon(
            AppIcons.resolve(AppIcons.home, SubmenuIconStyle.semiBold),
          ),
        ),
      );
      expect(leftIcon.color, isNull);
    },
  );

  testWidgets('leaf disclosure uses the disabled semantic color', (
    tester,
  ) async {
    await _pumpTree(tester, nodes: const [_home], showLeafDisclosure: true);

    final indicator = find.byKey(const ValueKey('submenu-indicator-home'));
    final icon = tester.widget<Icon>(indicator);
    final expected = OasxColors.of(tester.element(_row('home'))).textDisabled;
    expect(icon.color, expected);
  });

  testWidgets('branch uses one indicator glyph in both states', (tester) async {
    await _pumpTree(tester, nodes: const [_branch]);
    final collapsed = tester.widget<RotatedBox>(
      find.byKey(const ValueKey('submenu-indicator-components')),
    );
    expect(collapsed.quarterTurns, 0);
    expect(tester.widget<Icon>(find.byIcon(AppIcons.expand)).size, 14);
    expect(find.byIcon(AppIcons.disclosure), findsNothing);

    await _pumpTree(
      tester,
      nodes: const [_branch],
      expandedIds: const {'components'},
    );
    final expanded = tester.widget<RotatedBox>(
      find.byKey(const ValueKey('submenu-indicator-components')),
    );
    expect(expanded.quarterTurns, 2);
    expect(tester.widget<Icon>(find.byIcon(AppIcons.expand)).size, 14);
    expect(find.byIcon(AppIcons.expand), findsOneWidget);
    expect(find.byIcon(AppIcons.disclosure), findsNothing);
  });

  testWidgets('hiding submenu icons releases icon slot and gap', (
    tester,
  ) async {
    await _pumpTree(
      tester,
      nodes: const [_home],
      iconStyle: SubmenuIconStyle.none,
    );
    final row = _row('home');
    expect(
      find.descendant(of: row, matching: find.byIcon(AppIcons.home)),
      findsNothing,
    );
    final content = tester.widget<Padding>(
      find.byKey(const ValueKey('submenu-content-home')),
    );
    expect(content.padding, const EdgeInsets.only(left: 8, right: 4));
  });

  testWidgets('the whole branch and leaf rows receive the click', (
    tester,
  ) async {
    final events = <String>[];
    await _pumpTree(
      tester,
      nodes: const [_home, _branch],
      showLeafDisclosure: true,
      onLeafTap: (node) => events.add('leaf:${node.id}'),
      onBranchTap: (node) => events.add('branch:${node.id}'),
    );

    await tester.tap(_row('components'));
    await tester.pump();
    expect(events, ['branch:components']);

    events.clear();
    await tester.tap(
      find.byKey(const ValueKey('submenu-indicator-components')),
    );
    await tester.pump();
    expect(events, ['branch:components']);

    events.clear();
    await tester.tap(_row('home'));
    await tester.pump();
    expect(events, ['leaf:home']);

    events.clear();
    await tester.tap(find.byKey(const ValueKey('submenu-indicator-home')));
    await tester.pump();
    expect(events, ['leaf:home']);
  });

  testWidgets('wide and medium leaf rows omit the narrow leaf indicator', (
    tester,
  ) async {
    await _pumpTree(tester, nodes: const [_home, _branch]);

    expect(find.byKey(const ValueKey('submenu-indicator-home')), findsNothing);
    expect(
      find.byKey(const ValueKey('submenu-indicator-components')),
      findsOneWidget,
    );
    expect(find.byIcon(AppIcons.disclosure), findsNothing);
  });

  testWidgets(
    'tail text is right-aligned, uses 12/400, and leaves no placeholder',
    (tester) async {
      late StateSetter setTitle;
      String? tail = '初始尾部';
      const width = 360.0;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildLightTheme(),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                setTitle = setState;
                return SizedBox(
                  width: width,
                  height: 400,
                  child: TreeView(
                    nodes: [
                      TreeNodeData(
                        id: 'tail',
                        label: '主页',
                        path: '/homeview',
                        icon: AppIcons.home,
                        tail: tail,
                      ),
                    ],
                    selectedId: null,
                    expandedIds: const {},
                    iconStyle: SubmenuIconStyle.semiBold,
                    onLeafTap: (_) {},
                    onBranchTap: (_) {},
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final contentRect = tester.getRect(
        find.byKey(const ValueKey('submenu-content-tail')),
      );
      final labelFinder = find.byKey(const ValueKey('submenu-label-tail'));
      final tailFinder = find.byKey(const ValueKey('submenu-tail-tail'));
      final label = tester.widget<Text>(labelFinder);
      final tailText = tester.widget<Text>(tailFinder);
      expect(label.data, '主页');
      expect(label.maxLines, 1);
      expect(label.style?.fontSize, 14);
      expect(tailText.data, '初始尾部');
      expect(tailText.maxLines, 1);
      expect(tailText.overflow, TextOverflow.ellipsis);
      expect(tailText.softWrap, isFalse);
      expect(tailText.textAlign, TextAlign.right);
      expect(tailText.style?.fontSize, 12);
      expect(tailText.style?.fontWeight, FontWeight.w400);
      expect(tailText.style?.color, isNotNull);
      expect(label.style?.color, isNotNull);
      expect(
        tailText.style!.color!.a,
        closeTo(label.style!.color!.a * 0.6, 0.001),
      );
      expect(
        tester.getRect(tailFinder).right,
        closeTo(contentRect.right - 4, 0.1),
      );

      setTitle(() => tail = '更新后的尾部');
      await tester.pump();
      expect(tester.widget<Text>(tailFinder).data, '更新后的尾部');

      setTitle(() => tail = null);
      await tester.pump();
      expect(tailFinder, findsNothing);
      final textWithoutTail = tester.widget<Text>(labelFinder);
      expect(textWithoutTail.data, '主页');
      expect(textWithoutTail.maxLines, 1);
    },
  );

  testWidgets('branch tail stays before the branch indicator', (tester) async {
    await _pumpTree(
      tester,
      nodes: const [
        TreeNodeData(
          id: 'branch_tail',
          label: '组件',
          icon: AppIcons.panel,
          tail: '分支尾部',
          children: [
            TreeNodeData(
              id: 'basics',
              label: '基础组件',
              path: '/componentbasicsview',
              icon: AppIcons.plugin,
            ),
          ],
        ),
      ],
    );

    final label = tester.widget<Text>(
      find.byKey(const ValueKey('submenu-label-branch_tail')),
    );
    final tail = tester.widget<Text>(
      find.byKey(const ValueKey('submenu-tail-branch_tail')),
    );
    expect(label.data, '组件');
    expect(tail.data, '分支尾部');
    final indicatorFinder = find.byKey(
      const ValueKey('submenu-indicator-branch_tail'),
    );
    expect(indicatorFinder, findsOneWidget);
    expect(
      tester
          .getRect(find.byKey(const ValueKey('submenu-tail-branch_tail')))
          .right,
      closeTo(tester.getRect(indicatorFinder).left - 4, 0.1),
    );
  });

  testWidgets('long labels keep their readable width before the tail', (
    tester,
  ) async {
    await _pumpTree(
      tester,
      nodes: const [
        TreeNodeData(
          id: 'long',
          label: '较长标签用于验证',
          path: '/long',
          icon: AppIcons.home,
          tail: '这是一段很长很长、应该先被截断的尾部信息',
        ),
      ],
    );

    final labelFinder = find.byKey(const ValueKey('submenu-label-long'));
    final tailFinder = find.byKey(const ValueKey('submenu-tail-long'));
    final labelText = tester.widget<Text>(labelFinder);
    final tailText = tester.widget<Text>(tailFinder);
    final labelParagraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: labelFinder, matching: find.byType(RichText)),
    );
    final tailParagraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: tailFinder, matching: find.byType(RichText)),
    );
    expect(labelText.data, '较长标签用于验证');
    expect(labelText.maxLines, 1);
    expect(labelParagraph.didExceedMaxLines, isFalse);
    expect(tailText.data, '这是一段很长很长、应该先被截断的尾部信息');
    expect(tailText.maxLines, 1);
    expect(tailParagraph.didExceedMaxLines, isTrue);
    expect(
      tester.getRect(tailFinder).left,
      closeTo(tester.getRect(labelFinder).right + 8, 0.1),
    );
    expect(
      tester.getRect(tailFinder).right,
      closeTo(
        tester
                .getRect(find.byKey(const ValueKey('submenu-content-long')))
                .right -
            4,
        0.1,
      ),
    );
  });

  testWidgets('an overflowing label hides the tail', (tester) async {
    await _pumpTree(
      tester,
      width: 200,
      nodes: const [
        TreeNodeData(
          id: 'overflow_label',
          label: '这是一个非常非常长的标签，用来确认尾部不会挤压标签的阅读宽度',
          path: '/long',
          icon: AppIcons.home,
          tail: '尾部',
        ),
      ],
    );

    final labelFinder = find.byKey(
      const ValueKey('submenu-label-overflow_label'),
    );
    expect(labelFinder, findsOneWidget);
    expect(
      find.byKey(const ValueKey('submenu-tail-overflow_label')),
      findsNothing,
    );
    final labelText = tester.widget<Text>(labelFinder);
    expect(labelText.maxLines, 1);
    expect(labelText.overflow, TextOverflow.ellipsis);
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: labelFinder, matching: find.byType(RichText)),
    );
    expect(paragraph.didExceedMaxLines, isTrue);
  });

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
