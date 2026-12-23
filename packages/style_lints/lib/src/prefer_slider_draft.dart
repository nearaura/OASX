// 滑块拖动时只改本地草稿，状态写入放到松手回调。 见 docs/openspec/changes/add-wallpaper-background/design.md
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';

class PreferSliderDraftRule extends AnalysisRule {
  static const LintCode code = LintCode(
    'prefer_slider_draft',
    '滑块 onChanged 里调用了状态库方法 {0}；拖动中只更新本地草稿，松手后在 onChangeEnd 提交。',
    correctionMessage: '把 {0} 移到 onChangeEnd；onChanged 只 setState 更新草稿值。',
    severity: DiagnosticSeverity.WARNING,
    uniqueName: 'LintCode.prefer_slider_draft',
  );

  PreferSliderDraftRule()
    : super(
        name: 'prefer_slider_draft',
        description: '滑块的 onChanged 只能更新本地草稿，不能调用 state/ 下的控制器方法。',
      );

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final path = context.definingUnit.file.path.replaceAll('\\', '/');
    if (!path.contains('/lib/')) return;
    if (path.endsWith('.g.dart') ||
        path.endsWith('.gr.dart') ||
        path.endsWith('.freezed.dart') ||
        path.endsWith('.mocks.dart')) {
      return;
    }
    registry.addInstanceCreationExpression(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final PreferSliderDraftRule rule;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final type = node.staticType;
    if (type is! InterfaceType) return;
    final name = type.element.name;
    if (name != 'SettingsSliderTile' &&
        name != 'Slider' &&
        name != 'RangeSlider') {
      return;
    }
    final callback = _namedArgument(
      node.argumentList,
      'onChanged',
    )?.argumentExpression;
    if (callback == null) return;
    if (callback is FunctionExpression) {
      callback.body.accept(_OnChangedVisitor(rule));
    } else {
      callback.accept(_OnChangedVisitor(rule));
      _checkTearOff(callback);
    }
  }

  void _checkTearOff(Expression expression) {
    Element? element;
    if (expression is PropertyAccess) {
      element = expression.propertyName.element;
    } else if (expression is PrefixedIdentifier) {
      element = expression.identifier.element;
    } else if (expression is SimpleIdentifier) {
      element = expression.element;
    }
    _reportIfState(element, expression);
  }

  void _reportIfState(Element? element, AstNode node) {
    if (element is! ExecutableElement) return;
    final path = element.library.uri.path.replaceAll('\\', '/');
    if (!path.contains('/state/')) return;
    rule.reportAtNode(node, arguments: [element.displayName]);
  }

  NamedArgument? _namedArgument(ArgumentList arguments, String name) {
    for (final argument in arguments.arguments) {
      if (argument is NamedArgument && argument.name.lexeme == name) {
        return argument;
      }
    }
    return null;
  }
}

class _OnChangedVisitor extends RecursiveAstVisitor<void> {
  _OnChangedVisitor(this.rule);

  final PreferSliderDraftRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final element = node.methodName.element;
    if (element is ExecutableElement) {
      final path = element.library.uri.path.replaceAll('\\', '/');
      if (path.contains('/state/')) {
        rule.reportAtNode(node, arguments: [element.displayName]);
      }
    }
    super.visitMethodInvocation(node);
  }
}
