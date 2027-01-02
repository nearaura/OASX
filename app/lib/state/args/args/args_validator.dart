import 'dart:math' as math;

import 'package:oasx/state/args/args/args_cron_expression.dart';
import 'package:oasx/state/args/args/args_schema.dart';

class ArgsValidationError {
  const ArgsValidationError(this.key, [this.params = const {}]);

  final String key;
  final Map<String, String> params;
}

class ArgsValidator {
  const ArgsValidator._();

  static ArgsValidationError? validate(ArgsFieldSchema field, Object? value) {
    if (field.required && _isMissing(value)) {
      return const ArgsValidationError('argsErrorRequired');
    }
    switch (field.type) {
      case 'Input':
        switch (field.input) {
          case 'int':
            return _validateNumeric(field, value, integer: true);
          case 'float':
            return _validateNumeric(field, value, integer: false);
          case 'str':
          case 'secret_str':
          case 'file':
          case 'path':
            return _validateString(field, value);
          default:
            return null;
        }
      case 'InputArea':
        if (field.input == 'str' || field.input == 'secret_str') {
          return _validateString(field, value);
        }
        return null;
      case 'Slider':
        return _validateNumeric(field, value, integer: field.input == 'int');
      case 'Switch':
      case 'Button':
        if (value == null && !field.required) return null;
        return value is bool
            ? null
            : const ArgsValidationError('argsErrorInvalidValue');
      case 'Option':
        return _validateOption(field, value);
      case 'Options':
        return _validateOptions(field, value);
      case 'Time':
        return _validateTime(value);
      case 'TimeDelta':
        return _validateTimeDelta(value);
      case 'DateTime':
        return _validateDateTime(value);
      case 'Cron':
        return _validateCron(value);
      default:
        return null;
    }
  }

  static ArgsValidationError? _validateNumeric(
    ArgsFieldSchema field,
    Object? value, {
    required bool integer,
  }) {
    if (value == null) return null;
    final parsed = _coerceNumber(value, integer: integer);
    if (parsed == null || (parsed is double && !parsed.isFinite)) {
      return ArgsValidationError(
        integer ? 'argsErrorInvalidInteger' : 'argsErrorInvalidNumber',
      );
    }
    final constraints = field.constraints;
    if (constraints.minimum case final minimum?) {
      if (parsed < minimum) {
        return ArgsValidationError('argsErrorMinimum', {
          'value': formatArgsNumber(minimum),
        });
      }
    }
    if (constraints.exclusiveMinimum case final minimum?) {
      if (parsed <= minimum) {
        return ArgsValidationError('argsErrorExclusiveMinimum', {
          'value': formatArgsNumber(minimum),
        });
      }
    }
    if (constraints.maximum case final maximum?) {
      if (parsed > maximum) {
        return ArgsValidationError('argsErrorMaximum', {
          'value': formatArgsNumber(maximum),
        });
      }
    }
    if (constraints.exclusiveMaximum case final maximum?) {
      if (parsed >= maximum) {
        return ArgsValidationError('argsErrorExclusiveMaximum', {
          'value': formatArgsNumber(maximum),
        });
      }
    }
    final step = constraints.multipleOf;
    if (step != null && step > 0) {
      final ratio = parsed / step;
      final tolerance = math.max(1, ratio.abs()) * 1e-9;
      if ((ratio - ratio.roundToDouble()).abs() > tolerance) {
        return ArgsValidationError('argsErrorMultipleOf', {
          'value': formatArgsNumber(step),
        });
      }
    }
    return null;
  }

  static num? _coerceNumber(Object? value, {required bool integer}) {
    if (value is String) {
      final text = value.trim();
      return integer ? int.tryParse(text) : double.tryParse(text);
    }
    if (integer) {
      if (value is int) return value;
      if (value is double && value.isFinite && value == value.roundToDouble()) {
        return value.toInt();
      }
      return null;
    }
    return value is num ? value : null;
  }

