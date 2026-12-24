import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/update/app_version.dart';

void main() {
  test('版本号按 semver 与构建号排序', () {
    AppVersion parse(String value) => AppVersion.tryParse(value)!;

    expect(parse('1.2.3-alpha').compareTo(parse('1.2.3')), lessThan(0));
    expect(
      parse('1.2.3-alpha.2').compareTo(parse('1.2.3-alpha.10')),
      lessThan(0),
    );
    expect(parse('1.2.4').compareTo(parse('1.2.3')), greaterThan(0));
    expect(parse('1.2.3+9').compareTo(parse('1.2.3+10')), lessThan(0));
    expect(parse('1.2.3').compareTo(parse('1.2.3+0')), 0);
    expect(parse('1.3.0').compareTo(parse('1.3.0+202612231430')), lessThan(0));
  });

  test('版本名称不带构建号，构建号可单独覆盖', () {
    final version = AppVersion.tryParse('v1.4.0-beta.1+202612231430')!;
    expect(version.name, '1.4.0-beta.1');
    expect(version.build, 202612231430);
    expect(version.withBuild(42).toString(), '1.4.0-beta.1+42');
    expect(version.withBuild(null).toString(), '1.4.0-beta.1');
  });

  test('非法版本文本被拒绝', () {
    expect(AppVersion.tryParse(''), isNull);
    expect(AppVersion.tryParse('1'), isNull);
    expect(AppVersion.tryParse('1.2.3-'), isNull);
    expect(AppVersion.tryParse('1.2.3-alpha..1'), isNull);
    expect(AppVersion.tryParse('release-1.2.3'), isNull);
  });
}
