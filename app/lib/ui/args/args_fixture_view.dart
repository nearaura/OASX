import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/args/args/args_data_source.dart';
import 'package:oasx/state/args/args/args_fake_data_source.dart';
import 'package:oasx/state/args/args/args_fixture_loader.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/state/args/tasks/args_task_controller.dart';
import 'package:oasx/state/args/tasks/args_task_provider.dart';
import 'package:oasx/ui/args/args_fixture_demo.dart';
import 'package:oasx/ui/args/common/args_icon.dart';
import 'package:oasx/ui/args/common/args_page_state.dart';
import 'package:oasx/ui/args/tasks/args_task_view.dart';
import 'package:oasx/ui/common/component/empty_view.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';

typedef ArgsFixtureLoader = Future<ArgsFixture> Function();
typedef ArgsDataSourceBuilder = ArgsDataSource Function(ArgsFixture fixture);

@RoutePage(name: 'ArgsFixtureRoute')
class ArgsFixtureView extends StatefulWidget {
  const ArgsFixtureView({super.key})
    : loadFixture = loadArgsFixtureDemo,
      createDataSource = null,
      dataSourceDelay = const Duration(milliseconds: 300);

  @visibleForTesting
  const ArgsFixtureView.forTest({
    super.key,
    ArgsFixtureLoader? loadFixture,
    this.createDataSource,
    this.dataSourceDelay = const Duration(milliseconds: 300),
  }) : loadFixture = loadFixture ?? loadBundledArgsFixture;

  static const path = 'argsfixtureview';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      menuId: 'home',
      id: 'args_fixture',
      label: 'menuComponentArgsFixture',
      title: 'menuComponentArgsFixture',
    ),
  };

  final ArgsFixtureLoader loadFixture;
  final ArgsDataSourceBuilder? createDataSource;
  final Duration dataSourceDelay;

  @override
  State<ArgsFixtureView> createState() => _ArgsFixtureViewState();
}

class _ArgsFixtureViewState extends State<ArgsFixtureView> {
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
        _taskKey = ArgsTaskKey('argsFixture', fixture.task);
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
          title: 'argsFixtureLoading'.tr(),
        ),
      );
    }
    final error = _loadError;
    if (error != null) {
      return argsPageStateView(
        EmptyView(
          icon: Icons.error_outline_rounded,
          title: 'argsFixtureLoadError'.tr().replaceAll('{error}', '$error'),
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
        title: 'argsFixtureTitle'.tr(),
        subtitle: 'argsFixtureTask'.tr().replaceAll('{task}', fixture.task),
        leading: _fixtureLeading(fixture),
      ),
    );
  }

  List<Widget> _fixtureLeading(ArgsFixture fixture) {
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
        Text('argsFixtureIntro'.tr(), style: bodyStyle),
        Text('argsFixtureDataSourceNote'.tr(), style: noteStyle),
      ].column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 6),
      if (fixture.cards.isNotEmpty)
        _ArgsFixtureCards(fixture: fixture).paddingOnly(top: 16),
    ];
  }
}

class _ArgsFixtureCards extends StatelessWidget {
  const _ArgsFixtureCards({required this.fixture});

  final ArgsFixture fixture;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final noteStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return [
      Text('argsFixtureCards'.tr(), style: theme.textTheme.titleMedium),
      for (final card in fixture.cards)
        [
          [
            if (argsFieldIcon(card.icon) case final icon?)
              Icon(icon, size: 20, color: theme.colorScheme.primary),
            Text(card.title, style: theme.textTheme.titleSmall).expandedFlex(),
          ].row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8),
          if (card.description case final description?)
            Text(description, style: theme.textTheme.bodyMedium),
          Text(
            'argsFixtureCardTasks'.tr().replaceAll(
              '{tasks}',
              card.tasks.join(', '),
            ),
            style: noteStyle,
          ),
        ].column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 4),
    ].column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 10);
  }
}
