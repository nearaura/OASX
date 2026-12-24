// 禁止把译文求值固化在 static/顶层字段：语言切换与 OTA 合并靠 l10nRevisionProvider 重建，缓存快照不会刷新。 见 docs/openspec/changes/dynamic-l10n/design.md
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

class NoCachedTranslationRule extends AnalysisRule {
  static const LintCode code = LintCode(
    'no_cached_translation',
    '不要把 .tr() 的结果固化进 static final、static const 或顶层 final/const 字段；切换语言或 OTA 合并时它们不会刷新。',
    correctionMessage: '字段只存词条 key，在 widget build 或订阅 l10nRevisionProvider 的 provider 里现算 .tr()。',
    severity: DiagnosticSeverity.WARNING,
    uniqueName: 'LintCode.no_cached_translation',
  );

  NoCachedTranslationRule()
    : super(
        name: 'no_cached_translation',
        description: '译文不得固化进静态或顶层字段，必须随文案刷新信号现算。',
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
    registry.addVariableDeclarationList(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final NoCachedTranslationRule rule;

  @override
  void visitVariableDeclarationList(VariableDeclarationList node) {
    if (!node.isFinal && !node.isConst) return;
    final parent = node.parent;
    if (parent is! FieldDeclaration && parent is! TopLevelVariableDeclaration) {
      return;
    }
    if (parent is FieldDeclaration && !parent.isStatic) return;
    for (final variable in node.variables) {
      final initializer = variable.initializer;
      if (initializer == null) continue;
      // *Provider 为声明式 provider，其 body 由架构守卫检查是否订阅刷新信号，不是译文快照。 见 docs/openspec/changes/dynamic-l10n/design.md
      if (variable.name.lexeme.endsWith('Provider')) continue;
      final finder = _TranslationCallFinder();
      initializer.accept(finder);
      final call = finder.found;
      if (call != null) rule.reportAtNode(call);
    }
  }
}

class _TranslationCallFinder extends RecursiveAstVisitor<void> {
  MethodInvocation? found;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (found != null) return;
    final name = node.methodName.name;
    final target = node.realTarget;
    // AppLocale.text 按指定语言取固定译文（固有名称、主题包中英元数据），不随当前界面语言变化。
    if (name == 'tr' && target != null) {
      found = node;
      return;
    }
    super.visitMethodInvocation(node);
  }
}
