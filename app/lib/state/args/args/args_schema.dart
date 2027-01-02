import 'dart:convert';

class ArgsFieldKey {
  const ArgsFieldKey(this.group, this.name);

  final String group;
  final String name;

  @override
  bool operator ==(Object other) =>
      other is ArgsFieldKey && other.group == group && other.name == name;

  @override
  int get hashCode => Object.hash(group, name);

  @override
  String toString() => '$group.$name';
}

class ArgsTaskKey {
  const ArgsTaskKey(this.instanceId, this.task);

  final String instanceId;
  final String task;

  @override
  bool operator ==(Object other) =>
      other is ArgsTaskKey &&
      other.instanceId == instanceId &&
      other.task == task;

  @override
  int get hashCode => Object.hash(instanceId, task);

  @override
  String toString() => '$instanceId/$task';
}

class ArgsDependsCondition {
  const ArgsDependsCondition({
    required this.field,
    required this.op,
    required this.value,
  });

  const ArgsDependsCondition.invalid() : field = '', op = '', value = null;

  final String field;
  final String op;
  final Object? value;

  bool get isInvalid => field.isEmpty || op.isEmpty;

  factory ArgsDependsCondition.fromJson(Map<String, dynamic> raw) {
    final field = raw['field'];
    final op = raw['op'];
    if (field is! String || field.isEmpty || op is! String || op.isEmpty) {
      return const ArgsDependsCondition.invalid();
    }
    return ArgsDependsCondition(field: field, op: op, value: raw['value']);
  }

  @override
  String toString() {
    if (isInvalid) return '?';
    return '$field $op $value';
  }
}

class ArgsConstraints {
  const ArgsConstraints({
    this.minimum,
    this.maximum,
    this.exclusiveMinimum,
    this.exclusiveMaximum,
    this.multipleOf,
    this.minLength,
    this.maxLength,
    this.pattern,
  });

  final num? minimum;
  final num? maximum;
  final num? exclusiveMinimum;
  final num? exclusiveMaximum;
  final num? multipleOf;
  final int? minLength;
  final int? maxLength;
  final String? pattern;

  factory ArgsConstraints.fromJson(Map<String, dynamic> raw) {
    var minimum = _num(raw['minimum']);
    var maximum = _num(raw['maximum']);
    var exclusiveMinimum = _num(raw['exclusiveMinimum']);
    var exclusiveMaximum = _num(raw['exclusiveMaximum']);
    if (raw['exclusiveMinimum'] == true && minimum != null) {
      exclusiveMinimum = minimum;
      minimum = null;
    }
    if (raw['exclusiveMaximum'] == true && maximum != null) {
      exclusiveMaximum = maximum;
      maximum = null;
    }
    final multipleOf = _num(raw['multipleOf']);
    final minLength = _int(raw['minLength']);
    final maxLength = _int(raw['maxLength']);
    final pattern = raw['pattern'] is String ? raw['pattern'] as String : null;
    return ArgsConstraints(
      minimum: minimum,
      maximum: maximum,
      exclusiveMinimum: exclusiveMinimum,
      exclusiveMaximum: exclusiveMaximum,
      multipleOf: multipleOf,
      minLength: minLength,
      maxLength: maxLength,
      pattern: pattern,
    );
  }
}

class ArgsOptionSchema {
  const ArgsOptionSchema({
    required this.value,
    required this.title,
    required this.description,
    required this.icon,
    required this.hidden,
    required this.readOnly,
    required this.alias,
  });

  final Object? value;
  final String title;
  final String? description;
  final String? icon;
  final bool hidden;
  final bool readOnly;
  final String? alias;
}

class ArgsFieldSchema {
  const ArgsFieldSchema({
    required this.group,
    required this.name,
    required this.type,
    required this.input,
    required this.rawType,
    required this.rawInput,
    required this.title,
    required this.description,
    required this.icon,
    required this.hidden,
    required this.readOnly,
    required this.writeOnly,
    required this.depends,
    required this.defaultValue,
    required this.required,
    required this.constraints,
    required this.options,
    required this.raw,
  });

