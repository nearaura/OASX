import 'package:oasx/state/args/args/args_operation_result.dart';
import 'package:oasx/state/args/args/args_schema.dart';

abstract interface class ArgsDataSource {
  Future<ArgsTaskSnapshot> load(ArgsTaskKey key);

  Future<ArgsOperationResult> set({
    required ArgsTaskKey key,
    required ArgsFieldKey field,
    required Object? value,
  });

  Future<ArgsOperationResult> setGroup({
    required ArgsTaskKey key,
    required String group,
    required Map<String, Object?> values,
  });

  Future<ArgsOperationResult> resetField({
    required ArgsTaskKey key,
    required ArgsFieldKey field,
  });

  Future<ArgsOperationResult> resetGroup({
    required ArgsTaskKey key,
    required String group,
  });
}
