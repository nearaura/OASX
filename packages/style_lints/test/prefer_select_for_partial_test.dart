@TestOn('vm')
library;

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:style_lints/src/prefer_select_for_partial.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(PreferSelectForPartialTest);
  });
}

@reflectiveTest
class PreferSelectForPartialTest extends AnalysisRuleTest {
  @override
  String get testPackageRootPath => '$workspaceRootPath/app';

  @override
  String get testFileName => 'ui/test.dart';

  @override
  void setUp() {
    rule = PreferSelectForPartialRule();
    super.setUp();
    newPackage('riverpod').addFile('lib/riverpod.dart', '''
class Provider<T> {
  Provider(T Function(Object) create);
  Provider<R> select<R>(R Function(T) selector) =>
      Provider<R>((_) => throw '');
}

class WidgetRef {
  T watch<T>(Provider<T> provider) => throw '';
}

class Ref {
  T watch<T>(Provider<T> provider) => throw '';
}

class AsyncValue<T> {
  T? get value => null;
  R when<R>({required R Function(T) data, required R Function(Object) error}) =>
      throw '';
}
''');
    writeTestPackageConfig2();
  }

  String _source(String statement) =>
      '''
import 'package:riverpod/riverpod.dart';

class Widget {}
Widget Text(String text) => Widget();
Widget UserView(User user) => Widget();

class User {
  String get name => '';
  int get age => 0;
  String get email => '';
}

class Value<T> {
  R when<R>({required R Function(T) data, required R Function(Object) error}) =>
      throw '';
}

final userProvider = Provider<User>((ref) => User());
final valueProvider = Provider<Value<User>>((ref) => Value<User>());

Widget build(WidgetRef ref) {
  $statement
}
''';

  Future<void> test_singleFieldReported() async {
    const watch = 'ref.watch(userProvider)';
    final source = _source('final user = $watch;\nreturn Text(user.name);');
    await assertDiagnostics(source, [
      lint(source.indexOf(watch), watch.length),
    ]);
  }

  Future<void> test_twoFieldsReported() async {
    const watch = 'ref.watch(userProvider)';
    final source = _source(
      'final user = $watch;\nreturn Text("\${user.name}\${user.age}");',
    );
    await assertDiagnostics(source, [
      lint(source.indexOf(watch), watch.length),
    ]);
  }

  Future<void> test_alreadySelectedNotReported() async {
    await assertNoDiagnostics(
      _source(
        "final name = ref.watch(userProvider.select((u) => u.name));\n"
        'return Text(name);',
      ),
    );
  }

  Future<void> test_whenCallNotReported() async {
    await assertNoDiagnostics(
      _source(
        'final value = ref.watch(valueProvider);\n'
        "return value.when(data: (_) => Text('ok'), error: (_) => Text('err'));",
      ),
    );
  }

  Future<void> test_wholeValuePassedNotReported() async {
    await assertNoDiagnostics(
      _source('final user = ref.watch(userProvider);\nreturn UserView(user);'),
    );
  }

  Future<void> test_threeFieldsNotReported() async {
    await assertNoDiagnostics(
      _source(
        'final user = ref.watch(userProvider);\n'
        'return Text("\${user.name}\${user.age}\${user.email}");',
      ),
    );
  }

  Future<void> test_asyncValueNotReported() async {
    final source = '''
import 'package:riverpod/riverpod.dart';

class Widget {}
Widget Text(String text) => Widget();

class User {
  String get name => '';
}

final asyncProvider = Provider<AsyncValue<User>>((ref) => AsyncValue<User>());

Widget build(WidgetRef ref) {
  final value = ref.watch(asyncProvider);
  return Text(value.value?.name ?? '');
}
''';
    await assertNoDiagnostics(source);
  }

  Future<void> test_providerRefWatchNotReported() async {
    await assertNoDiagnostics(
      _source('final user = ref.watch(userProvider);\nreturn Text(user.name);')
          .replaceFirst('WidgetRef ref', 'Ref ref'),
    );
  }

  Future<void> test_methodTearOffNotReported() async {
    final source = '''
import 'package:riverpod/riverpod.dart';

class Widget {}
Widget Text(String text) => Widget();

class Service {
  String read() => '';
}

final serviceProvider = Provider<Service>((ref) => Service());

Widget build(WidgetRef ref) {
  final service = ref.watch(serviceProvider);
  final reader = service.read;
  return Text(reader());
}
''';
    await assertNoDiagnostics(source);
  }

  Future<void> test_nonRiverpodWatchNotReported() async {
    final source = '''
class Widget {}
Widget Text(String text) => Widget();

class Store {
  User watch(Provider provider) => User();
}

class User {
  String get name => '';
}

class Provider {}

Widget build(Store store) {
  final user = store.watch(Provider());
  return Text(user.name);
}
''';
    await assertNoDiagnostics(source);
  }
}
