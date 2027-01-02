import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/args/args/args_data_source.dart';
import 'package:oasx/state/args/args/args_data_source_provider.dart';
import 'package:oasx/state/args/args/args_operation_result.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/state/args/args/args_validator.dart';
import 'package:oasx/state/args/groups/args_field_state.dart';
import 'package:oasx/state/args/groups/args_group_state.dart';
import 'package:oasx/state/args/tasks/args_task_state.dart';

class ArgsTaskController extends Notifier<ArgsTaskState> {
  ArgsTaskController(this.key);

  final ArgsTaskKey key;

  ArgsDataSource get _dataSource => ref.read(argsDataSourceProvider);

  @override
  ArgsTaskState build() => ArgsTaskState.loading(key: key);

  Future<void> load() async {
    state = ArgsTaskState.loading(key: key);
    try {
      final snapshot = await _dataSource.load(key);
      if (!ref.mounted) return;
      _applySnapshot(snapshot, 0);
    } on Object catch (error) {
      if (!ref.mounted) return;
      state = ArgsTaskState.failed(key: key, error: error);
    }
  }

  int edit(ArgsFieldKey fieldKey, Object? value) {
    final schema = state.fieldSchema(fieldKey);
    final fieldState = state.fieldState(fieldKey);
    if (schema == null || fieldState == null || schema.readOnly) {
      return state.nextRevision;
    }
    final revision = state.nextRevision + 1;
    final error = ArgsValidator.validate(schema, value);
    _replaceField(
      fieldKey,
      fieldState.copyWith(
        draft: _copy(value),
        draftVersion: revision,
        error: error,
      ),
    );
    state = state.copyWith(nextRevision: revision);
    return revision;
  }

  Future<ArgsOperationResult?> submitField(ArgsFieldKey fieldKey) async {
    final schema = state.fieldSchema(fieldKey);
    final fieldState = state.fieldState(fieldKey);
    if (schema == null || fieldState == null || schema.readOnly) return null;
    final validation = ArgsValidator.validate(schema, fieldState.draft);
    if (validation != null) {
      _replaceField(fieldKey, fieldState.copyWith(error: validation));
      return null;
    }
    final version = fieldState.draftVersion;
    if (version <= state.appliedResponseVersion) return null;
    if (fieldState.pendingVersion == version) return null;
    _replaceField(
      fieldKey,
      fieldState.copyWith(pendingVersion: version, error: null),
    );
    try {
      final result = await _dataSource.set(
        key: key,
        field: fieldKey,
        value: _copy(fieldState.draft),
      );
      if (!ref.mounted) return result;
      if (result.ok) {
        final snapshot = result.snapshot;
        if (snapshot == null) {
          const failed = ArgsOperationResult.failure();
          _completeFailure(fieldKey, version, failed);
          return failed;
        }
        _applySnapshot(
          snapshot,
          version,
          postEdit: result.postEdit,
          echoKey: fieldKey,
        );
      } else {
        _completeFailure(fieldKey, version, result);
      }
      return result;
    } on Object catch (_) {
      if (!ref.mounted) return const ArgsOperationResult.failure();
      const failed = ArgsOperationResult.failure();
      _completeFailure(fieldKey, version, failed);
      return failed;
    }
  }

  Future<ArgsOperationResult> resetField(ArgsFieldKey fieldKey) async {
    final version = _beginAction();
    try {
      final result = await _dataSource.resetField(key: key, field: fieldKey);
      if (!ref.mounted) return result;
      _applyResult(result, version);
      return result;
    } on Object catch (_) {
      return const ArgsOperationResult.failure();
    }
  }

  Map<String, Object?> exportGroup(String group) {
    final schema = state.groupState(group)?.schema;
    return {
      if (schema != null)
        for (final field in schema.fields)
          if (field.canTransferInGroup)
            field.name: state.confirmedValue(field.key),
    };
  }

  Future<ArgsOperationResult> importGroup(
    String group,
    Map<String, Object?> values,
  ) async {
    final schema = state.groupState(group)?.schema;
    if (schema == null || values.isEmpty) {
      return const ArgsOperationResult.failure();
    }
    final allowed = {
      for (final field in schema.fields)
        if (field.canTransferInGroup) field.name: field,
    };
    final changes = <String, Object?>{};
    for (final entry in values.entries) {
      final field = allowed[entry.key];
      final value = entry.value;
      if (field == null ||
          ((field.isInteger || field.isFloat) && value is String) ||
          ArgsValidator.validate(field, value) != null) {
        return ArgsOperationResult.validationFailure(
          ArgsValidationError('argsGroupImportInvalidField', {
            'field': entry.key,
          }),
        );
      }
      changes[entry.key] = field.isInteger && value is num
          ? value.toInt()
          : value;
    }

    final version = _beginAction();
    try {
      final result = await _dataSource.setGroup(
        key: key,
        group: group,
        values: changes,
      );
      if (!ref.mounted) return result;
      _applyResult(
        result,
        version,
        affectedFields: {
          for (final name in changes.keys) ArgsFieldKey(group, name),
        },
      );
      return result;
    } on Object catch (_) {
      return const ArgsOperationResult.failure();
    }
  }

