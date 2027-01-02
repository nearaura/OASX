import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/state/args/tasks/args_task_controller.dart';
import 'package:oasx/state/args/tasks/args_task_state.dart';

export 'package:oasx/state/args/args/args_data_source_provider.dart';

final argsTaskProvider =
    NotifierProvider.family<ArgsTaskController, ArgsTaskState, ArgsTaskKey>(
      ArgsTaskController.new,
    );
