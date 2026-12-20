@TestOn('vm')
library;

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:style_lints/src/comment_doc_pointer.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(CommentDocPointerTest);
  });
}

@reflectiveTest
class CommentDocPointerTest extends AnalysisRuleTest {
  static const String _docPath =
      'docs/openspec/changes/comment-policy/design.md';
  static const String _doc = '''
# Comment Policy

## 1.1 Pointer Format

## 1.10 Later Section
''';

  @override
  String get testFileName => 'lib/test.dart';

  @override
  void setUp() {
    rule = CommentDocPointerRule();
    super.setUp();
    resourceProvider
        .getFile(convertPath('$testPackageRootPath/docs/architecture.md'))
        .writeAsStringSync('# Architecture\n\n## 11. Policy\n');
    resourceProvider
        .getFile(convertPath('$testPackageRootPath/$_docPath'))
        .writeAsStringSync(_doc);
    resourceProvider
        .getFile(convertPath('$testPackageRootPath/app/pubspec.yaml'))
        .writeAsStringSync('name: oasx\n');
  }

  Future<void> test_pointer_accepted() async {
    const source = r'''
// docs/openspec/changes/comment-policy/design.md$1.1
int value = 1;
''';
    await assertNoDiagnostics(source);
  }

  Future<void> test_explanation_before_source_accepted() async {
    const source = r'''
// 引擎入口 → 框架初始化；旧版 Flutter 可能没有。见 docs/openspec/changes/comment-policy/design.md$1.1
int value = 1;
''';
    await assertNoDiagnostics(source);
  }

  Future<void> test_path_only_source_accepted() async {
    const source = r'''
// 这里只保留说明，来源文档没有编号。见 docs/openspec/changes/comment-policy/design.md
int value = 1;
''';
    await assertNoDiagnostics(source);
  }

  Future<void> test_prose_rejected() async {
    const source = '''
// explains the value
int value = 1;
''';
    await _expectLint(
      source,
      '// explains',
      messageContainsAll: const ['没有指向来源文档'],
    );
  }

  Future<void> test_doc_comment_rejected() async {
    const source = r'''
/// docs/openspec/changes/comment-policy/design.md$1.1
int value = 1;
''';
    await _expectLint(source, '///', messageContainsAll: const ['不要使用 ///']);
  }

  Future<void> test_block_comment_rejected() async {
    const source = '''
/* explains the value */
int value = 1;
''';
    await _expectLint(source, '/*', messageContainsAll: const ['不要使用块注释']);
  }

  Future<void> test_directive_allowed() async {
    const source = '''
// ignore: unused_local_variable
int value = 1;
''';
    await assertNoDiagnostics(source);
  }

  Future<void> test_license_allowed() async {
    const source = '''
// Copyright 2026 OASX
// SPDX-License-Identifier: Apache-2.0
int value = 1;
''';
    await assertNoDiagnostics(source);
  }

  Future<void> test_block_license_allowed() async {
    const source = '''
/* SPDX-License-Identifier: Apache-2.0 */
int value = 1;
''';
    await assertNoDiagnostics(source);
  }

  Future<void> test_third_party_notice_allowed() async {
    const source = '''
// See THIRD_PARTY_NOTICES.md.
int value = 1;
''';
    await assertNoDiagnostics(source);
  }

  Future<void> test_block_l10n_allowed() async {
    const source = '''
/* l10n:keep developer-only text */
int value = 1;
''';
    await assertNoDiagnostics(source);
  }

  Future<void> test_missing_doc_rejected() async {
    const source = r'''
// docs/missing.md$1.1
int value = 1;
''';
    await _expectLint(source, '// docs', messageContainsAll: const ['文档不存在']);
  }

  Future<void> test_missing_section_rejected() async {
    const source = r'''
// docs/openspec/changes/comment-policy/design.md$9.9
int value = 1;
''';
    await _expectLint(
      source,
      '// docs',
      messageContainsAll: const ['没有编号 9.9'],
    );
  }

  Future<void> test_relative_path_rejected() async {
    const source = r'''
// docs/../architecture.md$11
int value = 1;
''';
    await _expectLint(source, '// docs', messageContainsAll: const ['仓库相对路径']);
  }

  Future<void> test_extra_text_rejected() async {
    const source = r'''
// docs/openspec/changes/comment-policy/design.md$1.1 extra
int value = 1;
''';
    await _expectLint(
      source,
      '// docs',
      messageContainsAll: const ['没有指向来源文档'],
    );
  }

  Future<void> test_empty_comment_rejected() async {
    const source = '''
//
int value = 1;
''';
    await _expectLint(source, '//', messageContainsAll: const ['没有指向来源文档']);
  }

  Future<void> test_section_number_is_exact() async {
    const source = r'''
// docs/openspec/changes/comment-policy/design.md$1.10
int value = 1;
''';
    await assertNoDiagnostics(source);
  }

  Future<void> test_generated_file_skipped() async {
    const source = '''
// GENERATED CODE - DO NOT MODIFY BY HAND
// this prose is allowed in generated files
int value = 1;
''';
    await assertNoDiagnostics(source);
  }

  Future<void> _expectLint(
    String source,
    String marker, {
    List<Pattern> messageContainsAll = const [],
  }) async {
    final offset = source.indexOf(marker);
    final end = source.indexOf('\n', offset);
    final length = (end == -1 ? source.length : end) - offset;
    await assertDiagnostics(source, [
      lint(offset, length, messageContainsAll: messageContainsAll),
    ]);
  }
}