  final String group;
  final String name;
  final String type;
  final String? input;
  final String? rawType;
  final String? rawInput;
  final String title;
  final String? description;
  final String? icon;
  final bool hidden;
  final bool readOnly;
  final bool writeOnly;
  final List<ArgsDependsCondition> depends;
  final Object? defaultValue;
  final bool required;
  final ArgsConstraints constraints;
  final List<ArgsOptionSchema> options;
  final Map<String, dynamic> raw;

  ArgsFieldKey get key => ArgsFieldKey(group, name);
  bool get isInteger =>
      (type == 'Input' && input == 'int') ||
      (type == 'Slider' && input == 'int');
  bool get isFloat =>
      (type == 'Input' && input == 'float') ||
      (type == 'Slider' && input == 'float');
  bool get isSecret => input == 'secret_str';
  bool get canTransferInGroup =>
      !hidden && !readOnly && !writeOnly && !isSecret;

  factory ArgsFieldSchema.fromJson({
    required String group,
    required String name,
    required Map<String, dynamic> raw,
    required Set<String> requiredFields,
    required Map<String, dynamic> definitions,
  }) {
    final fieldRaw = _resolveFieldRef(raw, definitions);
    final rawType = fieldRaw['type'] is String
        ? fieldRaw['type'] as String
        : null;
    final rawInput = fieldRaw['input'] is String
        ? fieldRaw['input'] as String
        : null;
    final type = rawType ?? '';
    final title = fieldRaw['title'] is String
        ? fieldRaw['title'] as String
        : name;
    final description = fieldRaw['description'] is String
        ? fieldRaw['description'] as String
        : null;
    final icon = fieldRaw['icon'] is String ? fieldRaw['icon'] as String : null;
    final depends = _parseDepends(fieldRaw['depends']);
    final options = _parseOptions(type, fieldRaw);
    return ArgsFieldSchema(
      group: group,
      name: name,
      type: type,
      input: rawInput,
      rawType: rawType,
      rawInput: rawInput,
      title: title,
      description: description,
      icon: icon,
      hidden: fieldRaw['hide'] == true,
      readOnly: fieldRaw['readOnly'] == true,
      writeOnly: fieldRaw['writeOnly'] == true,
      depends: depends,
      defaultValue: fieldRaw['default'],
      required: requiredFields.contains(name),
      constraints: ArgsConstraints.fromJson(fieldRaw),
      options: options,
      raw: Map<String, dynamic>.unmodifiable(fieldRaw),
    );
  }
}

class ArgsGroupSchema {
  const ArgsGroupSchema({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.fields,
  });

  final String id;
  final String title;
  final String? description;
  final String? icon;
  final List<ArgsFieldSchema> fields;

  factory ArgsGroupSchema.fromJson(
    String id,
    Map<String, dynamic> raw,
    Map<String, dynamic> definitions,
  ) {
    final resolved = _resolve(raw, definitions);
    final properties = resolved['properties'];
    final requiredFields = <String>{};
    final required = resolved['required'];
    if (required is List) {
      for (final name in required) {
        if (name is String) requiredFields.add(name);
      }
    }
    final fields = <ArgsFieldSchema>[];
    if (properties is Map<String, dynamic>) {
      for (final entry in properties.entries) {
        final fieldRaw = entry.value;
        if (fieldRaw is! Map<String, dynamic>) continue;
        fields.add(
          ArgsFieldSchema.fromJson(
            group: id,
            name: entry.key,
            raw: fieldRaw,
            requiredFields: requiredFields,
            definitions: definitions,
          ),
        );
      }
    }
    final titleRaw = raw['title'] ?? resolved['title'] ?? id;
    final descriptionRaw = raw['description'] ?? resolved['description'];
    final iconRaw = raw['icon'] ?? resolved['icon'];
    return ArgsGroupSchema(
      id: id,
      title: titleRaw is String ? titleRaw : id,
      description: descriptionRaw is String ? descriptionRaw : null,
      icon: iconRaw is String ? iconRaw : null,
      fields: fields,
    );
  }
}

class ArgsCardSchema {
  const ArgsCardSchema({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.tasks,
  });

