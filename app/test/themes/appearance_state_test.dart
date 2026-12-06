import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:oasx/state/appearance_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('模式、配色来源与材质选择持久化，重启可恢复', () async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    await c.read(appearanceProvider.future);
    final actions = c.read(appearanceProvider.notifier);
    await actions.change(mode: 'dark', themeId: 'paper');
    await actions.change(preset: 'custom', hue: 120);
    expect(c.read(appearanceProvider).requireValue.themeId, isNull);
    final second = ProviderContainer();
    addTearDown(second.dispose);
    final state = await second.read(appearanceProvider.future);
    expect(state.mode, 'dark');
    expect(state.preset, 'custom');
    expect(state.hue, 120);
  });
  test('导入失败保留当前主题', () async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    await c.read(appearanceProvider.future);
    final a = c.read(appearanceProvider.notifier);
    await a.change(themeId: 'paper');
    await expectLater(a.importTheme(Uint8List(0)), throwsFormatException);
    expect(c.read(appearanceProvider).requireValue.themeId, 'paper');
  });
}
