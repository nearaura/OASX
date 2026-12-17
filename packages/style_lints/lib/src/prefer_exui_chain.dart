// 规则与挂载方式见 docs/openspec/changes/style-system/design.md
// 「自定义 lint（style_lints）」一节。
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';

/// 已登记、存在等价 exui 方法的 Flutter 构造器与替代写法。
///
/// 只登记锁定版本 exui 真实存在且已由 app/test/ui/common/style 的
/// 等价测试验证过的方法。新增登记时补一条测试。
const Map<String, String> _replacements = {
  'Padding': 'padding / paddingAll / paddingOnly / paddingSymmetric',
  'DecoratedBox': 'decoratedBox',
  'Center': 'center',
  'Align': 'align',
  'SizedBox': 'sizedBox',
  'Expanded': 'expandedFlex',
  'Flexible': 'flex',
  'Opacity': 'opacity',
  'ClipRRect': 'clipRRect',
  'ClipOval': 'clipOval',
  'ColoredBox': 'coloredBox',
  'ConstrainedBox': 'constrainedBox',
  'Positioned': 'positioned',
  'SafeArea': 'safeArea',
  'FittedBox': 'fittedBox',
  'GestureDetector': 'gestureDetector',
};

/// 只有带 `child` 参数时才可替换为 exui 包装的组件。
const Set<String> _needsChildArgument = {'SizedBox'};

class PreferExuiChainRule extends AnalysisRule {
  static const LintCode code = LintCode(
    'prefer_exui_chain',
    '请使用 exui 的 {0} 替代直接构造 {1}。',
    correctionMessage:
        '改为对应的 exui 链式扩展调用；规则见 '
        'docs/openspec/changes/style-system/design.md。',
    severity: DiagnosticSeverity.WARNING,
    uniqueName: 'LintCode.prefer_exui_chain',
  );

  PreferExuiChainRule()
    : super(
        name: 'prefer_exui_chain',
        description: 'exui 已提供等价链式方法的 Flutter 组件不直接构造。',
      );

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    // 仅检查 app/lib/ui/；扩展实现（common/style/）与主题实现（themes/）豁免。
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

  final PreferExuiChainRule rule;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    // 只处理未命名构造器：`ListView.builder`、`SizedBox.shrink` 等有独立语义。
    if (node.constructorName.name != null) return;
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
    // exui 方法不接收 key，带 key 的构造不能等价迁移。
    if (_hasNamedArgument(node, 'key')) return;
    if (_needsChildArgument.contains(name) &&
        !_hasNamedArgument(node, 'child')) {
      return;
    }
    // Padding 只在参数是 EdgeInsets 时可由 exui.padding 表达；
    // EdgeInsetsGeometry / EdgeInsetsDirectional 保留原生构造。
    if (name == 'Padding') {
      var padding = _namedArgument(node, 'padding');
      if (padding == null) return;
      var argumentType = padding.argumentExpression.staticType;
      if (argumentType is! InterfaceType ||
          argumentType.element.name != 'EdgeInsets') {
        return;
      }
    }
    rule.reportAtNode(node, arguments: [replacement, name]);
  }

  bool _hasNamedArgument(InstanceCreationExpression node, String name) =>
      _namedArgument(node, name) != null;

  NamedArgument? _namedArgument(InstanceCreationExpression node, String name) {
    for (var argument in node.argumentList.arguments) {
      if (argument is NamedArgument && argument.name.lexeme == name) {
        return argument;
      }
    }
    return null;
  }
}
