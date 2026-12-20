// 规则与挂载方式。 见 docs/openspec/changes/style-system/design.md
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/error/error.dart';

// Widget 包装构造器 → exui 链式方法：由锁定版 exui 1.0.11 的公开 API 全量盘点得出，并与映射表对应。 见 docs/openspec/changes/style-system/styled-widget-mapping.md
const Map<String, String> wrapperReplacements = {
  'Padding': 'exui 的 padding / paddingAll / paddingOnly / paddingSymmetric',
  'DecoratedBox': 'exui 的 decoratedBox / decoratedBoxDecoration',
  'Container': 'exui 的 container',
  'Center': 'exui 的 center',
  'Align': 'exui 的 align',
  'SizedBox': 'exui 的 sizedBox / sizedWidth / sizedHeight',
  'Expanded': 'exui 的 expandedFlex 或 flex(fit: FlexFit.tight)',
  'Flexible': 'exui 的 flex',
  'Positioned': 'exui 的 positioned',
  'SafeArea': 'exui 的 safeArea',
  'Opacity': 'exui 的 opacity',
  'ClipRRect': 'exui 的 clipRRect',
  'ClipOval': 'exui 的 clipOval',
  'ClipPath': 'exui 的 clipPath',
  'ColoredBox': 'exui 的 coloredBox',
  'ConstrainedBox': 'exui 的 constrainedBox / constrained',
  'FittedBox': 'exui 的 fittedBox',
  'IntrinsicWidth': 'exui 的 intrinsicWidthWith',
  'IntrinsicHeight': 'exui 的 intrinsicHeight',
  'Hero': 'exui 的 hero',
  'GestureDetector': 'exui 的 gestureDetector',
  'Offstage': 'offstage',
  'AspectRatio': 'aspectRatio',
  'FractionallySizedBox': 'fractionallySizedBox',
  'LimitedBox': 'limitedBox',
  'Card': 'card',
  'ClipRect': 'clipRect',
  'Transform': 'transform',
};

// `List<Widget>` 列表构造 → exui/缺口适配的列表扩展。 见 docs/openspec/changes/style-system/styled-widget-mapping.md
const Map<String, String> listReplacements = {
  'Row': '`[...].row()`',
  'Column': '`[...].column()`',
  'Stack': '`[...].stack()`',
  'Wrap': '`[...].toWrap()`',
};

// 固定豁免清单与原因：exui 无等价写法，或无法保持原有语义/属性；与映射表的保留用法同步维护。 见 docs/openspec/changes/style-system/styled-widget-mapping.md
const Map<String, String> exuiExemptions = {
  'Text': 'Text 构造创建内容，样式修改使用保留属性的文字扩展',
  'TextSpan': 'TextSpan 构造创建 span 树，样式修改使用适配扩展',
  'Icon': 'Icon 构造选择图标，size/color 可由保留属性的扩展修改',
  'Visibility': 'exui 的 visibleIf 是条件返回，不是 Visibility 的等价包装',
};

class PreferExuiChainRule extends AnalysisRule {
  static const LintCode code = LintCode(
    'prefer_exui_chain',
    '请使用 {0} 替代直接构造 {1}。',
    correctionMessage:
        '改为对应的 exui 链式写法或列表扩展；规则见 '
        'docs/openspec/changes/style-system/design.md。',
    severity: DiagnosticSeverity.WARNING,
    uniqueName: 'LintCode.prefer_exui_chain',
  );

  PreferExuiChainRule()
    : super(
        name: 'prefer_exui_chain',
        description: 'exui 已提供等价链式写法的 Flutter 原生写法不直接构造。',
      );

  // 规则表覆盖的构造器，供完整性测试对照锁定版 exui API。 见 docs/openspec/changes/style-system/design.md
  static Set<String> get coveredConstructors => {
    ...wrapperReplacements.keys,
    ...listReplacements.keys,
  };

  // 固定豁免清单，供完整性测试与文档核对。 见 docs/openspec/changes/style-system/styled-widget-mapping.md
  static Map<String, String> get exemptions => exuiExemptions;

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    // 仅检查 app/lib/ui/；扩展实现与主题实现豁免。 见 docs/openspec/changes/style-system/design.md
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
    // 命名构造（SizedBox.shrink、Positioned.fill 等）语义独立，保留原生。 见 docs/openspec/changes/style-system/styled-widget-mapping.md
    if (node.constructorName.name != null) return;
    var type = node.staticType;
    if (type is! InterfaceType) return;
    var element = type.element;
    var name = element.name;
    if (name == null) return;
    var uri = element.library.uri.toString();
    if (!uri.startsWith('package:flutter/') &&
        !uri.startsWith('package:material_ui/')) {
      return;
    }

    var wrapper = wrapperReplacements[name];
    if (wrapper != null && _isWrapperEquivalent(node)) {
      rule.reportAtNode(node, arguments: [wrapper, name]);
      return;
    }

    var list = listReplacements[name];
    if (list != null && _hasNamedArgument(node, 'children')) {
      rule.reportAtNode(node, arguments: [list, name]);
    }
  }

  bool _isWrapperEquivalent(InstanceCreationExpression node) {
    final child = _namedArgument(node, 'child')?.argumentExpression;
    if (child == null) return false;
    final childType = child.staticType;
    if (childType is! InterfaceType ||
        childType.isDartCoreNull ||
        childType.nullabilitySuffix != NullabilitySuffix.none) {
      return false;
    }
    return true;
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
