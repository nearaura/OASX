import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';

class NoProviderStateMirrorRule extends AnalysisRule {
  static const LintCode code = LintCode(
    'no_provider_state_mirror',
    '不要把 ref.listen 收到的值复制到自己的 state。',
    correctionMessage: '直接订阅原 provider，或用 ref.watch 派生所需的值。',
    severity: DiagnosticSeverity.WARNING,
    uniqueName: 'LintCode.no_provider_state_mirror',
  );

  NoProviderStateMirrorRule()
    : super(name: 'no_provider_state_mirror', description: '不镜像 provider 状态。');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final path = context.definingUnit.file.path.replaceAll('\\', '/');
    if (!path.contains('/app/lib/state/')) return;
    registry.addMethodInvocation(this, _ListenVisitor(this));
  }
}

bool _isRiverpodMember(Element? element, String owner) {
  final library = element?.library?.uri;
  return element?.enclosingElement?.name == owner &&
      library?.scheme == 'package' &&
      library?.pathSegments.firstOrNull == 'riverpod';
}

class _ListenVisitor extends SimpleAstVisitor<void> {
  _ListenVisitor(this.rule);

  final NoProviderStateMirrorRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name != 'listen' ||
        !_isRiverpodMember(node.methodName.element, 'Ref')) {
      return;
    }
    final arguments = node.argumentList.arguments;
    if (arguments.length < 2) return;
    final callback = arguments[1].argumentExpression.unParenthesized;
    if (callback is! FunctionExpression) return;
    final parameters = callback.parameters?.parameters;
    if (parameters == null || parameters.length < 2) return;
    final next = parameters[1].declaredFragment?.element;
    if (next == null) return;
    callback.body.accept(_StateWriteVisitor(rule, next));
  }
}

class _StateWriteVisitor extends RecursiveAstVisitor<void> {
  _StateWriteVisitor(this.rule, this.next);

  final NoProviderStateMirrorRule rule;
  final FormalParameterElement next;

  @override
  void visitFunctionExpression(FunctionExpression node) {}

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    if (node.operator.lexeme == '=' &&
        _isOwnState(node.leftHandSide) &&
        _isRiverpodMember(node.writeElement, 'AnyNotifier') &&
        _copiesNext(node.rightHandSide.unParenthesized)) {
      rule.reportAtNode(node);
    }
    super.visitAssignmentExpression(node);
  }

  bool _copiesNext(Expression value) {
    if (_isNext(value)) return true;
    final arguments = switch (value) {
      MethodInvocation(:final target, :final methodName, :final argumentList)
          when methodName.name == 'copyWith' &&
              target != null &&
              _isOwnState(target.unParenthesized) =>
        argumentList.arguments,
      InstanceCreationExpression(:final argumentList) => argumentList.arguments,
      _ => const <Argument>[],
    };
    return arguments.any((argument) => _isNext(argument.argumentExpression));
  }

  bool _isNext(Expression expression) => switch (expression.unParenthesized) {
    SimpleIdentifier(:final element) => element == next,
    PrefixedIdentifier(:final prefix) => _isNext(prefix),
    PropertyAccess(:final target) when target != null => _isNext(target),
    _ => false,
  };

  bool _isOwnState(Expression expression) => switch (expression) {
    SimpleIdentifier(name: 'state') => true,
    PropertyAccess(
      target: ThisExpression(),
      propertyName: SimpleIdentifier(name: 'state'),
    ) =>
      true,
    _ => false,
  };
}
