// 每个测试文件最多 10 条测试：拆成小文件后 hottest 才能并行跑。见 docs/architecture.md$10
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:flutter_test/flutter_test.dart';

const _limit = 10;

void main() {
  group('正反例：计数只看真实 test(...) 调用', () {
    test('超过 $_limit 条（含 testWidgets）被拦', () {
      final source = StringBuffer('void main() {\n');
      for (var i = 0; i <= _limit; i++) {
        source.writeln('  testWidgets(\'t$i\', (tester) async {});');
      }
      source.writeln('}');
      expect(_countSource(source.toString()), _limit + 1);
    });

    test('恰好 $_limit 条通过', () {
      final source = StringBuffer('void main() {\n');
      for (var i = 0; i < _limit; i++) {
        source.writeln('  test(\'t$i\', () {});');
      }
      source.writeln('}');
      expect(_countSource(source.toString()), _limit);
    });

    test('分组里的 test 也计入', () {
      const source = '''
void main() {
  group('a', () {
    test('one', () {});
    test('two', () {});
    group('b', () {
      test('three', () {});
    });
  });
}''';
      expect(_countSource(source), 3);
    });

    test('循环里调用 test 只算一次声明', () {
      const source = '''
void main() {
  for (final x in [1, 2, 3]) {
    test('case \$x', () {});
  }
}''';
      expect(_countSource(source), 1);
    });

    test('字符串与注释里的 test( 不算', () {
      const source = '''
void main() {
  // test('in comment', () {});
  final s = 'test("in string", () {})';
  print(s);
}''';
      expect(_countSource(source), 0);
    });

    test('嵌套调用（如 testWidgets 第二个参数）只按声明计一次', () {
      const source = '''
void main() {
  testWidgets('a', (tester) async {
    await tester.pumpWidget(const SizedBox());
  });
}''';
      expect(_countSource(source), 1);
    });
  });

  test('每个测试文件不超过 $_limit 条测试', () {
    final violations = <String>[];
    for (final file in _testFiles(Directory('test'))) {
      final count = _testCount(file);
      if (count > _limit) {
        violations.add('${_posix(file.path)}: $count');
      }
    }
    expect(
      violations..sort(),
      isEmpty,
      reason:
          '每个 *_test.dart 最多 $_limit 条测试（按 test/testWidgets 调用计，循环内的也算）。'
          '把文件按主题拆小，hottest 才能并行跑。',
    );
  });
}

int _testCount(File file) => _countSource(file.readAsStringSync());

int _countSource(String source) {
  final unit = parseString(
    content: source,
    throwIfDiagnostics: false,
  ).unit;
  final visitor = _TestCallVisitor();
  unit.accept(visitor);
  return visitor.count;
}

class _TestCallVisitor extends RecursiveAstVisitor<void> {
  int count = 0;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final name = node.methodName.name;
    if (name == 'test' || name == 'testWidgets') count++;
    super.visitMethodInvocation(node);
  }
}

List<File> _testFiles(Directory directory) => directory
    .listSync(recursive: true)
    .whereType<File>()
    .where((file) => file.path.endsWith('_test.dart'))
    .toList();

String _posix(String path) => path.replaceAll('\\', '/');
