import 'package:analyzer/error/error.dart';
import 'package:style_lints/src/no_hardcoded_chinese.dart';
import 'package:test/test.dart';

void main() {
  test('硬编码中文按 WARNING 报告', () {
    expect(NoHardcodedChineseRule.code.severity, DiagnosticSeverity.WARNING);
  });

  test('只检查 lib 业务代码，跳过译文表、测试、生成物与备份', () {
    expect(
      NoHardcodedChineseRule.shouldCheck(
        r'C:\repo\app\lib\ui\home\home_view.dart',
      ),
      isTrue,
    );
    expect(
      NoHardcodedChineseRule.shouldCheck(
        '/repo/app/lib/l10n/base_messages.dart',
      ),
      isFalse,
    );
    expect(
      NoHardcodedChineseRule.shouldCheck('/repo/app/test/ui/home_test.dart'),
      isFalse,
    );
    expect(
      NoHardcodedChineseRule.shouldCheck('/repo/app/lib/ui/home_view.g.dart'),
      isFalse,
    );
    expect(
      NoHardcodedChineseRule.shouldCheck('/repo/app/lib/ui/home_view.gr.dart'),
      isFalse,
    );
    expect(
      NoHardcodedChineseRule.shouldCheck('/repo/app/lib-bak/views/old.dart'),
      isFalse,
    );
    expect(
      NoHardcodedChineseRule.shouldCheck(
        '/repo/packages/style_lints/lib/src/no_hardcoded_chinese.dart',
      ),
      isFalse,
    );
  });
}
