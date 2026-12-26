import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';

class NoHardcodedSubmenuColorsRule extends AnalysisRule {
  static const LintCode code = LintCode(
    'no_hardcoded_submenu_colors',
    '子菜单工具栏颜色必须来自 ThemeData 或主题扩展，不能直接创建 {0}。',
    correctionMessage:
        '读取 Theme.of(context).colorScheme 或 OasxSurfaces.of(context)。',
    severity: DiagnosticSeverity.WARNING,
    uniqueName: 'LintCode.no_hardcoded_submenu_colors',
  );

  NoHardcodedSubmenuColorsRule()
    : super(
        name: 'no_hardcoded_submenu_colors',
        description: '子菜单工具栏不得直接使用 Colors 或 Color 常量。',
      );

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final path = context.definingUnit.file.path.replaceAll('\\', '/');
    if (!path.contains('/lib/ui/submenu/')) return;
    registry.addInstanceCreationExpression(this, _Visitor(this));
    registry.addPrefixedIdentifier(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final NoHardcodedSubmenuColorsRule rule;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (!_inToolbar(node)) return;
    final type = node.staticType;
    if (type is InterfaceType && type.element.name == 'Color') {
      rule.reportAtNode(node, arguments: const ['Color(...)']);
    }
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    if (!_inToolbar(node) || node.prefix.name != 'Colors') return;
    rule.reportAtNode(node, arguments: const ['Colors.*']);
  }

  bool _inToolbar(AstNode node) {
    AstNode? current = node.parent;
    while (current != null) {
      if (current is ClassDeclaration) {
        return current.namePart.typeName.lexeme == '_TaskToolbar';
      }
      current = current.parent;
    }
    return false;
  }
}
