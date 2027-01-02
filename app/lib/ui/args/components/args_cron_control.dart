import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/args/args/args_cron_expression.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/ui/args/components/args_time_control.dart';
import 'package:oasx/ui/common/app_overlay.dart';

class ArgsCronControl extends StatelessWidget {
  const ArgsCronControl({
    super.key,
    required this.field,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final ArgsFieldSchema field;
  final Object? value;
  final bool enabled;
  final ValueChanged<Object?> onChanged;

  Future<void> _open(BuildContext context, String current) async {
    final selected = await showAppDialog<String>(
      context: context,
      builder: (_) =>
          _ArgsCronDialog(title: field.title, initialValue: current),
    );
    if (context.mounted && selected != null && selected != current) {
      onChanged(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = value?.toString() ?? '';
    final plan = ArgsCronExpression.tryParse(current);
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: TextButton(
        onPressed: enabled ? () => _open(context, current) : null,
        style: TextButton.styleFrom(
          foregroundColor: theme.colorScheme.onSurface,
          padding: const EdgeInsetsDirectional.only(end: 2),
          minimumSize: const Size(0, 36),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Row(
          spacing: 6,
          children: [
            Expanded(
              child: Text(
                current.isEmpty ? 'argsCronUnset'.tr() : _summarize(plan),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.expand_more_rounded, size: 18),
          ],
        ),
      ),
    );
  }
}

class _ArgsCronDialog extends StatefulWidget {
  const _ArgsCronDialog({required this.title, required this.initialValue});

  final String title;
  final String initialValue;

  @override
  State<_ArgsCronDialog> createState() => _ArgsCronDialogState();
}

class _ArgsCronDialogState extends State<_ArgsCronDialog> {
  ArgsCronRepeat _repeat = ArgsCronRepeat.daily;
  int _hour = 8;
  int _minute = 0;
  int _day = 1;
  Set<int> _weekdays = {1};
  late String _raw;
  late ArgsCronExpression? _parsed;
  late bool _advanced;
  late final String? _initialBasic;
  late String _basicAtSwitch;

  String get _basicExpression {
    final weekdays = _weekdays.toList()..sort();
    return switch (_repeat) {
      ArgsCronRepeat.hourly => '$_minute * * * *',
      ArgsCronRepeat.daily => '$_minute $_hour * * *',
      ArgsCronRepeat.weekly => '$_minute $_hour * * ${weekdays.join(',')}',
      ArgsCronRepeat.monthly => '$_minute $_hour $_day * *',
    };
  }

  @override
  void initState() {
    super.initState();
    _raw = widget.initialValue;
    _parsed = ArgsCronExpression.tryParse(_raw);
    final plan = _parsed;
    final repeat = plan?.basicRepeat;
    _advanced = _raw.isNotEmpty && repeat == null;
    if (plan != null && repeat != null) _loadBasic(plan, repeat);
    _initialBasic = repeat == null ? null : _basicExpression;
    _basicAtSwitch = _basicExpression;
  }

  void _loadBasic(ArgsCronExpression plan, ArgsCronRepeat repeat) {
    _repeat = repeat;
    _minute = plan.fields[0].single;
    if (repeat != ArgsCronRepeat.hourly) _hour = plan.fields[1].single;
    if (repeat == ArgsCronRepeat.monthly) _day = plan.fields[2].single;
    if (repeat == ArgsCronRepeat.weekly) _weekdays = plan.fields[4].toSet();
  }

  void _switchMode() {
    setState(() {
      if (_advanced) {
        final plan = _parsed;
        final repeat = plan?.basicRepeat;
        if (plan != null && repeat != null) _loadBasic(plan, repeat);
        _basicAtSwitch = _basicExpression;
      } else if (_raw.isEmpty || _basicExpression != _basicAtSwitch) {
        _raw = _basicExpression;
        _parsed = ArgsCronExpression.tryParse(_raw);
      }
      _advanced = !_advanced;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final basic = _basicExpression;
    final plan = _advanced ? _parsed : ArgsCronExpression.tryParse(basic);
    final result = _advanced
        ? _raw
        : basic == _initialBasic
        ? widget.initialValue
        : basic;
    final summary = _advanced && _raw.isEmpty
        ? 'argsCronUnset'.tr()
        : !_advanced && plan == null
        ? 'argsCronPickWeekdays'.tr()
        : _summarize(plan);
    return Semantics(
      label: widget.title,
      scopesRoute: true,
      explicitChildNodes: true,
      namesRoute: true,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            Semantics(
              liveRegion: true,
              header: true,
              child: Text(summary, style: theme.textTheme.titleLarge),
            ),
            if (plan?.basicRepeat == ArgsCronRepeat.monthly &&
                plan!.fields[2].single > 28)
              Text('argsCronSkipMonth'.tr(), style: theme.textTheme.bodySmall),
            if (_advanced)
              TextFormField(
                initialValue: _raw,
                autocorrect: false,
                enableSuggestions: false,
                decoration: const InputDecoration(labelText: 'Cron'),
                onChanged: (value) => setState(() {
                  _raw = value;
                  _parsed = ArgsCronExpression.tryParse(value);
                }),
              )
            else ...[
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final repeat in const [
                    ArgsCronRepeat.daily,
                    ArgsCronRepeat.weekly,
                    ArgsCronRepeat.hourly,
                  ])
                    ChoiceChip(
                      label: Text(_repeatLabel(repeat)),
                      selected: _repeat == repeat,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _repeat = repeat),
                    ),
                ],
              ),
              InputDecorator(
                decoration: InputDecoration(labelText: 'argsCronRepeat'.tr()),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<ArgsCronRepeat>(
                    value: _repeat,
                    isExpanded: true,
                    isDense: true,
                    icon: const Icon(Icons.expand_more_rounded),
                    borderRadius: BorderRadius.circular(10),
                    items: [
                      for (final repeat in ArgsCronRepeat.values)
                        DropdownMenuItem(
                          value: repeat,
                          child: Text(_repeatLabel(repeat)),
                        ),
                    ],
                    onChanged: (repeat) => setState(() => _repeat = repeat!),
                  ),
                ),
              ),
              if (_repeat == ArgsCronRepeat.weekly) ...[
                Text(
                  'argsCronWeekdays'.tr(),
                  style: theme.textTheme.labelLarge,
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final day in _weekOrder)
                      Tooltip(
                        message: _weekdaysFull[day],
                        child: FilterChip(
                          label: Text(_weekdaysShort[day]),
                          selected: _weekdays.contains(day),
                          showCheckmark: false,
                          onSelected: (selected) => setState(() {
                            if (selected) {
                              _weekdays.add(day);
                            } else {
                              _weekdays.remove(day);
                            }
                          }),
                        ),
                      ),
                  ],
                ),
              ],
              ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(
                  dragDevices: {
                    ...ScrollConfiguration.of(context).dragDevices,
                    PointerDeviceKind.mouse,
                  },
                ),
                child: Row(
                  spacing: 4,
                  children: [
                    if (_repeat == ArgsCronRepeat.monthly)
                      _ArgsCronWheel(
                        key: const ValueKey('cron-day'),
                        label: 'argsTimeDay'.tr(),
                        initialItem: _day - 1,
                        count: 31,
                        format: (index) => '${index + 1}',
                        onChanged: (index) => setState(() => _day = index + 1),
                      ),
                    if (_repeat != ArgsCronRepeat.hourly)
                      _ArgsCronWheel(
                        key: const ValueKey('cron-hour'),
                        label: 'argsTimeHours'.tr(),
                        initialItem: _hour,
                        count: 24,
                        onChanged: (hour) => setState(() => _hour = hour),
                      ),
                    _ArgsCronWheel(
                      key: const ValueKey('cron-minute'),
                      label: 'argsTimeMinutes'.tr(),
                      initialItem: _minute,
                      count: 60,
                      onChanged: (minute) => setState(() => _minute = minute),
                    ),
                  ],
                ),
              ),
            ],
            OverflowBar(
              spacing: 8,
              overflowSpacing: 8,
              alignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _switchMode,
                  child: Text(
                    (_advanced ? 'argsCronBasic' : 'argsCronAdvanced').tr(),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('commonCancel'.tr()),
                ),
                FilledButton(
                  onPressed: plan == null
                      ? null
                      : () => Navigator.pop(context, result),
                  child: Text('commonConfirm'.tr()),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ArgsCronWheel extends StatefulWidget {
  const _ArgsCronWheel({
    super.key,
    required this.label,
    required this.initialItem,
    required this.count,
    required this.onChanged,
    this.format = _pad,
  });

  final String label;
  final int initialItem;
  final int count;
  final ValueChanged<int> onChanged;
  final String Function(int) format;

  @override
  State<_ArgsCronWheel> createState() => _ArgsCronWheelState();
}

class _ArgsCronWheelState extends State<_ArgsCronWheel> {
  late final _controller = FixedExtentScrollController(
    initialItem: widget.initialItem,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ArgsTimeWheel(
    widget.label,
    _controller,
    count: widget.count,
    onChanged: widget.onChanged,
    format: widget.format,
  );
}

const _weekOrder = [1, 2, 3, 4, 5, 6, 0];
List<String> get _weekdaysFull => 'argsCronWeekdayNames'.tr().split('|');
List<String> get _weekdaysShort => 'argsCronWeekdayShort'.tr().split('|');

String _pad(int value) => value.toString().padLeft(2, '0');

String _repeatLabel(ArgsCronRepeat repeat) => (switch (repeat) {
  ArgsCronRepeat.hourly => 'argsCronHourly',
  ArgsCronRepeat.daily => 'argsCronDaily',
  ArgsCronRepeat.weekly => 'argsCronWeekly',
  ArgsCronRepeat.monthly => 'argsCronMonthly',
}).tr();

String _summarize(ArgsCronExpression? plan) {
  if (plan == null) return 'argsErrorInvalidCron'.tr();
  final [minutes, hours, days, months, weekdays] = plan.fields;
  final repeat = plan.basicRepeat;
  if (repeat == ArgsCronRepeat.hourly) {
    return 'argsCronHourlySummary'.tr().replaceAll(
      '{minute}',
      _pad(minutes.single),
    );
  }
  final week = _weekOrder
      .where(weekdays.contains)
      .map((day) => _weekdaysFull[day])
      .join('argsCronListSeparator'.tr());
  if (repeat != null) {
    final time = '${_pad(hours.single)}:${_pad(minutes.single)}';
    return (switch (repeat) {
      ArgsCronRepeat.daily => 'argsCronDailySummary'.tr(),
      ArgsCronRepeat.weekly => 'argsCronWeeklySummary'.tr().replaceAll(
        '{days}',
        AppLocale.isEnglish
            ? week
            : _weekOrder
                  .where(weekdays.contains)
                  .map((day) => _weekdaysShort[day])
                  .join('argsCronListSeparator'.tr()),
      ),
      ArgsCronRepeat.monthly => 'argsCronMonthlySummary'.tr().replaceAll(
        '{day}',
        '${days.single}',
      ),
      ArgsCronRepeat.hourly => throw StateError('Hourly summary handled above'),
    }).replaceAll('{time}', time);
  }
  if ([1, 2, 3, 4].every(plan.isUnrestricted) && minutes.length > 1) {
    final step = minutes[1];
    if (minutes.first == 0 &&
        60 % step == 0 &&
        minutes.length == 60 ~/ step &&
        minutes.indexed.every((item) => item.$2 == item.$1 * step)) {
      return 'argsCronMinutesSummary'.tr().replaceAll('{step}', '$step');
    }
  }
  if ([0, 1, 2, 3, 4].every(plan.isUnrestricted)) {
    return 'argsCronMinutesSummary'.tr().replaceAll('{step}', '1');
  }
  final details = [
    if (!plan.isUnrestricted(3)) '${'argsTimeMonth'.tr()} ${_ranges(months)}',
    if (!plan.isUnrestricted(2)) '${'argsTimeDay'.tr()} ${_ranges(days)}',
    if (!plan.isUnrestricted(4)) '${'argsCronWeekdays'.tr()} $week',
    if (!plan.isUnrestricted(1)) '${'argsTimeHours'.tr()} ${_ranges(hours)}',
    if (!plan.isUnrestricted(0))
      '${'argsTimeMinutes'.tr()} ${_ranges(minutes)}',
  ];
  return '${'argsCronCustomSummary'.tr()} · ${details.join(' · ')}';
}

String _ranges(List<int> values) {
  final ranges = <String>[];
  var start = values.first;
  var end = start;
  for (final value in values.skip(1)) {
    if (value != end + 1) {
      ranges.add(start == end ? '$start' : '$start–$end');
      start = value;
    }
    end = value;
  }
  ranges.add(start == end ? '$start' : '$start–$end');
  return ranges.join(', ');
}
