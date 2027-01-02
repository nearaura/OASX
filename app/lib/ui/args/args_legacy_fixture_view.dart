import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/args/args/args_data_source.dart';
import 'package:oasx/state/args/args/args_fake_data_source.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/state/args/tasks/args_task_controller.dart';
import 'package:oasx/state/args/tasks/args_task_provider.dart';
import 'package:oasx/ui/args/args_legacy_compat.dart';
import 'package:oasx/ui/args/common/args_page_state.dart';
import 'package:oasx/ui/args/tasks/args_task_view.dart';
import 'package:oasx/ui/common/component/empty_view.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';

Future<ArgsFixture> loadBundledLegacyArgsFixture() async {
  return parseLegacyArgsFixture(
    await rootBundle.loadString(argsLegacyFixtureAssetPath),
  );
}

@RoutePage(name: 'ArgsLegacyFixtureRoute')
class ArgsLegacyFixtureView extends StatefulWidget {
  const ArgsLegacyFixtureView({super.key})
    : loadFixture = loadBundledLegacyArgsFixture,
      createDataSource = null,
      dataSourceDelay = const Duration(milliseconds: 300);

  @visibleForTesting
  const ArgsLegacyFixtureView.forTest({
    super.key,
    Future<ArgsFixture> Function()? loadFixture,
    this.createDataSource,
    this.dataSourceDelay = const Duration(milliseconds: 300),
  }) : loadFixture = loadFixture ?? loadBundledLegacyArgsFixture;

  static const path = 'argslegacyfixtureview';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      menuId: 'home',
      id: 'args_legacy_fixture',
      label: 'menuComponentArgsLegacyFixture',
      title: 'menuComponentArgsLegacyFixture',
    ),
  };

  final Future<ArgsFixture> Function() loadFixture;
  final ArgsDataSource Function(ArgsFixture fixture)? createDataSource;
  final Duration dataSourceDelay;

  @override
  State<ArgsLegacyFixtureView> createState() => _ArgsLegacyFixtureViewState();
}

class _ArgsLegacyFixtureViewState extends State<ArgsLegacyFixtureView> {
  ArgsFixture? _fixture;
  ArgsDataSource? _dataSource;
  ArgsTaskKey? _taskKey;
  Object? _loadError;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_load(notify: false));
  }

  Future<void> _load({bool notify = true}) async {
    if (notify) {
      setState(() {
        _loading = true;
        _loadError = null;
        _fixture = null;
        _dataSource = null;
        _taskKey = null;
      });
    }
    try {
      final fixture = await widget.loadFixture();
      if (!mounted) return;
      setState(() {
        _fixture = fixture;
        _dataSource =
            widget.createDataSource?.call(fixture) ??
            ArgsFakeDataSource.fixture(fixture, delay: widget.dataSourceDelay);
        _taskKey = ArgsTaskKey('argsLegacyFixture', fixture.task);
        _loading = false;
        _loadError = null;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return argsPageStateView(
        EmptyView(
          icon: Icons.hourglass_top_rounded,
          title: 'argsLegacyFixtureLoading'.tr(),
        ),
      );
    }
    final error = _loadError;
    if (error != null) {
      return argsPageStateView(
        EmptyView(
          icon: Icons.error_outline_rounded,
          title: 'argsLegacyFixtureLoadError'.tr().replaceAll(
            '{error}',
            '$error',
          ),
          actionLabel: 'commonRetry'.tr(),
          onAction: () => unawaited(_load()),
        ),
      );
    }
    final fixture = _fixture;
    final dataSource = _dataSource;
    final taskKey = _taskKey;
    if (fixture == null || dataSource == null || taskKey == null) {
      return argsPageStateView(
        EmptyView(icon: Icons.inbox_outlined, title: 'argsTaskEmpty'.tr()),
      );
    }
    return ProviderScope(
      key: ObjectKey(dataSource),
      overrides: [
        argsDataSourceProvider.overrideWithValue(dataSource),
        argsTaskProvider(taskKey)
            .overrideWith(() => ArgsTaskController(taskKey)),
      ],
      child: ArgsTaskView(
        taskKey: taskKey,
        title: 'argsLegacyFixtureTitle'.tr(),
        subtitle: 'argsLegacyFixtureTask'.tr().replaceAll(
          '{task}',
          fixture.task,
        ),
        leading: _leading(fixture),
      ),
    );
  }

  List<Widget> _leading(ArgsFixture fixture) {
    final theme = Theme.of(context);
    final bodyStyle = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final noteStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return [
      [
        Text(
          'argsFixtureSummary'
              .tr()
              .replaceAll('{groups}', '${fixture.groups.length}')
              .replaceAll('{fields}', '${fixture.fieldCount}'),
          style: bodyStyle,
        ),
        Text('argsLegacyFixtureIntro'.tr(), style: bodyStyle),
        Text('argsLegacyFixtureDataSourceNote'.tr(), style: noteStyle),
      ].column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 6),
    ];
  }
}
