import 'package:flutter_test/flutter_test.dart';
import 'package:oas_platform/src/autostart_client_io.dart';

void main() {
  const executable = r'C:\Program Files\OASX\oasx.exe';

  test('启动项的值是带引号的绝对路径', () {
    expect(
      startupCommandFor(executable),
      '"C:\\Program Files\\OASX\\oasx.exe"',
    );
  });

  test('从启动项值里取出可执行文件路径', () {
    expect(executablePathOf('"C:\\Apps\\oasx.exe"'), r'C:\Apps\oasx.exe');
    expect(executablePathOf(r'C:\Apps\oasx.exe'), r'C:\Apps\oasx.exe');
    expect(executablePathOf(null), isNull);
    expect(executablePathOf('   '), isNull);
  });

  test('只有指向当前 exe 且未被停用才算已启用', () {
    const approvalEnabled = [2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
    const approvalDisabled = [3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];

    expect(
      isEnabledAtStartup(
        command: startupCommandFor(executable),
        approval: null,
        executablePath: executable,
      ),
      isTrue,
    );
    expect(
      isEnabledAtStartup(
        command: '"C:\\PROGRAM FILES\\oasx\\OASX.EXE"',
        approval: null,
        executablePath: executable,
      ),
      isTrue,
    );
    expect(
      isEnabledAtStartup(
        command: '"C:/Program Files/OASX/oasx.exe"',
        approval: null,
        executablePath: executable,
      ),
      isTrue,
    );
    expect(
      isEnabledAtStartup(
        command: '"C:\\Old\\oasx.exe"',
        approval: null,
        executablePath: executable,
      ),
      isFalse,
    );
    expect(
      isEnabledAtStartup(
        command: null,
        approval: null,
        executablePath: executable,
      ),
      isFalse,
    );
    expect(
      isEnabledAtStartup(
        command: startupCommandFor(executable),
        approval: approvalEnabled,
        executablePath: executable,
      ),
      isTrue,
    );
    expect(
      isEnabledAtStartup(
        command: startupCommandFor(executable),
        approval: approvalDisabled,
        executablePath: executable,
      ),
      isFalse,
    );
    expect(
      isEnabledAtStartup(
        command: startupCommandFor(executable),
        approval: const [],
        executablePath: executable,
      ),
      isTrue,
    );
  });

  test('只有已知返回值能判定打包身份', () {
    expect(isPackagedFromProbe(122), isTrue);
    expect(isPackagedFromProbe(15700), isFalse);
    expect(isPackagedFromProbe(5), isNull);
  });

  test('UTF-16LE 解码到终止符为止', () {
    expect(decodeUtf16Le([0x4f, 0, 0x41, 0, 0x53, 0, 0x58, 0, 0, 0]), 'OASX');
    expect(decodeUtf16Le(const []), isEmpty);
  });
}
