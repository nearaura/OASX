import 'dart:io';

import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/error/listener.dart';
import 'package:analyzer/src/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/src/dart/analysis/file_byte_store.dart';
import 'package:analyzer/src/lint/linter_visitor.dart';
import 'package:analyzer/src/string_source.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import '../avoid_long_pump.dart';
import '../comment_doc_pointer.dart';
import '../no_cached_translation.dart';
import '../no_hardcoded_chinese.dart';
import '../no_hardcoded_submenu_colors.dart';
import '../no_provider_state_mirror.dart';
import '../prefer_exui_chain.dart';
import '../prefer_select_for_partial.dart';
import '../prefer_slider_draft.dart';
import '../test_file_naming.dart';
import 'diagnostic_collector.dart';
import 'ignore_info.dart';
import 'rule_context.dart';

class _RuleConfig {
  const _RuleConfig({required this.enabled, this.severity});

  final bool enabled;
  final String? severity;
}

class _Args {
  const _Args({required this.paths, required this.verbose, required this.help});

  final List<String> paths;
  final bool verbose;
  final bool help;
}

Future<int> runStyleLintsCli(List<String> args) async {
  final parsed = _parseArgs(args);
  if (parsed.help) {
    _printUsage();
    return 0;
  }

  final rootPath = p.normalize(p.absolute(Directory.current.path));
  final config = _readRuleConfig(rootPath);
  final targets = _resolveTargets(rootPath, parsed.paths);
  if (targets == null) return 2;
  if (targets.isEmpty) {
    stderr.writeln('No Dart files found under lib/ or test/.');
    return 0;
  }

  final stopwatch = Stopwatch()..start();
  final files = <String>{};
  for (final target in targets) {
    final type = FileSystemEntity.typeSync(target);
    if (type == FileSystemEntityType.file) {
      if (target.endsWith('.dart')) files.add(target);
    } else if (type == FileSystemEntityType.directory) {
      for (final file in Directory(
        target,
      ).listSync(recursive: true, followLinks: false).whereType<File>()) {
        if (file.path.endsWith('.dart')) {
          files.add(p.normalize(p.absolute(file.path)));
        }
      }
    }
  }

  final store = _openAnalysisCache(rootPath);
  final collection = AnalysisContextCollectionImpl(
    includedPaths: [rootPath],
    byteStore: store,
  );
  final diagnostics = <StyleLintDiagnostic>[];
  var analyzed = 0;
  try {
    for (final context in collection.contexts) {
      for (final path in context.contextRoot.analyzedFiles()) {
        if (!path.endsWith('.dart')) continue;
        if (!files.contains(p.normalize(p.absolute(path)))) continue;
        final result = await context.currentSession.getResolvedUnit(path);
        if (result is! ResolvedUnitResult) continue;
        analyzed++;
        diagnostics.addAll(_analyzeFile(result, config));
      }
    }
  } finally {
    collection.dispose();
    await _waitForCacheWrites(store);
  }

  diagnostics.sort((a, b) {
    final byPath = a.path.compareTo(b.path);
    if (byPath != 0) return byPath;
    final byLine = a.line.compareTo(b.line);
    if (byLine != 0) return byLine;
    return a.column.compareTo(b.column);
  });
  for (final diagnostic in diagnostics) {
    stdout.writeln(diagnostic.format());
  }
  if (parsed.verbose) {
    stdout.writeln(
      'Analyzed $analyzed file(s) in ${stopwatch.elapsedMilliseconds}ms '
      'with ${_createRules().length} rule(s).',
    );
  }
  if (diagnostics.isNotEmpty) {
    stdout.writeln('\n${diagnostics.length} issue(s) found.');
    return 1;
  }
  if (!parsed.verbose) {
    stdout.writeln(
      'No issues found. ($analyzed file(s) in ${stopwatch.elapsedMilliseconds}ms)',
    );
  }
  return 0;
}

const _analysisCacheMaxBytes = 512 * 1024 * 1024;

EvictingFileByteStore _openAnalysisCache(String rootPath) {
  final cacheDir = Directory(
    p.join(rootPath, '.dart_tool', 'style_lints', 'analysis_driver'),
  )..createSync(recursive: true);
  return EvictingFileByteStore(cacheDir.path, _analysisCacheMaxBytes);
}

