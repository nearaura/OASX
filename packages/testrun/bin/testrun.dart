// Incremental test runner: skips test files whose import closure and inputs
// already passed (a green-hash cache), then runs the rest with hottest's
// warm workers. Run from a package dir; flags in RunnerOptions.parse.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:testrun/src/hash.dart';
import 'package:testrun/src/hottest_runner.dart';
import 'package:testrun/src/options.dart';
import 'package:testrun/src/parity.dart';
import 'package:testrun/src/pubspec.dart';
import 'package:testrun/src/results.dart';
import 'package:testrun/src/run_lock.dart';
import 'package:testrun/src/test_dir.dart';
import 'package:path/path.dart' as p;

Future<void> main(List<String> args) async {
  final RunnerOptions o = RunnerOptions.parse(
    args,
    environment: Platform.environment,
  );
  final String pkgDir = Directory.current.path;
  final String testDir = p.join(pkgDir, 'test');
  final String workDir = p.join(pkgDir, '.dart_tool', 'testrun');
  final String store = o.store ?? p.join(workDir, 'green');
  final bool flutter = usesFlutter(
    File(p.join(pkgDir, 'pubspec.yaml')).readAsStringSync(),
  );

  final List<String> tests = _discover(testDir);
  final Map<String, String> hashes = _hashAll(pkgDir, testDir, tests, flutter);
  final List<String> toRun = o.noCache
      ? tests
      : <String>[
          for (final String t in tests)
            if (!File(p.join(store, hashes[t])).existsSync()) t,
        ];

  stdout.writeln(
    '${toRun.length}/${tests.length} test files to run'
    '${o.noCache ? ' (--no-cache)' : ' (rest unchanged since last green run)'}',
  );
  if (o.dryRun) {
    toRun.forEach(stdout.writeln);
    return;
  }
  if (toRun.isEmpty) return;

  Directory(workDir).createSync(recursive: true);
  // Runs share the results file and the cache store; the lock lives until exit.
  if (tryRunLock(p.join(workDir, 'run.lock')) == null) {
    stderr.writeln('Another testrun run is already active in this package.');
    exit(1);
  }

  final File durationsFile = File(p.join(store, 'durations.json'));
  final Map<String, int> durations = _readDurations(durationsFile);
  final List<String> targets = _prepareTargets(toRun);

  final File resultsFile = File(p.join(workDir, 'results.json'));
  int code;
  try {
    code = await runFilesWithHottest(
      targets,
      extraArgs: <String>[
        ...o.hottestArgs,
        '--file-reporter',
        'json:${resultsFile.path}',
      ],
    );
  } finally {
    await _interrupt?.cancel();
  }
  final List<String> lines = resultsFile.existsSync()
      ? resultsFile.readAsLinesSync()
      : const <String>[];
  final Map<String, FileResult> results = parseResults(lines, testDir: testDir);

  // Test args can run a subset or a different config, so a run with them
  // must not vouch for whole files. runnerArgs are hottest options, not
  // flutter test args; they are allowed to cache.
  if (o.testArgs.isNotEmpty) {
    stdout.writeln('not caching: run used extra test arguments');
  } else if (resultsFile.existsSync()) {
    _persistGreen(
      results,
      toRun: toRun,
      hashes: hashes,
      store: store,
      durations: durations,
      durationsFile: durationsFile,
      loadedAll: code == 0,
    );
  }
  if (code != 0) {
    final List<FailedTest> failures = failedTests(
      lines,
      testDir: testDir,
    );
    if (failures.isNotEmpty) stdout.write('\n${formatFailures(failures)}');
  }
  exit(code);
}

StreamSubscription<ProcessSignal>? _interrupt;

/// `*_test.dart` paths relative to [testDir].
List<String> _discover(String testDir) =>
    <String>[
        for (final FileSystemEntity e in Directory(
          testDir,
        ).listSync(recursive: true))
          if (e is File && e.path.endsWith('_test.dart'))
            // `/` everywhere: these become Dart import URIs and group names.
            p.split(p.relative(e.path, from: testDir)).join('/'),
      ]
      ..sort();

Map<String, String> _hashAll(
  String pkgDir,
  String testDir,
  List<String> tests,
  bool flutter,
) {
  final File config = _findPackageConfig(pkgDir);
  final String workspace = p.dirname(p.dirname(config.path));
  final File lock = File(p.join(workspace, 'pubspec.lock'));
  final Map<String, String> roots = readPackageRoots(
    config,
    within: workspace,
    pathPackages: lock.existsSync()
        ? pathPackages(lock.readAsStringSync())
        : const <String>{},
  );
  final DartDeps deps = DartDeps(roots);
  final InputHasher hasher = InputHasher(workspace);
  // Salt .dart files (test config, this runner) bring their imports along.
  final Set<String> salt = <String>{
    for (final String f in _salt(pkgDir, workspace, roots, flutter))
      ...(f.endsWith('.dart') ? deps.closure(f) : <String>{f}),
  };
  final String env = _environment(flutter);
  return <String, String>{
    for (final String t in tests)
      t: hasher.digest(<String>{
        ...deps.closure(p.join(testDir, t)),
        if (nearestTestConfig(testDir, t) case final String config)
          ...deps.closure(config),
        ...salt,
      }, extra: env),
  };
}

