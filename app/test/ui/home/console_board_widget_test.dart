import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/l10n/translation_map.dart';
import 'package:oasx/state/console/console_instance.dart';
import 'package:oasx/state/console/console_state.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/ui/common/component/fluid_bits.dart';
import 'package:oasx/ui/common/component/segmented_pill.dart';
import 'package:oasx/ui/common/component/status_chip.dart';
import 'package:oasx/ui/home/console/console_board.dart';
import 'package:oasx/ui/themes/app_theme.dart';
import 'package:oasx/ui/ui_state/home/console_view_state.dart';

Future<ProviderContainer> pumpBoard(
  WidgetTester tester,
  Size size, {
  List<Override> overrides = const [],
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: buildLightTheme(),
        home: const Scaffold(body: ConsoleBoard()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(ConsoleBoard)));
}

double _cardWidth(WidgetTester tester, String id) {
  return tester.getSize(find.byKey(ValueKey('console-card-$id'))).width;
}

double _cardLeft(WidgetTester tester, String id) {
  return tester.getTopLeft(find.byKey(ValueKey('console-card-$id'))).dx;
}

IconButton _iconButton(WidgetTester tester, Finder finder) {
  return tester.widget<IconButton>(
    find.descendant(of: finder, matching: find.byType(IconButton)),
  );
}

