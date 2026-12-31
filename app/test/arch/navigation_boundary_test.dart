import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('navigation contract: only the adapter can call page routing APIs', () {
    final violations = <String>[];
    for (final source in Directory(
      'lib',
    ).listSync(recursive: true).whereType<File>()) {
      final file = source.path.replaceAll(r'\', '/');
      if (!file.endsWith('.dart') ||
          RegExp(r'\.(g|gr|freezed)\.dart$').hasMatch(file)) {
        continue;
      }
      final parsed = parseString(
        content: source.readAsStringSync(),
        throwIfDiagnostics: false,
      );
      parsed.unit.accept(_Calls(file, violations));
    }
    expect(violations, isEmpty);
    expect(
      File('lib/state/navigation_state.dart').readAsStringSync(),
      isNot(contains('package:oasx/store/')),
    );
  });
}

class _Calls extends RecursiveAstVisitor<void> {
  _Calls(this.file, this.violations);

  final String file;
  final List<String> violations;

  bool get _adapter =>
      file == 'lib/ui/skeleton/router/app_router.dart' ||
      file == 'lib/ui/skeleton/router/page_navigation.dart';

  static const _pathMethods = {
    'navigatePath',
    'navigateToPath',
    'pushPath',
    'replacePath',
    'pushPathAndPopUntil',
    'navigateNamed',
    'pushNamed',
    'replaceNamed',
    'replaceNamedRoute',
    'pushNamedAndPopUntil',
  };
  static const _typedMethods = {
    'navigate',
    'navigateTo',
    'pushRoute',
    'replaceRoute',
    'push',
    'replace',
    'navigateAll',
    'pushAll',
    'replaceAll',
    'pushAndPopUntil',
    'popAndPush',
    'pop',
    'maybePop',
    'maybePopTop',
    'popUntil',
    'removeRoute',
    'back',
  };

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final name = node.methodName.name;
    final receiver = node.realTarget?.toSource() ?? '';
    final router = RegExp(
      r'\b(?:router|watchRouter|tabsRouter|childRouter|rootRouter|appRouterProvider|navigationDriverProvider|AutoRouter|StackRouter|RouterScope)\b',
    ).hasMatch(receiver);
    final typedRoute = node.argumentList.arguments.firstOrNull?.toSource();
    final generatedArgument =
        typedRoute != null &&
        RegExp(r'^\[?(?:const )?\w+Route\(').hasMatch(typedRoute);
    final flutterPush =
        name == 'push' &&
        receiver.startsWith('Navigator.') &&
        !file.startsWith('lib/ui/common/wallpaper/');
    if (_pathMethods.contains(name)) {
      if (!_adapter || !name.endsWith('Path')) _fail(node);
      _absolute(node);
    } else if (name == 'path' && receiver == 'DeepLink') {
      if (!_adapter) _fail(node);
      _absolute(node);
    } else if (name == 'open' && receiver.contains('navigationProvider')) {
      _absolute(node);
    } else if (_typedMethods.contains(name) &&
            (router ||
                (_adapter && receiver.isEmpty) ||
                generatedArgument ||
                const {
                  'navigateTo',
                  'pushRoute',
                  'replaceRoute',
                }.contains(name)) ||
        flutterPush) {
      if (!(_adapter && name == 'removeRoute' && receiver == 'child') &&
          !(_adapter && receiver == 'super' && name == 'maybePopTop')) {
        _fail(node);
      }
    } else if (receiver == 'DeepLink' &&
        const {'single', 'list'}.contains(name)) {
      _fail(node);
    }
    super.visitMethodInvocation(node);
  }

  void _absolute(MethodInvocation node) {
    final path = node.argumentList.arguments.firstOrNull;
    if (path is StringLiteral &&
            !path
                .toSource()
                .replaceFirst(RegExp(r'''^(?:r)?['"]+'''), '')
                .startsWith('/') ||
        path is MethodInvocation && path.methodName.name == 'substring') {
      _fail(node);
    }
  }

  void _fail(MethodInvocation node) =>
      violations.add('$file: ${node.toSource()}');
}
