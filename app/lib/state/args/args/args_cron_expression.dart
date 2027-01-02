enum ArgsCronRepeat { hourly, daily, weekly, monthly }

class ArgsCronExpression {
  ArgsCronExpression._(this.fields);

  final List<List<int>> fields;

  static const _months = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MAY',
    'JUN',
    'JUL',
    'AUG',
    'SEP',
    'OCT',
    'NOV',
    'DEC',
  ];
  static const _weekdays = ['SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT'];
  static final _space = RegExp(r'\s+');
  static final _number = RegExp(r'^[0-9]+$');

  static ArgsCronExpression? tryParse(String value) {
    final tokens = value.trim().split(_space);
    if (tokens.length != 5) return null;
    final fields = [
      _parseField(tokens[0], 0, 59),
      _parseField(tokens[1], 0, 23),
      _parseField(tokens[2], 1, 31),
      _parseField(tokens[3], 1, 12, names: _months),
      _parseField(tokens[4], 0, 7, names: _weekdays),
    ];
    if (fields.any((field) => field == null)) return null;
    return ArgsCronExpression._([for (final field in fields) field!]);
  }

  static List<int>? _parseField(
    String field,
    int min,
    int max, {
    List<String> names = const [],
  }) {
    final sundayAlias = names == _weekdays;
    int? read(String value) {
      final name = names.indexOf(value.toUpperCase());
      return name >= 0 ? min + name : _parseNumber(value);
    }

    final values = <int>{};
    for (final entry in field.split(',')) {
      final parts = entry.split('/');
      if (parts.length > 2) return null;
      final step = parts.length == 1 ? 1 : _parseNumber(parts[1]);
      if (step == null || step == 0) return null;
      final range = parts.first.split('-');
      if (range.length > 2) return null;
      final wildcard = parts.first == '*';
      final first = wildcard ? min : read(range.first);
      final last = wildcard ? (sundayAlias ? 6 : max) : read(range.last);
      if (first == null ||
          last == null ||
          first < min ||
          last > max ||
          first > last) {
        return null;
      }
      final anchor = sundayAlias && first == 7 ? 0 : first;
      for (var candidate = first; candidate <= last; candidate++) {
        final value = sundayAlias && candidate == 7 ? 0 : candidate;
        if ((value - anchor) % step == 0) values.add(value);
      }
    }
    return values.toList()..sort();
  }

  static int? _parseNumber(String value) =>
      _number.hasMatch(value) ? int.tryParse(value) : null;

  bool isUnrestricted(int field) =>
      fields[field].length == const [60, 24, 31, 12, 7][field];

  ArgsCronRepeat? get basicRepeat {
    if (fields[0].length != 1 || !isUnrestricted(3)) return null;
    final everyDay = isUnrestricted(2);
    final everyWeekday = isUnrestricted(4);
    if (isUnrestricted(1) && everyDay && everyWeekday) {
      return ArgsCronRepeat.hourly;
    }
    if (fields[1].length != 1) return null;
    if (everyDay) {
      return everyWeekday ? ArgsCronRepeat.daily : ArgsCronRepeat.weekly;
    }
    return fields[2].length == 1 && everyWeekday
        ? ArgsCronRepeat.monthly
        : null;
  }
}