  final String id;
  final String title;
  final String? description;
  final String? icon;
  final List<String> tasks;

  factory ArgsCardSchema.fromJson(String id, Map<String, dynamic> raw) {
    final titleRaw = raw['title'];
    final descriptionRaw = raw['description'];
    final iconRaw = raw['icon'];
    final tasksRaw = raw['tasks'];
    return ArgsCardSchema(
      id: id,
      title: titleRaw is String && titleRaw.isNotEmpty ? titleRaw : id,
      description: descriptionRaw is String ? descriptionRaw : null,
      icon: iconRaw is String ? iconRaw : null,
      tasks: [
        if (tasksRaw is List)
          for (final task in tasksRaw)
            if (task is String) task,
      ],
    );
  }
}

class ArgsFixture {
  const ArgsFixture({
    required this.version,
    required this.task,
    required this.groups,
    required this.values,
    required this.cards,
  });

  final int version;
  final String task;
  final List<ArgsGroupSchema> groups;
  final Map<String, Map<String, Object?>> values;
  final List<ArgsCardSchema> cards;

  Iterable<ArgsFieldSchema> get fields =>
      groups.expand((group) => group.fields);

  int get fieldCount =>
      groups.fold(0, (count, group) => count + group.fields.length);

  factory ArgsFixture.parse(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('args fixture must be a JSON object');
    }
    final version = decoded['version'];
    if (version != 1) {
      throw FormatException('unsupported args fixture version: $version');
    }
    final task = decoded['task'];
    if (task is! String || task.isEmpty) {
      throw const FormatException('args fixture task must be a string');
    }
    final schema = decoded['schema'];
    if (schema is! Map<String, dynamic>) {
      throw const FormatException('args fixture schema must be an object');
    }
    final values = decoded['values'];
    if (values is! Map<String, dynamic>) {
      throw const FormatException('args fixture values must be an object');
    }
    final taskValues = values[task];
    if (taskValues is! Map<String, dynamic>) {
      throw FormatException('args fixture values must contain task $task');
    }
    final definitionsRaw = schema[r'$defs'] ?? schema['definitions'];
    final definitions = definitionsRaw is Map<String, dynamic>
        ? definitionsRaw
        : const <String, dynamic>{};
    final properties = schema['properties'];
    if (properties is! Map<String, dynamic>) {
      throw const FormatException('args fixture schema has no groups');
    }
    final parsedValues = <String, Map<String, Object?>>{};
    final dynamicIndices = <String, Set<int>>{};
    for (final entry in taskValues.entries) {
      final groupValues = entry.value;
      if (groupValues is! Map<String, dynamic>) {
        throw FormatException(
          'args fixture group ${entry.key} must be an object',
        );
      }
      final address = entry.key;
      final separator = address.lastIndexOf('@');
      if (separator > 0) {
        final index = int.tryParse(address.substring(separator + 1));
        if (index == null || index < 0) {
          throw FormatException(
            'args fixture dynamic group $address has an invalid index',
          );
        }
        dynamicIndices
            .putIfAbsent(address.substring(0, separator), () => <int>{})
            .add(index);
      }
      parsedValues[address] = Map<String, Object?>.from(groupValues);
    }
    final groups = <ArgsGroupSchema>[];
    for (final entry in properties.entries) {
      final raw = entry.value;
      if (raw is! Map<String, dynamic>) {
        throw FormatException('args fixture group ${entry.key} is invalid');
      }
      final resolved = _resolve(raw, definitions);
      if (resolved['type'] != 'array') {
        groups.add(ArgsGroupSchema.fromJson(entry.key, raw, definitions));
        continue;
      }
      final items = resolved['items'] ?? raw['items'];
      if (items is! Map<String, dynamic>) {
        throw FormatException(
          'args fixture dynamic group ${entry.key} has no item schema',
        );
      }
      final title = raw['title'] ?? resolved['title'];
      final baseTitle = title is String && title.isNotEmpty ? title : entry.key;
      final description = raw['description'] ?? resolved['description'];
      final icon = raw['icon'] ?? resolved['icon'];
      final indices = (dynamicIndices[entry.key] ?? const <int>{}).toList()
        ..sort();
      for (final index in indices) {
        final address = '${entry.key}@$index';
        final instance = ArgsGroupSchema.fromJson(address, items, definitions);
        groups.add(
          ArgsGroupSchema(
            id: address,
            title: '$baseTitle #${index + 1}',
            description: description is String
                ? description
                : instance.description,
            icon: icon is String ? icon : instance.icon,
            fields: instance.fields,
          ),
        );
      }
    }
    final cards = <ArgsCardSchema>[];
    final cardsRaw = decoded['cards'];
    if (cardsRaw is Map<String, dynamic>) {
      for (final entry in cardsRaw.entries) {
        final cardRaw = entry.value;
        if (cardRaw is Map<String, dynamic>) {
          cards.add(ArgsCardSchema.fromJson(entry.key, cardRaw));
        }
      }
    }
    return ArgsFixture(
      version: 1,
      task: task,
      groups: groups,
      values: parsedValues,
      cards: cards,
    );
  }
}

