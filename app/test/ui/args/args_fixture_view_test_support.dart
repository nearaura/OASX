import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/args/args/args_fixture_loader.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/ui/args/args_fixture_view.dart';
import 'package:oasx/ui/themes/app_theme.dart';

Future<ArgsFixture> loadArgsFixtureForTest() => loadBundledArgsFixture();

Future<void> pumpArgsFixtureView(
  WidgetTester tester, {
  required ArgsFixture fixture,
  ArgsFixtureLoader? loadFixture,
  ArgsDataSourceBuilder? createDataSource,
  Duration dataSourceDelay = Duration.zero,
  Size size = const Size(900, 1400),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final loader = loadFixture ?? () async => fixture;
  final page = ArgsFixtureView.forTest(
    key: UniqueKey(),
    loadFixture: loader,
    createDataSource: createDataSource,
    dataSourceDelay: dataSourceDelay,
  );
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: buildLightTheme(),
        home: Scaffold(body: page),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