  Future<ArgsOperationResult> resetGroup(String group) async {
    final fields = state.groupState(group)?.fields.keys.toSet();
    final version = _beginAction();
    try {
      final result = await _dataSource.resetGroup(key: key, group: group);
      if (!ref.mounted) return result;
      _applyResult(result, version, affectedFields: fields);
      return result;
    } on Object catch (_) {
      return const ArgsOperationResult.failure();
    }
  }

  void setGroupCollapsed(String group, bool collapsed) {
    final index = state.groups.indexWhere((item) => item.schema.id == group);
    if (index < 0) return;
    final groups = [...state.groups];
    final current = groups[index];
    if (current.collapsed == collapsed) return;
    groups[index] = current.copyWith(collapsed: collapsed);
    state = state.copyWith(groups: groups);
  }

  int _beginAction() {
    final revision = state.nextRevision + 1;
    state = state.copyWith(nextRevision: revision);
    return revision;
  }

  void _applyResult(
    ArgsOperationResult result,
    int version, {
    Set<ArgsFieldKey>? affectedFields,
  }) {
    if (!result.ok) return;
    final snapshot = result.snapshot;
    if (snapshot == null) return;
    _applySnapshot(
      snapshot,
      version,
      postEdit: result.postEdit,
      affectedFields: affectedFields,
    );
  }

  void _completeFailure(
    ArgsFieldKey fieldKey,
    int version,
    ArgsOperationResult result,
  ) {
    final current = state;
    final field = current.fieldState(fieldKey);
    if (field == null) return;
    final pending = field.pendingVersion;
    final sameRequest = pending == version;
    final currentDraft = field.draftVersion == version;
    final error = result.cancelled
        ? field.error
        : currentDraft
        ? (result.error ??
              ArgsValidationError(result.messageKey ?? 'argsOperationFailed'))
        : field.error;
    _replaceField(
      fieldKey,
      field.copyWith(
        pendingVersion: sameRequest ? null : pending,
        error: error,
      ),
    );
  }

  void _replaceField(ArgsFieldKey fieldKey, ArgsFieldState field) {
    final groupIndex = state.groups.indexWhere(
      (group) => group.schema.id == fieldKey.group,
    );
    if (groupIndex < 0) return;
    final groups = [...state.groups];
    final group = groups[groupIndex];
    groups[groupIndex] = group.copyWith(
      fields: {...group.fields, fieldKey: field},
    );
    state = state.copyWith(groups: groups);
  }

  void _applySnapshot(
    ArgsTaskSnapshot snapshot,
    int responseVersion, {
    Map<ArgsFieldKey, Object?> postEdit = const {},
    ArgsFieldKey? echoKey,
    Set<ArgsFieldKey>? affectedFields,
  }) {
    final current = state;
    if (responseVersion < current.appliedResponseVersion) return;

    final values = _copyValues(snapshot.values);
    for (final entry in postEdit.entries) {
      if (entry.key == echoKey) continue;
      values.putIfAbsent(entry.key.group, () => {})[entry.key.name] = _copy(
        entry.value,
      );
    }

    final groups = <ArgsGroupState>[];
    var nextRevision = current.nextRevision;
    for (final groupSchema in snapshot.groups) {
      final oldGroup = current.groupState(groupSchema.id);
      final fields = <ArgsFieldKey, ArgsFieldState>{};
      for (final fieldSchema in groupSchema.fields) {
        final key = fieldSchema.key;
        final old = current.fieldState(key);
        final serverValue = fieldSchema.writeOnly
            ? null
            : _copy(values[key.group]?[key.name]);
        var draft = fieldSchema.writeOnly ? null : _copy(serverValue);
        var draftVersion = responseVersion;
        int? pendingVersion;
        ArgsValidationError? error;

        if (old != null && old.draftVersion > responseVersion) {
          draft = old.draft;
          draftVersion = old.draftVersion;
          error = old.error;
        } else if (old != null &&
            affectedFields != null &&
            !affectedFields.contains(key) &&
            old.pendingVersion == null &&
            (old.error != null ||
                old.draftVersion > current.appliedResponseVersion)) {
          draft = old.draft;
          draftVersion = ++nextRevision;
          error = old.error;
        }
        if (old?.pendingVersion case final pending?) {
          if (pending > responseVersion) pendingVersion = pending;
        }

        fields[key] = ArgsFieldState(
          confirmed: fieldSchema.writeOnly ? null : serverValue,
          draft: draft,
          draftVersion: draftVersion,
          pendingVersion: pendingVersion,
          error: error,
        );
      }
      groups.add(
        ArgsGroupState(
          schema: groupSchema,
          fields: fields,
          collapsed: oldGroup?.collapsed ?? false,
        ),
      );
    }

    final hasFields = groups.any((group) => group.fields.isNotEmpty);
    state = current.copyWith(
      phase: hasFields ? ArgsTaskPhase.ready : ArgsTaskPhase.empty,
      groups: groups,
      error: null,
      nextRevision: nextRevision,
      appliedResponseVersion: responseVersion,
    );
  }

  static Map<String, Map<String, Object?>> _copyValues(
    Map<String, Map<String, Object?>> source,
  ) {
    return {
      for (final group in source.entries)
        group.key: {
          for (final field in group.value.entries)
            field.key: _copy(field.value),
        },
    };
  }

  static Object? _copy(Object? value) {
    if (value is List) return [for (final item in value) _copy(item)];
    if (value is Map) {
      return {
        for (final entry in value.entries)
          entry.key.toString(): _copy(entry.value),
      };
    }
    return value;
  }
}