  static ArgsValidationError? _validateString(
    ArgsFieldSchema field,
    Object? value,
  ) {
    if (value == null) return null;
    if (value is! String) {
      return const ArgsValidationError('argsErrorInvalidValue');
    }
    final constraints = field.constraints;
    final length = value.runes.length;
    if (constraints.minLength case final minimum?) {
      if (length < minimum) {
        return ArgsValidationError('argsErrorMinLength', {'value': '$minimum'});
      }
    }
    if (constraints.maxLength case final maximum?) {
      if (length > maximum) {
        return ArgsValidationError('argsErrorMaxLength', {'value': '$maximum'});
      }
    }
    final pattern = constraints.pattern;
    if (pattern != null && pattern.isNotEmpty) {
      try {
        if (!RegExp(pattern).hasMatch(value)) {
          return const ArgsValidationError('argsErrorPattern');
        }
      } on FormatException {
        return null;
      }
    }
    return null;
  }

  static ArgsValidationError? _validateOption(
    ArgsFieldSchema field,
    Object? value,
  ) {
    if (value == null) return null;
    final valid = field.options.any(
      (option) => argsValueEquals(option.value, value),
    );
    return valid ? null : const ArgsValidationError('argsErrorInvalidOption');
  }

  static ArgsValidationError? _validateOptions(
    ArgsFieldSchema field,
    Object? value,
  ) {
    if (value == null) return null;
    if (value is! List) {
      return const ArgsValidationError('argsErrorInvalidValue');
    }
    for (final item in value) {
      final valid = field.options.any(
        (option) => argsValueEquals(option.value, item),
      );
      if (!valid) {
        return const ArgsValidationError('argsErrorInvalidOption');
      }
    }
    return null;
  }

  static ArgsValidationError? _validateTime(Object? value) {
    if (value == null) return null;
    if (value is! String) {
      return const ArgsValidationError('argsErrorInvalidValue');
    }
    final match = RegExp(r'^([01]\d|2[0-3]):[0-5]\d(:[0-5]\d)?$')
        .hasMatch(value);
    return match ? null : const ArgsValidationError('argsErrorInvalidTime');
  }

  static ArgsValidationError? _validateTimeDelta(Object? value) {
    if (value == null) return null;
    if (value is! String) {
      return const ArgsValidationError('argsErrorInvalidValue');
    }
    final match = RegExp(r'^[+-]?\d+ ([01]\d|2[0-3]):[0-5]\d:[0-5]\d$')
        .hasMatch(value);
    return match
        ? null
        : const ArgsValidationError('argsErrorInvalidTimeDelta');
  }

  static ArgsValidationError? _validateDateTime(Object? value) {
    if (value == null) return null;
    if (value is! String) {
      return const ArgsValidationError('argsErrorInvalidValue');
    }
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2}) (\d{2}):(\d{2}):(\d{2})$')
        .firstMatch(value);
    if (match == null) {
      return const ArgsValidationError('argsErrorInvalidDateTime');
    }
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final hour = int.parse(match.group(4)!);
    final minute = int.parse(match.group(5)!);
    final second = int.parse(match.group(6)!);
    final parsed = DateTime(year, month, day, hour, minute, second);
    final valid =
        parsed.year == year &&
        parsed.month == month &&
        parsed.day == day &&
        parsed.hour == hour &&
        parsed.minute == minute &&
        parsed.second == second;
    return valid ? null : const ArgsValidationError('argsErrorInvalidDateTime');
  }

  static ArgsValidationError? _validateCron(Object? value) {
    if (value == null) return null;
    if (value is! String) {
      return const ArgsValidationError('argsErrorInvalidValue');
    }
    return ArgsCronExpression.tryParse(value) == null
        ? const ArgsValidationError('argsErrorInvalidCron')
        : null;
  }

  static bool _isMissing(Object? value) {
    if (value == null) return true;
    if (value is String) return value.isEmpty;
    if (value is List) return value.isEmpty;
    return false;
  }
}