String formatArgsNumber(num value) {
  if (value is int) return value.toString();
  final text = value.toString();
  return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
}

bool argsValueEquals(Object? first, Object? second) {
  if (first is num && second is num) {
    return first.runtimeType == second.runtimeType && first == second;
  }
  if (first is List && second is List) {
    if (first.length != second.length) return false;
    for (var index = 0; index < first.length; index++) {
      if (!argsValueEquals(first[index], second[index])) return false;
    }
    return true;
  }
  if (first is Map && second is Map) {
    if (first.length != second.length) return false;
    for (final entry in first.entries) {
      if (!second.containsKey(entry.key)) return false;
      if (!argsValueEquals(entry.value, second[entry.key])) return false;
    }
    return true;
  }
  return first == second;
}

List<ArgsDependsCondition> _parseDepends(Object? raw) {
  if (raw is! List || raw.isEmpty) return const [];
  return [
    for (final item in raw)
      if (item is Map<String, dynamic>)
        ArgsDependsCondition.fromJson(item)
      else
        const ArgsDependsCondition.invalid(),
  ];
}

Map<String, dynamic> _resolve(
  Map<String, dynamic> node,
  Map<String, dynamic> definitions,
) {
  final ref = node[r'$ref'];
  if (ref is String) {
    final target = definitions[ref.split('/').last];
    if (target is Map<String, dynamic>) return target;
  }
  return node;
}

Map<String, dynamic> _resolveFieldRef(
  Map<String, dynamic> raw,
  Map<String, dynamic> definitions,
) {
  final ref = raw[r'$ref'];
  if (ref is String) {
    final target = definitions[ref.split('/').last];
    if (target is Map<String, dynamic>) {
      return {...target, ...raw};
    }
  }
  return raw;
}

List<ArgsOptionSchema> _parseOptions(String type, Map<String, dynamic> raw) {
  if (type == 'Option') {
    final members = raw['oneOf'];
    if (members is List) {
      return [
        for (final member in members)
          if (member is Map<String, dynamic>) _parseOption(member),
      ];
    }
  }
  if (type == 'Options') {
    final items = raw['items'];
    if (items is Map<String, dynamic>) {
      final members = items['oneOf'];
      if (members is List) {
        return [
          for (final member in members)
            if (member is Map<String, dynamic>) _parseOption(member),
        ];
      }
    }
  }
  return const [];
}

ArgsOptionSchema _parseOption(Map<String, dynamic> member) {
  final value = member.containsKey('const')
      ? member['const']
      : member['default'];
  final title = member['title'] is String
      ? member['title'] as String
      : value?.toString() ?? '';
  return ArgsOptionSchema(
    value: value,
    title: title,
    description: member['description'] is String
        ? member['description'] as String
        : null,
    icon: member['icon'] is String ? member['icon'] as String : null,
    hidden: member['hide'] == true,
    readOnly: member['readOnly'] == true,
    alias: member['alias'] is String ? member['alias'] as String : null,
  );
}

num? _num(Object? value) => value is num ? value : null;

int? _int(Object? value) => value is int ? value : null;
