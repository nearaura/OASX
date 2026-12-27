import 'package:style_lints/src/cli/ignore_info.dart';
import 'package:test/test.dart';

void main() {
  test('ignores the next line for the named rule', () {
    final info = IgnoreInfo.parse(
      '// ignore: no_hardcoded_chinese\nfinal a = 1;',
    );
    expect(info.isIgnored('no_hardcoded_chinese', 2), isTrue);
    expect(info.isIgnored('avoid_long_pump', 2), isFalse);
  });

  test('ignores the whole file with ignore_for_file', () {
    final info = IgnoreInfo.parse(
      '// ignore_for_file: no_hardcoded_chinese, avoid_long_pump\nfinal a = 1;',
    );
    expect(info.isIgnored('no_hardcoded_chinese', 2), isTrue);
    expect(info.isIgnored('avoid_long_pump', 2), isTrue);
    expect(info.isIgnored('test_file_naming', 2), isFalse);
  });

  test('ignores inline comments on the same line', () {
    final info = IgnoreInfo.parse("final a = 1; // ignore: prefer_exui_chain");
    expect(info.isIgnored('prefer_exui_chain', 1), isTrue);
  });

  test('accepts plugin-prefixed rule names', () {
    final info = IgnoreInfo.parse(
      '// ignore: style_lints/prefer_exui_chain\nfinal a = 1;',
    );
    expect(info.isIgnored('prefer_exui_chain', 2), isTrue);
  });
}
