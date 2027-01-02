import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/state/args/args/args_validator.dart';

enum ArgsOperationOutcome { success, validationFailure, failure, cancelled }

class ArgsTaskSnapshot {
  const ArgsTaskSnapshot({
    required this.task,
    required this.groups,
    required this.values,
  });

  final String task;
  final List<ArgsGroupSchema> groups;
  final Map<String, Map<String, Object?>> values;

  Object? valueFor(ArgsFieldKey key) => values[key.group]?[key.name];
}

class ArgsOperationResult {
  const ArgsOperationResult.success({
    required ArgsTaskSnapshot this.snapshot,
    Map<ArgsFieldKey, Object?> postEdit = const {},
  }) : outcome = ArgsOperationOutcome.success,
       error = null,
       messageKey = null,
       postEdit = postEdit;

  const ArgsOperationResult.validationFailure(ArgsValidationError this.error)
    : outcome = ArgsOperationOutcome.validationFailure,
      snapshot = null,
      messageKey = null,
      postEdit = const {};

  const ArgsOperationResult.failure({
    this.messageKey = 'argsOperationFailed',
    this.error,
  }) : outcome = ArgsOperationOutcome.failure,
       snapshot = null,
       postEdit = const {};

  const ArgsOperationResult.cancelled()
    : outcome = ArgsOperationOutcome.cancelled,
      snapshot = null,
      error = null,
      messageKey = null,
      postEdit = const {};

  final ArgsOperationOutcome outcome;
  final ArgsTaskSnapshot? snapshot;
  final ArgsValidationError? error;
  final String? messageKey;
  final Map<ArgsFieldKey, Object?> postEdit;

  bool get ok => outcome == ArgsOperationOutcome.success;

  bool get cancelled => outcome == ArgsOperationOutcome.cancelled;
}