void main() {
  setUp(() {
    L10nBinding.install(TranslationMap(), const Locale('zh', 'CN'));
  });

  testWidgets('shows mixed cards with compact counts and revised fields', (
    tester,
  ) async {
    await pumpBoard(tester, const Size(1200, 1400));

    for (final id in ['oas1', 'oas2', 'oas3', 'oas4']) {
      expect(find.byKey(ValueKey('console-card-$id')), findsOneWidget);
    }
    expect(find.byType(StatusChip), findsNWidgets(4));
    expect(find.widgetWithText(StatusChip, '已连接'), findsNWidgets(3));
    expect(find.widgetWithText(StatusChip, '未连接'), findsOneWidget);
    expect(find.text('实时画面'), findsNWidgets(3));
    expect(find.text('无画面信号'), findsOneWidget);

    final toolbar = find.byKey(const ValueKey('console-toolbar'));
    expect(toolbar, findsOneWidget);
    expect(tester.getTopLeft(toolbar).dy, 0);
    expect(tester.getSize(toolbar).height, 48);
    expect(
      find.descendant(
        of: toolbar,
        matching: find.byType(SegmentedPill<ConsoleAlignment>),
      ),
      findsOneWidget,
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('console-layout-switch'))).width,
      greaterThan(94),
    );
    expect(
      find.descendant(of: toolbar, matching: find.byType(RollingCount)),
      findsNWidgets(4),
    );

    final total = find.byKey(const ValueKey('console-summary-total'));
    final connected = find.byKey(const ValueKey('console-summary-connected'));
    final disconnected = find.byKey(
      const ValueKey('console-summary-disconnected'),
    );
    for (final metric in [total, connected, disconnected]) {
      expect(find.descendant(of: toolbar, matching: metric), findsOneWidget);
    }
    expect(
      find.descendant(of: total, matching: find.text('实例')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: total, matching: find.text('4')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: connected, matching: find.text('已连接')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: connected, matching: find.text('3')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: disconnected, matching: find.text('未连接')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: disconnected, matching: find.text('1')),
      findsOneWidget,
    );

    final left = find.byKey(const ValueKey('console-layout-left'));
    final center = find.byKey(const ValueKey('console-layout-center'));
    final right = find.byKey(const ValueKey('console-layout-right'));
    expect(tester.getSemantics(left), containsSemantics(isSelected: false));
    expect(tester.getSemantics(center), containsSemantics(isSelected: true));
    expect(tester.getSemantics(right), containsSemantics(isSelected: false));
    expect(find.byTooltip('居中'), findsOneWidget);
    expect(find.byIcon(Icons.format_align_center), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('console-zoom-reset')),
        matching: find.text('100%'),
      ),
      findsOneWidget,
    );
    expect(find.text('每秒 1 帧'), findsOneWidget);

    expect(find.text('日常任务'), findsOneWidget);
    expect(find.text('当前任务'), findsNothing);
    for (final name in ['Kaguya', 'Tamamo', 'Orochi', 'Susanoo']) {
      expect(find.text(name), findsNothing);
    }
    expect(find.text('分辨率'), findsNothing);
    expect(find.text('1920 × 1080'), findsNothing);

    expect(find.text('MuMu Player 12'), findsWidgets);
    final address = find.byKey(const ValueKey('console-meta-address-oas1'));
    final region = find.byKey(const ValueKey('console-meta-region-oas1'));
    expect(address, findsOneWidget);
    expect(region, findsOneWidget);
    expect(find.text('127.0.0.1:16384'), findsOneWidget);
    expect(tester.widget<Text>(address).overflow, TextOverflow.ellipsis);
    expect(tester.widget<Text>(region).textAlign, TextAlign.right);
    final card = find.byKey(const ValueKey('console-card-oas1'));
    expect(
      tester.getRect(region).right,
      moreOrLessEquals(tester.getRect(card).right - 12, epsilon: 1),
    );
    expect(
      tester.getTopLeft(find.text('日常任务')).dy,
      greaterThan(tester.getTopLeft(find.text('oas1')).dy),
    );
    final avatar = find.byKey(const ValueKey('console-device-avatar-oas1'));
    expect(avatar, findsOneWidget);
    expect(
      find.descendant(
        of: avatar,
        matching: find.byIcon(Icons.smartphone_rounded),
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) => widget is CircleAvatar && widget.backgroundImage != null,
      ),
      findsNothing,
    );
  });

  testWidgets('instances and summary counts come from the provider', (
    tester,
  ) async {
    const instances = [
      ConsoleInstance(
        id: 'demo-a',
        connected: true,
        currentTaskKey: 'taskDaily',
        queueCount: 3,
        device: 'Test Device A',
        deviceAddress: '10.0.0.1:5555',
        region: 'CN',
        previewAlignment: Alignment.center,
        lastFrameAt: '12:00:00',
      ),
      ConsoleInstance(
        id: 'demo-b',
        connected: false,
        currentTaskKey: null,
        queueCount: 0,
        device: 'Test Device B',
        deviceAddress: '10.0.0.2:5555',
        region: 'JP',
        previewAlignment: Alignment.center,
        lastFrameAt: null,
      ),
    ];
    await pumpBoard(
      tester,
      const Size(1200, 1000),
      overrides: [consoleInstancesProvider.overrideWithValue(instances)],
    );

    final total = find.byKey(const ValueKey('console-summary-total'));
    final connected = find.byKey(const ValueKey('console-summary-connected'));
    final disconnected = find.byKey(
      const ValueKey('console-summary-disconnected'),
    );
    expect(
      find.descendant(of: total, matching: find.text('2')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: connected, matching: find.text('1')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: disconnected, matching: find.text('1')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('console-card-demo-a')), findsOneWidget);
    expect(find.byKey(const ValueKey('console-card-demo-b')), findsOneWidget);
    expect(find.byKey(const ValueKey('console-card-oas1')), findsNothing);
    expect(find.text('Test Device A'), findsOneWidget);
    expect(find.text('Test Device B'), findsOneWidget);
  });

  testWidgets('empty provider shows the empty state', (tester) async {
    await pumpBoard(
      tester,
      const Size(1200, 1000),
      overrides: [
        consoleInstancesProvider.overrideWithValue(const <ConsoleInstance>[]),
      ],
    );

    expect(find.text('暂无实例'), findsOneWidget);
    expect(find.byKey(const ValueKey('console-card-oas1')), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('console-summary-total')),
        matching: find.text('0'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('wide layout uses columns and narrow layout stacks cards', (
    tester,
  ) async {
    await pumpBoard(tester, const Size(1200, 1400));
    final wideFirst = tester.getTopLeft(
      find.byKey(const ValueKey('console-card-oas1')),
    );
    final wideSecond = tester.getTopLeft(
      find.byKey(const ValueKey('console-card-oas2')),
    );
    expect(wideSecond.dx, greaterThan(wideFirst.dx));
    expect(wideSecond.dy, wideFirst.dy);

    await pumpBoard(tester, const Size(360, 900));
    final narrowFirst = tester.getTopLeft(
      find.byKey(const ValueKey('console-card-oas1')),
    );
    final narrowSecond = tester.getTopLeft(
      find.byKey(const ValueKey('console-card-oas2')),
    );
    expect(narrowSecond.dx, narrowFirst.dx);
    expect(narrowSecond.dy, greaterThan(narrowFirst.dy));
    expect(find.byKey(const ValueKey('console-toolbar')), findsOneWidget);
    expect(find.text('每秒 1 帧'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    final zoomIn = find.byKey(const ValueKey('console-zoom-in'));
    await tester.tap(zoomIn);
    await tester.pump();
    await tester.tap(zoomIn);
    await tester.pumpAndSettle();
    expect(find.text('120%'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('alignment and zoom controls change local card display', (
    tester,
  ) async {
    await pumpBoard(tester, const Size(1200, 1400));

    final left = find.byKey(const ValueKey('console-layout-left'));
    final center = find.byKey(const ValueKey('console-layout-center'));
    final right = find.byKey(const ValueKey('console-layout-right'));
    final baseWidth = _cardWidth(tester, 'oas1');
    final centeredLeft = _cardLeft(tester, 'oas4');

    await tester.tap(left);
    await tester.pumpAndSettle();
    expect(_cardLeft(tester, 'oas4'), lessThan(centeredLeft));
    expect(_cardWidth(tester, 'oas1'), moreOrLessEquals(baseWidth));
    expect(tester.getSemantics(left), containsSemantics(isSelected: true));

    await tester.tap(right);
    await tester.pumpAndSettle();
    expect(_cardLeft(tester, 'oas4'), greaterThan(centeredLeft));
    expect(_cardWidth(tester, 'oas1'), moreOrLessEquals(baseWidth));
    expect(tester.getSemantics(right), containsSemantics(isSelected: true));

    await tester.tap(center);
    await tester.pumpAndSettle();
    expect(
      _cardLeft(tester, 'oas4'),
      moreOrLessEquals(centeredLeft, epsilon: 0.01),
    );
    expect(tester.getSemantics(center), containsSemantics(isSelected: true));

    final zoomOut = find.byKey(const ValueKey('console-zoom-out'));
    final zoomIn = find.byKey(const ValueKey('console-zoom-in'));
    final zoomReset = find.byKey(const ValueKey('console-zoom-reset'));

    await tester.tap(zoomIn);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: zoomReset, matching: find.text('110%')),
      findsOneWidget,
    );
    expect(_cardWidth(tester, 'oas1'), greaterThan(baseWidth));

    await tester.tap(zoomReset);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: zoomReset, matching: find.text('100%')),
      findsOneWidget,
    );
    expect(_cardWidth(tester, 'oas1'), moreOrLessEquals(baseWidth));

    await tester.tap(zoomOut);
    await tester.pump();
    await tester.tap(zoomOut);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: zoomReset, matching: find.text('80%')),
      findsOneWidget,
    );
    expect(_cardWidth(tester, 'oas1'), lessThan(baseWidth));
    expect(_iconButton(tester, zoomOut).onPressed, isNull);
  });

  testWidgets(
    'narrow controls share width and keep the alignment switch capsule',
    (tester) async {
      await pumpBoard(tester, const Size(480, 900));

      final layout = find.byKey(const ValueKey('console-layout-switch'));
      final zoom = find.byKey(const ValueKey('console-zoom-control'));
      final refresh = find.byKey(const ValueKey('console-refresh-rate'));

      final layoutSize = tester.getSize(layout);
      final zoomSize = tester.getSize(zoom);
      final refreshSize = tester.getSize(refresh);

      expect(zoomSize.width, moreOrLessEquals(layoutSize.width, epsilon: 0.01));
      expect(
        refreshSize.width,
        moreOrLessEquals(layoutSize.width, epsilon: 0.01),
      );

      final segmentWidth = (layoutSize.width - 2 * SegmentedPill.inset) / 3;
      final thumbHeight = layoutSize.height - 2 * SegmentedPill.inset;
      expect(segmentWidth, greaterThan(thumbHeight * 1.2));

      final zoomOut = find.byKey(const ValueKey('console-zoom-out'));
      final zoomIn = find.byKey(const ValueKey('console-zoom-in'));
      final zoomRect = tester.getRect(zoom);
      expect(
        tester.getRect(zoomOut).left - zoomRect.left,
        moreOrLessEquals(
          zoomRect.right - tester.getRect(zoomIn).right,
          epsilon: 0.01,
        ),
      );
      final refreshRect = tester.getRect(refresh);
      expect(
        tester.getCenter(find.text('每秒 1 帧')).dx,
        moreOrLessEquals(refreshRect.center.dx, epsilon: 0.01),
      );
    },
  );

  testWidgets('tapping the card preview opens the instance overview', (
    tester,
  ) async {
    final container = await pumpBoard(tester, const Size(1200, 1400));
    final controller = container.read(navigationProvider.notifier);
    controller.resolve = (path) {
      final instanceId = path.split('/')[3];
      final ActiveDestination destination = (
        path: path,
        menuId: instanceId,
        subMenuId: 'overview',
        title: 'menuOverview',
        instanceId: instanceId,
        taskId: null,
      );
      final PageTarget target = (
        rootPath: '/app',
        destination: destination,
        isMenu: false,
        section: null,
      );
      return target;
    };

    for (final id in ['oas1', 'oas2', 'oas3', 'oas4']) {
      final card = find.byKey(ValueKey('console-card-$id'));
      await tester.tapAt(tester.getTopLeft(card) + const Offset(20, 20));
      await tester.pump();

      final state = container.read(navigationProvider);
      expect(state.request?.path, '/app/instances/$id/overview');
      expect(state.active?.instanceId, id);
    }
  });

  testWidgets('hover highlights the border and scales the card', (
    tester,
  ) async {
    await pumpBoard(tester, const Size(1200, 1400));
    final card = find.byKey(const ValueKey('console-card-oas1'));
    final scale = find.descendant(
      of: card,
      matching: find.byType(AnimatedScale),
    );
    final overlay = find.byKey(const ValueKey('console-hover-overlay-oas1'));

    expect(tester.widget<AnimatedScale>(scale).scale, 1);
    expect(tester.widget<AnimatedOpacity>(overlay).opacity, 0);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(card));
    await tester.pumpAndSettle();

    expect(tester.widget<AnimatedScale>(scale).scale, 1.015);
    expect(tester.widget<AnimatedOpacity>(overlay).opacity, 1);

    await mouse.moveTo(const Offset(1, 1));
    await tester.pumpAndSettle();

    expect(tester.widget<AnimatedScale>(scale).scale, 1);
    expect(tester.widget<AnimatedOpacity>(overlay).opacity, 0);
  });
}
