// 规则与挂载方式见 docs/openspec/changes/style-system/design.md
// 「自定义 lint（style_lints）」一节。
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';

/// 已建立链式扩展的样式组件与对应写法。
///
/// 新增一个样式扩展时，在这里登记组件名与替代方法，并补一条测试。
const Map<String, String> _replacements = {
  'Padding': 'padded / paddingAll / paddingSymmetric / paddingOnly',
  'DecoratedBox': 'decorated',
};

class PreferStyleChainRule extends AnalysisRule {
  static const LintCode code = LintCode(
    'prefer_style_chain',
    '请使用 {0} 替代直接构造 {1}。',
    correctionMessage: '改为对应的链式扩展调用。',
    severity: DiagnosticSeverity.WARNING,
    uniqueName: 'LintCode.prefer_style_chain',
  );

  PreferStyleChainRule()
    : super(name: 'prefer_style_chain', description: '已建立链式扩展的样式组件不直接构造。');

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    // 仅检查 app/lib/ui/；扩展实现（style/）与主题实现（themes/）豁免。
    // style-system 的守卫规则见 test/arch/style_boundary_test.dart。
    var path = context.definingUnit.file.path.replaceAll('\\', '/');
    if (!path.contains('/lib/ui/')) return;
    if (path.contains('/lib/ui/common/style/') ||
        path.contains('/lib/ui/themes/')) {
      return;
    }
    registry.addInstanceCreationExpression(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final PreferStyleChainRule rule;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    var type = node.staticType;
    if (type is! InterfaceType) return;
    var element = type.element;
    var name = element.name;
    if (name == null) return;
    var replacement = _replacements[name];
    if (replacement == null) return;
    var uri = element.library.uri.toString();
    if (!uri.startsWith('package:flutter/') &&
        !uri.startsWith('package:material_ui/')) {
      return;
    }
    rule.reportAtNode(node, arguments: [replacement, name]);
  }
}
