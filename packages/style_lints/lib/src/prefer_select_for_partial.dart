import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';

class PreferSelectForPartialRule extends AnalysisRule {
  static const LintCode code = LintCode(
    'prefer_select_for_partial',
    'ref.watch 订阅了整个 provider，但只使用了少量字段，应改用 .select(...) 精准订阅。',
    correctionMessage:
        '改为 ref.watch(provider.select((s) => s.field))，避免无关字段变化引起重建。',
    severity: DiagnosticSeverity.WARNING,
    uniqueName: 'LintCode.prefer_select_for_partial',
  );

  PreferSelectForPartialRule()
    : super(
        name: 'prefer_select_for_partial',
        description: '只读取少量字段时应使用 select 精准订阅。',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final path = context.definingUnit.file.path.replaceAll('\\', '/');
    if (!path.contains('/app/lib/')) return;
    registry.addVariableDeclaration(this, _WatchVisitor(this));
  }
}

bool _isRiverpodWatch(MethodInvocation node) {
  if (node.methodName.name != 'watch') return false;
  final element = node.methodName.element;
  if (element == null || element.enclosingElement?.name != 'WidgetRef') {
    return false;
  }
  final library = element.library?.uri;
  if (library == null || library.scheme != 'package') return false;
  final package = library.pathSegments.firstOrNull;
  return package == 'riverpod' || package == 'flutter_riverpod';
}

bool _isMethodTearOff(Element? element) => element is MethodElement;

class _WatchVisitor extends SimpleAstVisitor<void> {
  _WatchVisitor(this.rule);

  final PreferSelectForPartialRule rule;

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    final initializer = node.initializer?.unParenthesized;
    if (initializer is! MethodInvocation || !_isRiverpodWatch(initializer)) {
      return;
    }
    final arguments = initializer.argumentList.arguments;
    if (arguments.isEmpty) return;
    final selectorFinder = _SelectFinder();
    arguments.first.accept(selectorFinder);
    if (selectorFinder.found) return;

    final typeName = initializer.staticType?.element?.name;
    if (typeName == null || _skipTypes.contains(typeName)) return;

    final variable = node.declaredFragment?.element;
    if (variable == null) return;
    final body = node.thisOrAncestorOfType<FunctionBody>();
    if (body == null) return;

    final usage = _UsageVisitor(variable);
    body.accept(usage);
    if (usage.wholeUse || usage.fields.isEmpty || usage.fields.length > 2) {
      return;
    }
    rule.reportAtNode(initializer);
  }
}

const _skipTypes = {
  'AsyncValue',
  'AsyncData',
  'AsyncLoading',
  'AsyncError',
  'List',
  'Map',
  'Set',
  'Iterable',
};

class _SelectFinder extends RecursiveAstVisitor<void> {
  bool found = false;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name == 'select') found = true;
    super.visitMethodInvocation(node);
  }
}

class _UsageVisitor extends RecursiveAstVisitor<void> {
  _UsageVisitor(this.variable);

  final VariableElement variable;
  final Set<String> fields = <String>{};
  bool wholeUse = false;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.element == variable) {
      final parent = node.parent;
      if (parent is PropertyAccess && parent.target == node) {
        final grandParent = parent.parent;
        if ((grandParent is MethodInvocation &&
                identical(grandParent.methodName, parent.propertyName)) ||
            _isMethodTearOff(parent.propertyName.element)) {
          wholeUse = true;
        } else {
          fields.add(parent.propertyName.name);
        }
      } else if (parent is PrefixedIdentifier && parent.prefix == node) {
        final grandParent = parent.parent;
        if ((grandParent is MethodInvocation &&
                identical(grandParent.methodName, parent)) ||
            _isMethodTearOff(parent.element)) {
          wholeUse = true;
        } else {
          fields.add(parent.identifier.name);
        }
      } else {
        wholeUse = true;
      }
    }
    super.visitSimpleIdentifier(node);
  }
}
