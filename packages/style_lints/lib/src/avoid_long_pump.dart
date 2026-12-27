// 测试推进方式优先级见 docs/architecture.md$2.6
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';

class AvoidLongPumpRule extends AnalysisRule {
  static const LintCode code = LintCode(
    'avoid_long_pump',
    '不要用 pump 一次推进 1 秒以上来等提示收起；用 ensureVisible / scrollUntilVisible 或可注入的展示时长代替。',
    correctionMessage: '主动滚到目标或注入更短的展示时长；验证定时逻辑用毫秒级 pump。',
    severity: DiagnosticSeverity.WARNING,
    uniqueName: 'LintCode.avoid_long_pump',
  );

  AvoidLongPumpRule()
    : super(name: 'avoid_long_pump', description: '测试里禁止用秒级 pump 被动等 UI 遮挡消失。');

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final path = context.definingUnit.file.path.replaceAll('\\', '/');
    if (!path.contains('/test/')) return;
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AvoidLongPumpRule rule;

  static const _microsecondsPerUnit = <String, int>{
    'days': 86400000000,
    'hours': 3600000000,
    'minutes': 60000000,
    'seconds': 1000000,
    'milliseconds': 1000,
    'microseconds': 1,
  };

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name != 'pump') return;
    final arguments = node.argumentList.arguments;
    if (arguments.length != 1) return;
    final argument = arguments.first;
    if (argument is! InstanceCreationExpression) return;
    final type = argument.staticType;
    if (type is! InterfaceType || type.element.name != 'Duration') return;

    var totalMicroseconds = 0;
    var positionalIndex = 0;
    for (final arg in argument.argumentList.arguments) {
      if (arg is NamedArgument) {
        final factor = _microsecondsPerUnit[arg.name.lexeme];
        if (factor == null) continue;
        final value = _intValue(arg.argumentExpression);
        if (value != null) totalMicroseconds += value * factor;
      } else if (positionalIndex == 0 && arg is Expression) {
        final value = _intValue(arg);
        if (value != null) totalMicroseconds += value * 86400000000;
        positionalIndex++;
      }
    }
    if (totalMicroseconds >= 1000000) rule.reportAtNode(node);
  }

  int? _intValue(Expression expression) =>
      expression is IntegerLiteral ? expression.value : null;
}
