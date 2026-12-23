@TestOn('vm')
library;

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:style_lints/src/prefer_slider_draft.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(PreferSliderDraftTest);
  });
}

@reflectiveTest
class PreferSliderDraftTest extends AnalysisRuleTest {
  String _fileName = 'ui/fake.dart';

  @override
  String get testFileName => _fileName;

  @override
  void setUp() {
    rule = PreferSliderDraftRule();
    super.setUp();
  }

  Future<void> _addController() async {
    newFile('$testPackageLibPath/state/fake_controller.dart', '''
class FakeController {
  void setValue(double value) {}
  void commit(double value) {}
}
''');
  }

  Future<void> test_state_controller_call_in_on_changed_reported() async {
    await _addController();
    const source = '''
import 'package:test/state/fake_controller.dart';

class SettingsSliderTile {
  const SettingsSliderTile({
    required this.onChanged,
    required this.onChangeEnd,
  });

  final void Function(double) onChanged;
  final void Function(double) onChangeEnd;
}

void build(FakeController controller) {
  SettingsSliderTile(
    onChanged: (v) => controller.setValue(v),
    onChangeEnd: (v) => controller.commit(v),
  );
}
''';
    final start = source.indexOf('controller.setValue(v)');

    await assertDiagnostics(source, [
      lint(
        start,
        'controller.setValue(v)'.length,
        messageContainsAll: const ['onChanged', 'setValue'],
        correctionContains: 'onChangeEnd',
      ),
    ]);
  }

  Future<void> test_state_controller_tear_off_reported() async {
    await _addController();
    const source = '''
import 'package:test/state/fake_controller.dart';

class SettingsSliderTile {
  const SettingsSliderTile({
    required this.onChanged,
    required this.onChangeEnd,
  });

  final void Function(double) onChanged;
  final void Function(double) onChangeEnd;
}

void build(FakeController controller) {
  SettingsSliderTile(
    onChanged: controller.setValue,
    onChangeEnd: (v) => controller.commit(v),
  );
}
''';
    final start = source.indexOf('controller.setValue');

    await assertDiagnostics(source, [
      lint(start, 'controller.setValue'.length),
    ]);
  }

  Future<void> test_material_slider_on_changed_reported() async {
    await _addController();
    const source = '''
import 'package:test/state/fake_controller.dart';

class Slider {
  const Slider({required this.onChanged});

  final void Function(double) onChanged;
}

void build(FakeController controller) {
  Slider(onChanged: (v) => controller.setValue(v));
}
''';
    final start = source.indexOf('controller.setValue(v)');

    await assertDiagnostics(source, [
      lint(start, 'controller.setValue(v)'.length),
    ]);
  }

  Future<void> test_local_state_and_on_change_end_allowed() async {
    await _addController();
    const source = '''
import 'package:test/state/fake_controller.dart';

class SettingsSliderTile {
  const SettingsSliderTile({
    required this.onChanged,
    required this.onChangeEnd,
  });

  final void Function(double) onChanged;
  final void Function(double) onChangeEnd;
}

class LocalState {
  double draft = 0;

  void setState(void Function() update) => update();
  void updateDraft(double value) {
    draft = value;
  }
}

void build(FakeController controller, LocalState state) {
  SettingsSliderTile(
    onChanged: (v) => state.setState(() => state.updateDraft(v)),
    onChangeEnd: (v) => controller.commit(v),
  );
}
''';

    await assertNoDiagnostics(source);
  }

  Future<void> test_non_state_setter_allowed() async {
    await _addController();
    const source = '''
import 'package:test/state/fake_controller.dart';

class SettingsSliderTile {
  const SettingsSliderTile({
    required this.onChanged,
    required this.onChangeEnd,
  });

  final void Function(double) onChanged;
  final void Function(double) onChangeEnd;
}

class LocalModel {
  void setValue(double value) {}
}

void build(FakeController controller, LocalModel model) {
  SettingsSliderTile(
    onChanged: (v) => model.setValue(v),
    onChangeEnd: (v) => controller.commit(v),
  );
}
''';

    await assertNoDiagnostics(source);
  }
}
