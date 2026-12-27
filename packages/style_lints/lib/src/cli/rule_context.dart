import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/dart/analysis/features.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type_provider.dart';
import 'package:analyzer/dart/element/type_system.dart';
import 'package:analyzer/error/listener.dart';
import 'package:analyzer/file_system/memory_file_system.dart';
import 'package:analyzer/workspace/workspace.dart';

final class CliRuleContext implements RuleContext {
  CliRuleContext({
    required ResolvedUnitResult result,
    required DiagnosticReporter reporter,
  }) : _result = result,
       _unit = _createUnit(result, reporter);

  final ResolvedUnitResult _result;
  final RuleContextUnit _unit;

  static RuleContextUnit _createUnit(
    ResolvedUnitResult result,
    DiagnosticReporter reporter,
  ) {
    final provider = MemoryResourceProvider();
    provider.newFile(result.path, result.content);
    return RuleContextUnit(
      file: provider.getFile(result.path),
      content: result.content,
      diagnosticReporter: reporter,
      unit: result.unit,
    );
  }

  String get _normalizedPath => _result.path.replaceAll('\\', '/');

  @override
  RuleContextUnit? get currentUnit => _unit;

  @override
  RuleContextUnit get definingUnit => _unit;

  @override
  List<RuleContextUnit> get allUnits => [_unit];

  @override
  bool get isInLibDir => _normalizedPath.contains('/lib/');

  @override
  bool get isInTestDirectory => _normalizedPath.contains('/test/');

  @override
  LibraryElement get libraryElement => _result.libraryElement;

  @override
  WorkspacePackage? get package => null;

  @override
  TypeProvider get typeProvider => _result.typeProvider;

  @override
  TypeSystem get typeSystem => _result.typeSystem;

  @override
  bool isFeatureEnabled(Feature feature) =>
      _unit.unit.featureSet.isEnabled(feature);
}
