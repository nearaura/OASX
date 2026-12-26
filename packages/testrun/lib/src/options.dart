final class RunnerOptions {
  RunnerOptions({
    required this.noCache,
    required this.dryRun,
    required this.store,
    required this.testArgs,
    required this.hottestArgs,
  });

  /// `dart run testrun [--no-cache|--cache] [--dry-run] [--store DIR]
  /// [--workers N] [-- <test args>]`.
  ///
  /// `--workers N` (or any hottest option given before `--`) is passed to
  /// hottest. With `CI` set the cache is off unless `--cache` asks for it:
  /// the hash doesn't cover flaky tests. Test args after `--` (for
  /// `flutter test`) also turn the cache off: a cached file would silently
  /// skip the subset the user asked for. They cannot be combined with
  /// hottest, which has its own `--name`/`--tags` options.
  factory RunnerOptions.parse(
    List<String> args, {
    Map<String, String> environment = const <String, String>{},
  }) {
    final int split = args.indexOf('--');
    final List<String> own = split < 0 ? args : args.sublist(0, split);
    String? valueOf(String flag) {
      final int i = own.indexOf(flag);
      return i < 0 || i + 1 >= own.length ? null : own[i + 1];
    }

    final List<String> testArgs = split < 0
        ? const <String>[]
        : args.sublist(split + 1);
    // Options before `--` are either testrun's own or hottest's. Strip
    // testrun's own; what remains is handed to hottest.
    const testrunOnly = <String>{'--no-cache', '--cache', '--dry-run', '--store'};
    final List<String> hottestArgs = <String>[];
    for (int i = 0; i < own.length; i++) {
      final String a = own[i];
      if (testrunOnly.contains(a)) {
        if (a == '--store') i++;
        continue;
      }
      if (a == '--shards') {
        // elek's shard option is meaningless with hottest's workers.
        i++;
        continue;
      }
      hottestArgs.add(a);
    }
    return RunnerOptions(
      noCache:
          testArgs.isNotEmpty ||
          own.contains('--no-cache') ||
          (environment.containsKey('CI') && !own.contains('--cache')),
      dryRun: own.contains('--dry-run'),
      store: valueOf('--store'),
      testArgs: testArgs,
      hottestArgs: hottestArgs,
    );
  }

  final bool noCache;
  final bool dryRun;
  final String? store;
  final List<String> testArgs;

  /// Options passed straight to hottest (`--workers`, `--name`, ...).
  final List<String> hottestArgs;
}
