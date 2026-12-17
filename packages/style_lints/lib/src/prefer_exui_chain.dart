// 规则与挂载方式见 docs/openspec/changes/style-system/design.md
// 「自定义 lint（style_lints）」一节。
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';

/// Widget 包装构造器 → exui 链式方法。
///
/// 由锁定版 exui 1.0.11 的公开 API 全量盘点得出，并与
/// `docs/openspec/changes/style-system/styled-widget-mapping.md` 对应。
/// 新增映射或升级 exui 时重新核对整表，不按页面调用点逐条追加。
const Map<String, String> wrapperReplacements = {
  'Padding': 'exui 的 padding / paddingAll / paddingOnly / paddingSymmetric',
  'DecoratedBox': 'exui 的 decoratedBox / decoratedBoxDecoration',
  'Container': 'exui 的 container',
  'Center': 'exui 的 center',
  'Align': 'exui 的 align',
  'SizedBox': 'exui 的 sizedBox / sizedWidth / sizedHeight',
  'Expanded': 'exui 的 expandedFlex',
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
  'IntrinsicWidth': 'exui 的 intrinsicWidth',
  'IntrinsicHeight': 'exui 的 intrinsicHeight',
  'Hero': 'exui 的 hero',
  'GestureDetector': 'exui 的 gestureDetector',
};

/// `List<Widget>` 列表构造 → exui/缺口适配的列表扩展。
const Map<String, String> listReplacements = {
  'Row': '`[...].row()`',
  'Column': '`[...].column()`',
  'Stack': '`[...].stack()`',
  'Wrap': '`[...].toWrap()`',
};

/// 固定豁免清单与原因：exui 无等价写法，或无法保持原有语义/属性。
///
/// 与映射表「保留原生构造的用法」一节同步维护；不得按调用点临时追加。
const Map<String, String> exuiExemptions = {
  'Text': 'exui 文字方法每次重建 Text，只保留 data/style，其他属性会丢失',
  'TextSpan': 'exui 不提供 TextSpan 扩展，span 树保留原生写法',
  'Icon': 'exui 仅覆盖 size/color，且常与 key、语义和主题组合，本仓库不强制',
  'Visibility': 'exui 的 visibleIf 是条件返回，不是 Visibility 的等价包装',
  'Offstage': 'exui 无 Offstage 等价方法，缺口适配仅供 styled_widget 兼容',
  'AspectRatio': 'exui 无等价方法，缺口适配仅供 styled_widget 兼容',
  'FractionallySizedBox': 'exui 无等价方法，缺口适配仅供 styled_widget 兼容',
  'LimitedBox': 'exui 无等价方法，缺口适配仅供 styled_widget 兼容',
  'Card': 'exui 无等价方法，缺口适配仅供 styled_widget 兼容',
  'ClipRect': 'exui 无等价方法，缺口适配仅供 styled_widget 兼容',
  'Transform': 'exui 无等价方法，缺口适配仅供 styled_widget 兼容',
};

/// 只有带 `child` 参数时才可替换为 exui 包装的组件。
const Set<String> _needsChildArgument = {'SizedBox'};

/// Container 上 exui 无法表达的参数，出现时保留原生构造。
const Set<String> _containerUnsupportedArguments = {
  'foregroundDecoration',
  'transform',
  'transformAlignment',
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

  /// 规则表覆盖的构造器，供完整性测试对照锁定版 exui API。
  static Set<String> get coveredConstructors => {
    ...wrapperReplacements.keys,
    ...listReplacements.keys,
  };

  /// 固定豁免清单，供完整性测试与文档核对。
  static Map<String, String> get exemptions => exuiExemptions;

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
    // 命名构造（SizedBox.shrink、Positioned.fill 等）语义独立，保留原生。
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
    // exui 方法不接收 key，带 key 的构造不能等价迁移。
    if (_hasNamedArgument(node, 'key')) return;

    var wrapper = wrapperReplacements[name];
    if (wrapper != null && _isWrapperEquivalent(node, name)) {
      rule.reportAtNode(node, arguments: [wrapper, name]);
      return;
    }

    var list = listReplacements[name];
    if (list != null && _hasNamedArgument(node, 'children')) {
      rule.reportAtNode(node, arguments: [list, name]);
    }
  }

  bool _isWrapperEquivalent(InstanceCreationExpression node, String name) {
    if (_needsChildArgument.contains(name) &&
        !_hasNamedArgument(node, 'child')) {
      return false;
    }
    // Padding 只在参数是 EdgeInsets 时可由 exui.padding 表达；
    // EdgeInsetsGeometry / EdgeInsetsDirectional 保留原生构造。
    if (name == 'Padding') {
      var padding = _namedArgument(node, 'padding');
      if (padding == null) return false;
      var argumentType = padding.argumentExpression.staticType;
      if (argumentType is! InterfaceType ||
          argumentType.element.name != 'EdgeInsets') {
        return false;
      }
    }
    if (name == 'Container') {
      for (var argument in _containerUnsupportedArguments) {
        if (_hasNamedArgument(node, argument)) return false;
      }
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
