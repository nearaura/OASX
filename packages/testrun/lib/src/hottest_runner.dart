// Runs a chosen set of test files with the vendored hottest runner.
//
// hottest (Apache-2.0, see LICENSE-hottest) is embedded under
// lib/src/hottest; only its public entry points are used here. The runner
// takes the file list testrun selected, so hottest's warm workers and
// incremental compile apply to exactly those files.
import 'dart:io';

import 'package:testrun/src/hottest/cli/hottest.dart' show usage;
import 'package:testrun/src/hottest/cli/options.dart';
import 'package:testrun/src/hottest/cli/run_once.dart';

/// Runs [files] (paths relative to the package root, e.g. `test/a_test.dart`)
/// with hottest. Prints hottest's own output. Returns its exit code.
///
/// [extraArgs] are hottest options such as `--workers`, `--name` or
/// `--file-reporter json:<path>`; pass them through from the command line.
Future<int> runFilesWithHottest(
  List<String> files, {
  List<String> extraArgs = const <String>[],
}) async {
  final options = Options.parse(<String>[...extraArgs, ...files]);
  if (options.watch) {
    throw StateError('testrun does not support --watch.');
  }
  if (options.help || options.version) {
    // Options.parse handles these; printing is the caller's concern.
    throw StateError('testrun does not support --help/--version here.');
  }
  return runOnce(options);
}

/// Whether the given arguments are a hottest help/version request.
bool hottestHelpRequested(List<String> args) =>
    args.any((String a) => a == '-h' || a == '--help' || a == '--version');

/// Prints hottest's usage text.
void printHottestUsage() {
  stdout.write(usage);
}
