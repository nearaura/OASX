// 禁止业务代码硬编码中文文案，规则与豁免范围。 见 docs/openspec/changes/dynamic-l10n/design.md
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

// 中文标点与表意文字（含扩展 A、兼容表意文字）。 见 docs/openspec/changes/dynamic-l10n/design.md
final _chinesePattern = RegExp(
  r'[\u3000-\u303f\u3400-\u4dbf\u4e00-\u9fff\uf900-\ufaff]',
);

class NoHardcodedChineseRule extends AnalysisRule {
  static const LintCode code = LintCode(
    'no_hardcoded_chinese',
    '禁止硬编码中文文案：改走 l10n 词条的 `key.tr()`；内部日志与异常用英文技术文本，确需保留中文时行内 ignore 并注明理由。规则见 docs/openspec/changes/dynamic-l10n/design.md。',
    correctionMessage: '在 l10n 词条表补充对应语言的 key，再用 `key.tr()` 读取；不要保留中文硬编码。',
    severity: DiagnosticSeverity.WARNING,
    uniqueName: 'LintCode.no_hardcoded_chinese',
  );

  NoHardcodedChineseRule()
    : super(
        name: 'no_hardcoded_chinese',
        description: '业务代码不得硬编码中文文案，必须走 l10n 接口。',
      );

  @override
  DiagnosticCode get diagnosticCode => code;

  // 仅检查 lib/ 业务代码；译文表、测试、生成物与备份不参与。 见 docs/openspec/changes/dynamic-l10n/design.md
  static bool shouldCheck(String path) {
    final normalized = path.replaceAll('\\', '/').toLowerCase();
    if (!normalized.contains('/lib/')) return false;
    if (normalized.contains('/lib/l10n/')) return false;
    if (normalized.contains('/lib-bak/') ||
        normalized.contains('/build/') ||
        normalized.contains('/.dart_tool/') ||
        normalized.contains('/packages/')) {
      return false;
    }
    return !normalized.endsWith('.g.dart') &&
        !normalized.endsWith('.gr.dart') &&
        !normalized.endsWith('.freezed.dart') &&
        !normalized.endsWith('.mocks.dart');
  }

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final path = context.definingUnit.file.path.replaceAll('\\', '/');
    if (!shouldCheck(path)) return;
    final visitor = _StringVisitor(this);
    registry.addSimpleStringLiteral(this, visitor);
    registry.addInterpolationString(this, visitor);
  }

  bool _hasChinese(String value) => _chinesePattern.hasMatch(value);
}

class _StringVisitor extends SimpleAstVisitor<void> {
  _StringVisitor(this.rule);

  final NoHardcodedChineseRule rule;

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    if (rule._hasChinese(node.value)) {
      rule.reportAtNode(node);
    }
  }

  @override
  void visitInterpolationString(InterpolationString node) {
    if (rule._hasChinese(node.value)) {
      rule.reportAtNode(node);
    }
  }
}
