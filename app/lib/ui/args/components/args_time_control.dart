import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/cupertino.dart' show CupertinoPicker;
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/state/args/args/args_validator.dart';
import 'package:oasx/ui/args/common/args_value_picker_button.dart';
import 'package:oasx/ui/common/app_overlay.dart';
import 'package:oasx/ui/themes/typography.dart';

class ArgsTimeControl extends StatefulWidget {
  const ArgsTimeControl({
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

  @override
  State<ArgsTimeControl> createState() => _ArgsTimeControlState();
}

class _ArgsTimeControlState extends State<ArgsTimeControl> {
  Future<void> _open() async {
    final value = widget.value;
    final selected = await showAppDialog<String>(
      context: context,
      builder: (_) => _ArgsTimeDialog(
        title: widget.field.title,
        type: widget.field.type,
        initialValue:
            value is String &&
                ArgsValidator.validate(widget.field, value) == null
            ? value
            : null,
      ),
    );
    if (mounted && widget.enabled && selected != null) {
      widget.onChanged(selected);
    }
  }

  @override
  Widget build(BuildContext context) => ArgsValuePickerButton(
    label: widget.value?.toString() ?? '\u2014',
    onPressed: widget.enabled ? _open : null,
    tabularDigits: true,
  );
}

class _ArgsTimeDialog extends StatefulWidget {
  const _ArgsTimeDialog({
    required this.title,
    required this.type,
    required this.initialValue,
  });

  final String title;
  final String type;
  bool get isDuration => type == 'TimeDelta';
  bool get isDateTime => type == 'DateTime';
  final String? initialValue;

  @override
  State<_ArgsTimeDialog> createState() => _ArgsTimeDialogState();
}

class _ArgsTimeDialogState extends State<_ArgsTimeDialog> {
  ({FixedExtentScrollController year, FixedExtentScrollController month})?
  _date;
  int _dayCount = 31;
  late final FixedExtentScrollController _sign;
  late final FixedExtentScrollController _days;
  late final FixedExtentScrollController _hours;
  late final FixedExtentScrollController _minutes;
  late final FixedExtentScrollController _seconds;

  @override
  void initState() {
    super.initState();
    final value = widget.initialValue;
    final date = widget.isDateTime
        ? (value == null ? DateTime.now() : DateTime.parse(value))
        : null;
    if (date != null) {
      _date = (
        year: FixedExtentScrollController(
          initialItem: (date.year - 1).clamp(0, 9998),
        ),
        month: FixedExtentScrollController(initialItem: date.month - 1),
      );
      _dayCount = DateUtils.getDaysInMonth(date.year, date.month);
    }
    final parts = value?.split(' ');
    final clock = parts?.last.split(':');
    final days = widget.isDuration && parts != null ? parts.first : '0';
    _sign = FixedExtentScrollController(
      initialItem: days.startsWith('-') ? 1 : 0,
    );
    _days = FixedExtentScrollController(
      initialItem: date == null
          ? (int.tryParse(days)?.abs() ?? 0)
          : date.day - 1,
    );
    _hours = FixedExtentScrollController(
      initialItem: date?.hour ?? (clock == null ? 0 : int.parse(clock[0])),
    );
    _minutes = FixedExtentScrollController(
      initialItem: date?.minute ?? (clock == null ? 0 : int.parse(clock[1])),
    );
    _seconds = FixedExtentScrollController(
      initialItem:
          date?.second ?? (clock?.length == 3 ? int.parse(clock![2]) : 0),
    );
  }

  @override
  void dispose() {
    for (final controller in [_sign, _days, _hours, _minutes, _seconds]) {
      controller.dispose();
    }
    _date?.year.dispose();
    _date?.month.dispose();
    super.dispose();
  }

  void _updateDays() {
    final date = _date!;
    final count = DateUtils.getDaysInMonth(
      date.year.selectedItem + 1,
      date.month.selectedItem + 1,
    );
    if (count == _dayCount) return;
    if (_days.selectedItem >= count) _days.jumpToItem(count - 1);
    setState(() => _dayCount = count);
  }

  void _confirm() {
    final hour = _hours.selectedItem;
    final minute = _minutes.selectedItem;
    final second = _seconds.selectedItem;
    final clock = _formatClock(hour, minute, second);
    if (_date case final date?) {
      final year = date.year.selectedItem + 1;
      final month = date.month.selectedItem + 1;
      final day = (_days.selectedItem + 1).clamp(
        1,
        DateUtils.getDaysInMonth(year, month),
      );
      Navigator.pop(context, '${_formatDate(year, month, day)} $clock');
    } else if (widget.isDuration) {
      final days = _days.selectedItem;
      final negative =
          _sign.selectedItem == 1 && (days + hour + minute + second) != 0;
      Navigator.pop(context, '${negative ? '-' : ''}${_pad(days)} $clock');
    } else {
      Navigator.pop(context, clock);
    }
  }

  void _useNow() {
    final now = DateTime.now();
    final clock = _formatClock(now.hour, now.minute, now.second);
    Navigator.pop(
      context,
      widget.isDateTime
          ? '${_formatDate(now.year, now.month, now.day)} $clock'
          : clock,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(widget.title, style: theme.textTheme.headlineSmall),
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
                  if (_date case final date?) ...[
                    ArgsTimeWheel(
                      'argsTimeYear'.tr(),
                      date.year,
                      count: 9999,
                      format: (index) => (index + 1).toString().padLeft(4, '0'),
                      onChanged: (_) => _updateDays(),
                    ),
                    ArgsTimeWheel(
                      'argsTimeMonth'.tr(),
                      date.month,
                      count: 12,
                      format: (index) => _pad(index + 1),
                      onChanged: (_) => _updateDays(),
                    ),
                    ArgsTimeWheel(
                      'argsTimeDay'.tr(),
                      _days,
                      count: _dayCount,
                      format: (index) => _pad(index + 1),
                    ),
                  ],
                  if (widget.isDuration) ...[
                    ArgsTimeWheel(
                      'argsTimeSign'.tr(),
                      _sign,
                      count: 2,
                      format: (index) => index == 0 ? '+' : '\u2212',
                    ),
                    ArgsTimeWheel('argsTimeDays'.tr(), _days),
                  ],
                  ArgsTimeWheel('argsTimeHours'.tr(), _hours, count: 24),
                  ArgsTimeWheel('argsTimeMinutes'.tr(), _minutes, count: 60),
                  ArgsTimeWheel('argsTimeSeconds'.tr(), _seconds, count: 60),
                ],
              ),
            ),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              spacing: 8,
              children: [
                if (!widget.isDuration)
                  TextButton(
                    onPressed: _useNow,
                    child: Text('argsTimeUseNow'.tr()),
                  ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('commonCancel'.tr()),
                ),
                FilledButton(
                  onPressed: _confirm,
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

class ArgsTimeWheel extends StatelessWidget {
  const ArgsTimeWheel(
    this.title,
    this.controller, {
    super.key,
    this.count,
    this.format = _pad,
    this.onChanged,
  });

  final String title;
  final FixedExtentScrollController controller;
  final int? count;
  final String Function(int) format;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Text(title, style: theme.textTheme.bodySmall),
          SizedBox(
            height: 132,
            child: Semantics(
              label: title,
              child: CupertinoPicker.builder(
                scrollController: controller,
                itemExtent: 33,
                childCount: count,
                onSelectedItemChanged: onChanged,
                selectionOverlay: DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                itemBuilder: (context, index) {
                  if (index < 0) return null;
                  return Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        format(index),
                        style: AppType.tabular(theme.textTheme.titleMedium!),
                        maxLines: 1,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _pad(int value) => value.toString().padLeft(2, '0');
String _formatClock(int hour, int minute, int second) =>
    '${_pad(hour)}:${_pad(minute)}:${_pad(second)}';

String _formatDate(int year, int month, int day) =>
    '${year.toString().padLeft(4, '0')}-${_pad(month)}-${_pad(day)}';