Future<void> _waitForCacheWrites(EvictingFileByteStore store) async {
  final sw = Stopwatch()..start();
  while (store.pendingWriteCount > 0 && sw.elapsedMilliseconds < 30000) {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
}

List<StyleLintDiagnostic> _analyzeFile(
  ResolvedUnitResult result,
  Map<String, _RuleConfig> config,
) {
  final source = StringSource(result.content, result.path);
  final ignoreInfo = IgnoreInfo.parse(result.content);
  final registry = RuleVisitorRegistryImpl(enableTiming: false);
  final context = CliRuleContext(
    result: result,
    reporter: DiagnosticReporter(DiagnosticListener.nullListener, source),
  );
  final collectors = <DiagnosticCollector>[];
  for (final rule in _createRules()) {
    final ruleConfig = config[rule.name];
    if (ruleConfig != null && !ruleConfig.enabled) continue;
    final collector = DiagnosticCollector(
      path: result.path,
      lineInfo: result.lineInfo,
      ignoreInfo: ignoreInfo,
      severityOverride: ruleConfig?.severity,
    );
    rule.reporter = DiagnosticReporter(collector, source);
    rule.registerNodeProcessors(registry, context);
    collectors.add(collector);
  }
  final visitor = AnalysisRuleVisitor(registry);
  result.unit.accept(visitor);
  visitor.afterLibrary();
  return [for (final collector in collectors) ...collector.diagnostics];
}

List<AnalysisRule> _createRules() => [
  CommentDocPointerRule(),
  PreferExuiChainRule(),
  PreferSelectForPartialRule(),
  NoHardcodedChineseRule(),
  NoHardcodedSubmenuColorsRule(),
  NoCachedTranslationRule(),
  NoProviderStateMirrorRule(),
  PreferSliderDraftRule(),
  AvoidLongPumpRule(),
  TestFileNamingRule(),
];

_Args _parseArgs(List<String> raw) {
  final paths = <String>[];
  var verbose = false;
  var help = false;
  for (final arg in raw) {
    if (arg == '-h' || arg == '--help') {
      help = true;
    } else if (arg == '-v' || arg == '--verbose') {
      verbose = true;
    } else {
      paths.add(arg);
    }
  }
  return _Args(paths: paths, verbose: verbose, help: help);
}

Map<String, _RuleConfig> _readRuleConfig(String rootPath) {
  final file = File(p.join(rootPath, 'analysis_options.yaml'));
  if (!file.existsSync()) return const {};
  final yaml = loadYaml(file.readAsStringSync());
  if (yaml is! YamlMap) return const {};
  final plugins = yaml['plugins'];
  if (plugins is! YamlMap) return const {};
  final styleLints = plugins['style_lints'];
  if (styleLints is! YamlMap) return const {};
  final diagnostics = styleLints['diagnostics'];
  if (diagnostics is! YamlMap) return const {};
  final config = <String, _RuleConfig>{};
  for (final entry in diagnostics.entries) {
    final name = entry.key;
    final value = entry.value;
    if (name is! String) continue;
    if (value == false || value == 'ignore') {
      config[name] = const _RuleConfig(enabled: false);
    } else if (value == 'error' || value == 'warning' || value == 'info') {
      config[name] = _RuleConfig(enabled: true, severity: value as String);
    } else {
      config[name] = const _RuleConfig(enabled: true);
    }
  }
  return config;
}

List<String>? _resolveTargets(String rootPath, List<String> paths) {
  if (paths.isNotEmpty) {
    final targets = <String>[];
    for (final raw in paths) {
      final target = p.normalize(
        p.isAbsolute(raw) ? raw : p.join(rootPath, raw),
      );
      if (FileSystemEntity.typeSync(target) == FileSystemEntityType.notFound) {
        stderr.writeln('Not found: $raw');
        return null;
      }
      targets.add(target);
    }
    return targets;
  }
  return [
    for (final dir in ['lib', 'test'])
      if (Directory(p.join(rootPath, dir)).existsSync()) p.join(rootPath, dir),
  ];
}

void _printUsage() {
  stdout.writeln('''
Usage: dart run style_lints [options] [paths...]

Runs the style_lints rules without starting the analyzer plugin.

Options:
  -h, --help      Show this usage.
  -v, --verbose   Print analyzed file count and timing.

Defaults to the lib and test directories when no path is given.''');
}
