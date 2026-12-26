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

Finder _card(String style, String scenario) =>
    find.byKey(ValueKey('submenu-sample-$style-$scenario'));

Finder _rowIn(Finder card, String id) => find.descendant(
  of: card,
  matching: find.byKey(ValueKey('submenu-row-$id')),
);

TextStyle? _labelStyle(WidgetTester tester, Finder row) {
  final text = tester.widget<Text>(
    find.descendant(of: row, matching: find.byType(Text)).first,
  );
  return text.style;
}

Finder _tailTextIn(Finder row) =>
    find.descendant(of: row, matching: find.byType(Text)).last;

Future<void> _pumpShowcase(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1400, 900);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildLightTheme(),
      home: const Scaffold(body: ComponentSubmenuView()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('showcase shows three style rows with five scenarios each', (
    tester,
  ) async {
    await _pumpShowcase(tester);
    expect(find.text('componentSubmenuTitle'.tr()), findsOneWidget);
    for (final title in [
      'componentSubmenuBasic',
      'componentSubmenuBranch',
      'componentSubmenuLong',
      'componentSubmenuNarrow',
      'componentSubmenuDisabled',
    ]) {
      expect(find.text(title.tr()), findsNWidgets(5));
    }

    for (final style in SubmenuIconStyle.values) {
      final row = find.byKey(ValueKey('submenu-style-${style.name}'));
      await tester.scrollUntilVisible(
        row,
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(ValueKey('submenu-style-${style.name}')),
        findsOneWidget,
      );
      expect(row, findsOneWidget);
      final cards = [
        _card(style.name, 'basic'),
        _card(style.name, 'branch'),
        _card(style.name, 'long'),
        _card(style.name, 'narrow'),
        _card(style.name, 'disabled'),
      ];
      for (final card in cards) {
        expect(card, findsOneWidget);
        expect(find.descendant(of: row, matching: card), findsOneWidget);
      }
      final centers = cards.map(tester.getCenter).toList();
      for (var i = 1; i < centers.length; i++) {
        expect(centers[i].dx, greaterThan(centers[i - 1].dx));
        expect(centers[i].dy, centers[i - 1].dy);
      }
      final horizontal = find
          .ancestor(
            of: cards.first,
            matching: find.byType(SingleChildScrollView),
          )
          .evaluate()
          .where(
            (element) =>
                (element.widget as SingleChildScrollView).scrollDirection ==
                Axis.horizontal,
          );
      expect(horizontal, hasLength(1));

      final basic = cards.first;
      if (style == SubmenuIconStyle.none) {
        expect(
          find.descendant(of: basic, matching: find.byType(Icon)),
          findsNothing,
        );
      } else if (style != SubmenuIconStyle.native) {
        expect(
          find.descendant(
            of: basic,
            matching: find.byIcon(AppIcons.resolve(AppIcons.home, style)),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: basic,
            matching: find.byIcon(AppIcons.resolve(AppIcons.tool, style)),
          ),
          findsOneWidget,
        );
      }
      final basicTail = tester.widget<Text>(
        _tailTextIn(_rowIn(basic, 'tools')),
      );
      expect(basicTail.data, 'componentSubmenuTailShort'.tr());

      final longCard = cards[2];
      final visibleTail = _rowIn(longCard, 'tail_visible');
      final visibleTextFinder = _tailTextIn(visibleTail);
      final visibleText = tester.widget<Text>(visibleTextFinder);
      expect(visibleText.data, 'componentSubmenuTailShort'.tr());
      expect(visibleText.maxLines, 1);
      final visibleParagraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: visibleTextFinder, matching: find.byType(RichText)),
      );
      expect(visibleParagraph.didExceedMaxLines, isFalse);
      final visibleContentRect = tester.getRect(
        find.descendant(
          of: visibleTail,
          matching: find.byKey(const ValueKey('submenu-content-tail_visible')),
        ),
      );
      expect(
        tester.getRect(visibleTextFinder).right,
        closeTo(visibleContentRect.right - 4, 0.1),
      );

      final longRow = _rowIn(longCard, 'long');
      final longTexts = find.descendant(
        of: longRow,
        matching: find.byType(Text),
      );
      expect(longTexts, findsOneWidget);
      final longLabel = tester.widget<Text>(longTexts);
      expect(longLabel.data, 'componentSubmenuLongLabel'.tr());
      expect(longLabel.maxLines, 1);
      expect(longLabel.overflow, TextOverflow.ellipsis);
      final labelParagraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: longTexts, matching: find.byType(RichText)),
      );
      expect(labelParagraph.didExceedMaxLines, isTrue);

      final narrow = cards[3];
      final narrowBranch = _rowIn(narrow, 'narrow_components');
      final narrowLeaf = _rowIn(narrow, 'narrow_basics');
      expect(narrowLeaf, findsOneWidget);
      expect(
        find.descendant(
          of: narrowBranch,
          matching: find.byIcon(AppIcons.disclosure),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: narrowBranch,
          matching: find.byKey(
            const ValueKey('submenu-indicator-narrow_components'),
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: narrowLeaf,
          matching: find.byIcon(AppIcons.disclosure),
        ),
        findsOneWidget,
      );

      final disabled = cards[4];
      final enabledRow = _rowIn(disabled, 'component_enabled_task');
      final disabledRow = _rowIn(disabled, 'component_disabled_task');
      final disabledColor = OasxColors.of(
        tester.element(find.byType(ComponentSubmenuView)),
      ).textDisabled;
      expect(_labelStyle(tester, disabledRow)?.color, disabledColor);
      expect(_labelStyle(tester, disabledRow)?.fontWeight, FontWeight.w700);
      expect(_labelStyle(tester, enabledRow)?.fontWeight, FontWeight.w400);
      if (style != SubmenuIconStyle.none && style != SubmenuIconStyle.native) {
        final disabledIconElement = tester.element(
          find.descendant(
            of: disabledRow,
            matching: find.byIcon(AppIcons.resolve(AppIcons.play, style)),
          ),
        );
        expect(IconTheme.of(disabledIconElement).color, disabledColor);
      }

      final homeRow = _rowIn(basic, 'home');
      final pressable = find.ancestor(
        of: homeRow,
        matching: find.byType(Pressable),
      );
      expect(tester.widget<Pressable>(pressable).scale, AppMotion.pressScale);
      expect(tester.widget<Pressable>(pressable).onTap, isNull);
    }
  });

  testWidgets('task card showcase previews device status and inert buttons', (
    tester,
  ) async {
    await _pumpShowcase(tester);
    await tester.scrollUntilVisible(
      find.text('componentSubmenuCardTitle'.tr()),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('componentSubmenuCardTitle'.tr()), findsOneWidget);
    expect(find.byKey(const ValueKey('submenu-device-mumu')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('submenu-device-onmyoji')),
      findsAtLeastNWidgets(1),
    );
    expect(
      find.byKey(const ValueKey('submenu-device-ldplayer')),
      findsAtLeastNWidgets(1),
    );
    expect(find.byKey(const ValueKey('submenu-device-unset')), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const ValueKey('submenu-device-onmyoji')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('submenu-device-onmyoji')));
    await tester.pump();
    expect(find.text('componentSubmenuDeviceOnmyoji'.tr()), findsNWidgets(2));
    await tester.ensureVisible(
      find.byKey(const ValueKey('submenu-device-online')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('submenu-device-online')));
    await tester.pump();
    expect(find.text('taskDefinitionsOffline'.tr()), findsOneWidget);
    final statusDot = find.byKey(const ValueKey('submenu-showcase-status-dot'));
    expect(statusDot, findsNothing);
    await tester.tap(find.byKey(const ValueKey('submenu-device-online')));
    await tester.pump();
    expect(statusDot, findsOneWidget);
    expect(tester.getSize(statusDot), const Size(6, 6));

    expect(find.text('taskRestart'.tr()), findsOneWidget);
    final placeholders = find.byTooltip(
      'componentSubmenuPlaceholderButton'.tr(),
    );
    expect(placeholders, findsNWidgets(4));
    final placeholderRects = [
      for (var index = 0; index < 4; index++)
        tester.getRect(placeholders.at(index)),
    ];
    for (var index = 1; index < placeholderRects.length; index++) {
      expect(
        placeholderRects[index].left,
        greaterThan(placeholderRects[index - 1].left),
      );
    }
    final placeholder = find
        .byTooltip('componentSubmenuPlaceholderButton'.tr())
        .first;
    await tester.ensureVisible(placeholder);
    await tester.pumpAndSettle();
    await tester.tap(placeholder);
    await tester.pump();
    expect(find.text('taskRestart'.tr()), findsOneWidget);
    expect(find.text('taskDefinitionsOnline'.tr()), findsOneWidget);
  });

  testWidgets('icon catalog shows all tasks in every icon style', (
    tester,
  ) async {
    await _pumpShowcase(tester);
    final catalog = find.byKey(const ValueKey('submenu-icon-catalog'));
    await tester.scrollUntilVisible(
      catalog,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(submenuTaskIconSpecs, hasLength(56));
    expect(
      find.byKey(const ValueKey('submenu-icon-catalog-item-Orochi')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('submenu-icon-catalog-item-GlobalGame')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: catalog, matching: find.byType(Image)),
      findsNWidgets(56),
    );

    await tester.tap(
      find.byKey(const ValueKey('submenu-icon-catalog-style-outline')),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: catalog,
        matching: find.byIcon(
          AppIcons.resolve(
            submenuTaskIconSpecs.first.icon,
            SubmenuIconStyle.outline,
          ),
        ),
      ),
      findsAtLeastNWidgets(1),
    );

    await tester.tap(
      find.byKey(const ValueKey('submenu-icon-catalog-style-none')),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: catalog, matching: find.byType(Icon)),
      findsNothing,
    );
  });

  testWidgets(
    'sample selection, branch expansion, and narrow leaf entry stay local',
    (tester) async {
      await _pumpShowcase(tester);
      final basic = _card('outline', 'basic');
      final home = _rowIn(basic, 'home');
      final tools = _rowIn(basic, 'tools');
      expect(_labelStyle(tester, tools)?.fontWeight, FontWeight.w700);
      expect(_labelStyle(tester, home)?.fontWeight, FontWeight.w400);

      await tester.tap(home);
      await tester.pump();
      expect(_labelStyle(tester, home)?.fontWeight, FontWeight.w700);
      expect(_labelStyle(tester, tools)?.fontWeight, FontWeight.w400);
      final otherBasic = _card('filled', 'basic');
      expect(
        _labelStyle(tester, _rowIn(otherBasic, 'tools'))?.fontWeight,
        FontWeight.w700,
      );

      final branch = _card('outline', 'branch');
      expect(
        find.descendant(
          of: branch,
          matching: find.byKey(
            const ValueKey('submenu-row-component_gallery_basics'),
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: branch,
          matching: find.byKey(const ValueKey('submenu-row-restart')),
        ),
        findsNothing,
      );
      await tester.tap(_rowIn(branch, 'tasks'));
      await tester.pump();
      final restart = _rowIn(branch, 'restart');
      expect(restart, findsOneWidget);
      expect(_labelStyle(tester, restart)?.fontWeight, FontWeight.w400);
      expect(find.text('componentSubmenuTitle'.tr()), findsOneWidget);

      final narrow = _card('outline', 'narrow');
      final narrowBranch = _rowIn(narrow, 'narrow_components');
      final narrowLeaf = _rowIn(narrow, 'narrow_basics');
      expect(narrowLeaf, findsOneWidget);
      await tester.tap(narrowBranch);
      await tester.pump();
      expect(
        find.descendant(
          of: narrow,
          matching: find.byKey(const ValueKey('submenu-row-narrow_basics')),
        ),
        findsNothing,
      );
      await tester.tap(narrowBranch);
      await tester.pump();
      expect(narrowLeaf, findsOneWidget);
      await tester.tap(
        find.descendant(
          of: narrowLeaf,
          matching: find.byKey(
            const ValueKey('submenu-indicator-narrow_basics'),
          ),
        ),
      );
      await tester.pump();
      expect(_labelStyle(tester, narrowLeaf)?.fontWeight, FontWeight.w700);
      expect(find.text('componentSubmenuTitle'.tr()), findsOneWidget);
    },
  );

  test('submenu showcase route metadata', () {
    final meta =
        ComponentSubmenuView.routeMeta[MainDestination.metaKey]
            as MainDestination;
    expect(ComponentSubmenuView.path, 'componentsubmenuview');
    expect(meta.primaryMenuId, 'home');
    expect(meta.id, 'component_submenu');
    expect(meta.label, 'menuComponentSubmenu');
    expect(meta.title, 'componentSubmenuTitle');
  });
}
