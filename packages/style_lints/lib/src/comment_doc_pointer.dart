// 注释来源规则。 见 docs/architecture.md$7
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer/file_system/file_system.dart';

class CommentDocPointerRule extends AnalysisRule {
  static const LintCode code = LintCode(
    'comment_doc_pointer',
    '注释不合规：{0}。注释末尾须写 见 docs/<原文档>.md\$<编号>；没有编号时至少写文档路径。',
    correctionMessage: '保留说明，并在末尾补 见 docs/<原文档>.md\$<编号>；能从文档找到的说明就不要重复写在代码里。',
    severity: DiagnosticSeverity.WARNING,
    uniqueName: 'LintCode.comment_doc_pointer',
  );

  CommentDocPointerRule()
    : super(name: 'comment_doc_pointer', description: '解释性注释必须带来源文档。');

  final Map<String, Folder?> _roots = {};
  final Map<String, String?> _docs = {};

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final path = context.definingUnit.file.path.replaceAll('\\', '/');
    if (_isGeneratedPath(path)) return;
    if (_isGeneratedContent(context.definingUnit.content)) return;
    registry.addCompilationUnit(this, _CommentVisitor(this, context));
  }

  void _check(Token comment, RuleContextUnit unit) {
    final lexeme = comment.lexeme;
    if (lexeme.startsWith('///')) {
      _report(comment, '不要使用 ///');
      return;
    }
    if (lexeme.startsWith('/*')) {
      if (_isLicense(lexeme) || lexeme.contains('l10n:')) return;
      _report(comment, '不要使用块注释');
      return;
    }
    if (!lexeme.startsWith('//')) return;

    final text = lexeme.substring(2).trim();
    if (_isDirective(text)) return;

    final pointer = _sourcePattern.firstMatch(lexeme.trimRight());
    if (pointer == null) {
      _report(comment, '这条注释没有指向来源文档');
      return;
    }

    final path = pointer.group(1)!;
    final section = pointer.group(2);
    if (!_isValidPath(path)) {
      _report(comment, '路径必须是 docs/ 下的仓库相对路径');
      return;
    }

    final root = _rootFor(unit.file);
    if (root == null) return;
    final doc = _docFor(root, path);
    if (doc == null) {
      _report(comment, '文档不存在');
      return;
    }
    if (section != null && !_hasSection(doc, section)) {
      _report(comment, '文档里没有编号 $section');
    }
  }

  void _report(Token comment, String reason) {
    reportAtOffset(comment.offset, comment.length, arguments: [reason]);
  }

  Folder? _rootFor(File file) {
    final key = file.parent.path;
    if (_roots.containsKey(key)) return _roots[key];
    Folder? root;
    var folder = file.parent;
    while (true) {
      if (folder.getFile('docs/architecture.md').exists &&
          folder.getFile('app/pubspec.yaml').exists) {
        root = folder;
        break;
      }
      final parent = folder.parent;
      if (parent.path == folder.path) break;
      folder = parent;
    }
    _roots[key] = root;
    return root;
  }

  String? _docFor(Folder root, String path) {
    final key = '${root.path}/$path';
    if (_docs.containsKey(key)) return _docs[key];
    final file = root.getFile(path);
    String? content;
    if (file.exists) {
      try {
        content = file.readAsStringSync();
      } on Exception {
        content = null;
      }
    }
    _docs[key] = content;
    return content;
  }

  bool _hasSection(String content, String section) {
    for (final match in _headingPattern.allMatches(content)) {
      if (match.group(1) == section) return true;
    }
    return false;
  }

  bool _isValidPath(String path) {
    if (!path.startsWith('docs/') || !path.endsWith('.md')) return false;
    if (path.contains('\\') || path.contains(':')) return false;
    final segments = path.split('/');
    if (segments.length < 2) return false;
    for (final segment in segments) {
      if (segment.isEmpty || segment == '.' || segment == '..') return false;
      if (!_pathSegmentPattern.hasMatch(segment)) return false;
    }
    return true;
  }

  bool _isDirective(String text) {
    if (text.contains('THIRD_PARTY_NOTICES')) return true;
    for (final prefix in _directives) {
      if (text.startsWith(prefix)) return true;
    }
    return false;
  }

  bool _isLicense(String lexeme) {
    return lexeme.contains('SPDX-') ||
        lexeme.contains('Copyright') ||
        lexeme.contains('Licensed under');
  }

  bool _isGeneratedPath(String path) {
    return path.endsWith('.g.dart') ||
        path.endsWith('.gr.dart') ||
        path.endsWith('.freezed.dart') ||
        path.endsWith('.mocks.dart') ||
        path.contains('/lib-bak/') ||
        path.contains('/build/') ||
        path.contains('/.dart_tool/');
  }

  bool _isGeneratedContent(String content) {
    final head = content.length > 600 ? content.substring(0, 600) : content;
    return head.contains('GENERATED CODE - DO NOT MODIFY BY HAND') ||
        head.contains('GENERATED by ');
  }

  static final RegExp _sourcePattern = RegExp(
    r'(?:见\s*)?(docs/[^\s`]+\.md)(?:\$(\d+(?:\.\d+)*))?\s*[。.]?\s*$',
  );
  static final RegExp _headingPattern = RegExp(
    r'^#{1,6}\s+(\d+(?:\.\d+)*)(?=[.\s]|$)',
    multiLine: true,
  );
  static final RegExp _pathSegmentPattern = RegExp(r'^[A-Za-z0-9._-]+$');

  static const List<String> _directives = [
    'ignore:',
    'ignore_for_file:',
    'coverage:',
    'dart format',
    'dart-format',
    '@dart=',
    'GENERATED',
    'SPDX-',
    'Copyright',
    'Licensed under',
    'All rights reserved',
    'noqa',
    'type: ignore',
    'pragma:',
    '#region',
    '#endregion',
    '#hide',
  ];
}

class _CommentVisitor extends SimpleAstVisitor<void> {
  _CommentVisitor(this.rule, this.context);

  final CommentDocPointerRule rule;
  final RuleContext context;

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final unit = context.currentUnit;
    if (unit == null) return;
    final end = node.endToken;
    for (Token? token = node.beginToken; token != null; token = token.next) {
      Token? comment = token.precedingComments;
      while (comment != null) {
        rule._check(comment, unit);
        comment = comment.next;
      }
      if (identical(token, end)) break;
    }
  }
}
