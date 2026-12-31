import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/file_system/overlay_file_system.dart';
import 'package:analyzer/file_system/physical_file_system.dart';
import 'package:analyzer/source/line_info.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  test('ui_state does not define, build or return Widgets', () async {
    final directory = Directory(p.normalize(p.absolute('lib/ui/ui_state')));
    final files = directory
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));
    final packages = File('.dart_tool/package_config.json').absolute;
    final config =
        jsonDecode(packages.readAsStringSync()) as Map<String, dynamic>;
    final flutter = packages.uri
        .resolve(config['flutterRoot'] as String)
        .toFilePath();
    final fixture = p.join(directory.path, 'widget_boundary_fixture.dart');
    final resources = OverlayResourceProvider(PhysicalResourceProvider.INSTANCE)
      ..setOverlay(
        fixture,
        content: """
import 'package:flutter/widgets.dart' as flutter;
import 'package:flutter_riverpod/flutter_riverpod.dart';

class Bad extends flutter.StatelessWidget {
  @override
  flutter.Widget build(flutter.BuildContext context) => const flutter.Text('bad');
}
final bad = Provider((ref) => const flutter.Text('bad'));
final good = Provider((ref) => 'good');
class Widget {}
final notFlutter = Widget();
""",
        modificationStamp: 1,
      );
    final collection = AnalysisContextCollection(
      includedPaths: [directory.path],
      sdkPath: p.join(flutter, 'bin', 'cache', 'dart-sdk'),
      resourceProvider: resources,
    );
    try {
      Future<Set<int>> check(String path) async {
        final result = await collection
            .contextFor(path)
            .currentSession
            .getResolvedUnit(path);
        expect(result, isA<ResolvedUnitResult>(), reason: path);
        final unit = result as ResolvedUnitResult;
        final visitor = _WidgetUses(unit.lineInfo.getLocation);
        unit.unit.accept(visitor);
        return visitor.lines;
      }

      expect(await check(fixture), {4, 6, 8});
      final violations = <String>[];
      for (final file in files) {
        for (final line in await check(p.normalize(file.path))) {
          violations.add('${p.relative(file.path)}:$line');
        }
      }
      expect(
        violations,
        isEmpty,
        reason: 'Keep Widgets in UI files, not ui_state.',
      );
    } finally {
      await collection.dispose();
    }
  });
}

class _WidgetUses extends GeneralizingAstVisitor<void> {
  _WidgetUses(this.location);

  final CharacterLocation Function(int) location;
  final lines = <int>{};

  void _record(AstNode node, DartType? type) {
    if (_containsWidget(type)) {
      lines.add(location(node.offset).lineNumber);
    }
  }

  @override
  void visitExpression(Expression node) {
    _record(node, node.staticType);
    super.visitExpression(node);
  }

  @override
  void visitNamedType(NamedType node) {
    _record(node, node.type);
    super.visitNamedType(node);
  }
}

bool _containsWidget(DartType? type) => switch (type) {
  InterfaceType() =>
    _isWidget(type) ||
        type.allSupertypes.any(_isWidget) ||
        type.typeArguments.any(_containsWidget),
  FunctionType() => _containsWidget(type.returnType),
  _ => false,
};

bool _isWidget(InterfaceType type) =>
    type.element.name == 'Widget' &&
    type.element.library.uri.toString() ==
        'package:flutter/src/widgets/framework.dart';