File _findPackageConfig(String from) {
  String dir = from;
  while (true) {
    final File f = File(p.join(dir, '.dart_tool', 'package_config.json'));
    if (f.existsSync()) return f;
    final String parent = p.dirname(dir);
    if (parent == dir) {
      throw StateError('No .dart_tool/package_config.json; run pub get.');
    }
    dir = parent;
  }
}

/// Inputs every test depends on but no import shows: dependency versions,
/// the Flutter SDK, declared assets, test data files and this runner itself.
List<String> _salt(
  String pkgDir,
  String workspace,
  Map<String, String> roots,
  bool flutter,
) {
  final String pubspec = p.join(pkgDir, 'pubspec.yaml');
  final String? runnerLib = roots['testrun'];
  final List<String> candidates = <String>[
    pubspec,
    p.join(workspace, 'pubspec.yaml'),
    p.join(workspace, 'pubspec.lock'),
    p.join(pkgDir, 'l10n.yaml'),
    p.join(pkgDir, 'dart_test.yaml'),
    ...testDataFiles(p.join(pkgDir, 'test')),
    if (flutter) ?_flutterVersionFile(),
    if (runnerLib != null) p.join(p.dirname(runnerLib), 'bin', 'testrun.dart'),
    for (final String asset in declaredAssets(File(pubspec).readAsStringSync()))
      ..._filesAt(p.join(pkgDir, asset)),
  ];
  return <String>[
    for (final String f in candidates)
      if (File(f).existsSync()) f,
  ];
}

List<String> _filesAt(String path) => Directory(path).existsSync()
    ? <String>[
        for (final FileSystemEntity e in Directory(
          path,
        ).listSync(recursive: true))
          if (e is File) e.path,
      ]
    : <String>[path];

// `dart run` executes <flutter>/bin/cache/dart-sdk/bin/dart.
String get _flutterCache =>
    p.dirname(p.dirname(p.dirname(Platform.resolvedExecutable)));

String? _flutterVersionFile() {
  final File f = File(p.join(_flutterCache, 'flutter.version.json'));
  return f.existsSync() ? f.path : null;
}

// The SDK running testrun is the one hashed, so it is also the one that tests.
String _flutterBinary() {
  final String bin = p.join(
    p.dirname(_flutterCache),
    Platform.isWindows ? 'flutter.bat' : 'flutter',
  );
  return File(bin).existsSync() ? bin : 'flutter';
}

/// Host facts tests can observe without importing them. The time zone offset
/// flips with DST, which is the point: date tests break exactly then.
String _environment(bool flutter) {
  final DateTime now = DateTime.now();
  return <String>[
    Platform.version,
    Platform.localeName,
    now.timeZoneName,
    '${now.timeZoneOffset}',
    if (flutter && _flutterVersionFile() == null) _flutterRevision(),
  ].join('\n');
}

String _flutterRevision() {
  final ProcessResult r = Process.runSync(_flutterBinary(), <String>[
    '--version',
    '--machine',
  ], runInShell: Platform.isWindows);
  if (r.exitCode == 0) {
    try {
      final Object? v =
          (jsonDecode(r.stdout as String)
              as Map<String, Object?>)['frameworkRevision'];
      if (v is String) return v;
    } on FormatException {
      // Falls through to the warning.
    }
  }
  stderr.writeln(
    'warning: Flutter version unknown; SDK upgrades will not invalidate the '
    'test cache. Use --no-cache after upgrading Flutter.',
  );
  return '';
}

/// File paths in the project to hand to hottest (relative to the package
/// root, like `test/a_test.dart`). hottest requires forward slashes.
List<String> _prepareTargets(List<String> toRun) {
  return <String>[for (final String f in toRun) 'test/$f'];
}

Map<String, int> _readDurations(File file) {
  if (!file.existsSync()) return <String, int>{};
  try {
    return (jsonDecode(file.readAsStringSync()) as Map<String, Object?>).map(
      (String k, Object? v) => MapEntry<String, int>(k, v! as int),
    );
    // Only a shard-balancing hint: a corrupt or reshaped file must not block runs.
  } on Object {
    return <String, int>{};
  }
}

void _persistGreen(
  Map<String, FileResult> results, {
  required List<String> toRun,
  required Map<String, String> hashes,
  required String store,
  required Map<String, int> durations,
  required File durationsFile,
  required bool loadedAll,
}) {
  Directory(store).createSync(recursive: true);
  int green = 0;
  for (final String f in toRun) {
    final FileResult? r = results[f];
    // No results: either the file has no tests or it failed to load. Only a
    // clean exit rules out the load failure.
    if (r == null && !loadedAll) continue;
    if (r != null) durations[f] = r.millis;
    if (r != null && !r.passed) continue;
    File(p.join(store, hashes[f])).writeAsStringSync('');
    green++;
  }
  durationsFile.writeAsStringSync(jsonEncode(durations));
  stdout.writeln('cached $green/${toRun.length} green test files');
}
