@TestOn('vm')
library;

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:style_lints/src/no_provider_state_mirror.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(NoProviderStateMirrorTest);
  });
}

@reflectiveTest
class NoProviderStateMirrorTest extends AnalysisRuleTest {
  String _fileName = 'state/wide_screen_state.dart';

  @override
  String get testPackageRootPath => '$workspaceRootPath/app';

  @override
  String get testFileName => _fileName;

  @override
  void setUp() {
    rule = NoProviderStateMirrorRule();
    super.setUp();
    newPackage('riverpod').addFile('lib/riverpod.dart', '''
class Provider<T> {
  Provider<R> select<R>(R Function(T) selector) => Provider<R>();
}

class Ref {
  void listen<T>(Provider<T> provider, void Function(T?, T) listener) {}
}

abstract class AnyNotifier<T> {
  Ref get ref;
  T get state;
  set state(T value);
}
''');
    writeTestPackageConfig2();
  }

  Future<void> test_wholeValueReported() async {
    const write = 'this.state = value';
    final source = _source('ref.listen(source, (_, value) => $write);');
    await assertDiagnostics(source, [
      lint(source.indexOf(write), write.length),
    ]);
  }

  Future<void> test_selectedValueCopiedToOwnFieldReported() async {
    const write = 'state = state.copyWith(placement: next)';
    final source = _source('''
ref.listen(source.select((settings) => settings.placement), (_, next) {
  $write;
});
''');
    await assertDiagnostics(source, [
      lint(source.indexOf(write), write.length),
    ]);
  }

  Future<void> test_propertyCopiedThroughConstructorReported() async {
    const write = 'state = ViewState(placement: next.placement)';
    final source = _source('ref.listen(source, (_, next) => $write);');
    await assertDiagnostics(source, [
      lint(source.indexOf(write), write.length),
    ]);
  }

  Future<void> test_conditionIsNotCopied() async {
    await assertNoDiagnostics(
      _source('''
ref.listen(source, (_, next) {
  if (next.placement == 0) state = state.copyWith(placement: -1);
});
'''),
    );
  }

  Future<void> test_localStateIsNotOwnedProviderState() async {
    await assertNoDiagnostics(
      _source('''
ref.listen(source, (_, next) {
  var state = const ViewState();
  state = next;
  print(state);
});
'''),
    );
  }

  Future<void> test_unrelatedListenAllowed() async {
    await assertNoDiagnostics(
      _source('eventBus.listen(source, (_, next) => state = next);'),
    );
  }

  Future<void> test_externalNotifierStateIsNotOwnState() async {
    await assertNoDiagnostics(
      _source('ref.listen(source, (_, next) => other.state = next);'),
    );
  }

  Future<void> test_outsideStateDirectoryAllowed() async {
    _fileName = 'ui/fake.dart';
    await assertNoDiagnostics(
      _source('ref.listen(source, (_, next) => state = next);'),
    );
  }

  String _source(String inside) =>
      '''
import 'package:riverpod/riverpod.dart';

class ViewState {
  const ViewState({this.placement = 0});
  final int placement;
  ViewState copyWith({int? placement}) => ViewState(placement: placement ?? this.placement);
}

class EventBus {
  void listen<T>(Provider<T> provider, void Function(T?, T) listener) {}
}

abstract class Controller extends AnyNotifier<ViewState> {
  final source = Provider<ViewState>();
  final eventBus = EventBus();
  Controller get other;

  void build() {
    $inside
  }
}
''';
}
