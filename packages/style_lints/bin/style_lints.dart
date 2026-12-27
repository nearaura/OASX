import 'dart:io';

import 'package:style_lints/src/cli/runner.dart';

Future<void> main(List<String> args) async {
  exitCode = await runStyleLintsCli(args);
}
