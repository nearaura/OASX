// widget 测试与单元测试文件命名规则见 docs/architecture.md$2.6
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

/// 含 `testWidgets(` 调用的测试文件必须以 `_widget_test.dart` 结尾；
/// 只含 `test(` 的单元测试文件不得以 `_widget_test.dart` 结尾。
class TestFileNamingRule extends AnalysisRule {
  static const LintCode code = LintCode(
    'test_file_naming',
    '测试文件命名与内容不符：{0}',
    correctionMessage: 'widget 测试（含 testWidgets）文件名以 _widget_test.dart 结尾；单元测试（仅 test）不能以 _widget_test.dart 结尾；混合文件需拆分。',
    severity: DiagnosticSeverity.WARNING,
    uniqueName: 'LintCode.test_file_naming',
  );

  TestFileNamingRule()
    : super(
        name: 'test_file_naming',
        description: 'widget 测试文件必须以 _widget_test.dart 结尾，单元测试文件不能以 _widget_test.dart 结尾。',
      );

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final path = context.definingUnit.file.path.replaceAll('\\', '/');
    if (!path.contains('/test/') || !path.endsWith('_test.dart')) return;
    registry.addCompilationUnit(this, _NamingVisitor(this, path));
  }
}

class _NamingVisitor extends SimpleAstVisitor<void> {
  _NamingVisitor(this.rule, this.path);

  final TestFileNamingRule rule;
  final String path;

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final visitor = _CallCounter();
    node.accept(visitor);
    final segments = path.split('/');
    final fileName = segments.last;
    final isWidgetName = fileName.endsWith('_widget_test.dart');
    final hasWidget = visitor.widgetTests > 0;
    final hasUnit = visitor.unitTests > 0;
    String? problem;
    if (hasWidget && hasUnit) {
      problem =
          '「$fileName」同时包含 test() 与 testWidgets()，请把 test() 拆到独立的 *_test.dart，'
          'testWidgets() 留在 *_widget_test.dart';
    } else if (hasWidget && !isWidgetName) {
      problem =
          '「$fileName」含 testWidgets()，应命名为 '
          '「${fileName.replaceAll('_test.dart', '_widget_test.dart')}」';
    } else if (!hasWidget && hasUnit && isWidgetName) {
      problem =
          '「$fileName」只有 test()，不应以 _widget_test.dart 结尾，应命名为 '
          '「${fileName.replaceAll('_widget_test.dart', '_test.dart')}」';
    }
    if (problem != null) {
      rule.reportAtNode(node, arguments: [problem]);
    }
  }
}

class _CallCounter extends RecursiveAstVisitor<void> {
  int widgetTests = 0;
  int unitTests = 0;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final name = node.methodName.name;
    if (name == 'testWidgets') widgetTests++;
    if (name == 'test') unitTests++;
    super.visitMethodInvocation(node);
  }
}
