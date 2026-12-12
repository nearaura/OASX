import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/themes/legacy_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../store/support/storage_test_support.dart';

/// 旧 `shared_preferences` 键到 `kv` 的迁移，见
/// `docs/openspec/changes/storage-architecture/tasks.md` 第 4 节。
void main() {
  late StructuredStore store;

  setUp(() {
    final database = openTestStructuredStore();
    store = database.store;
    addTearDown(database.close);
  });

  test('只有旧键：写入新键并清掉旧键', () async {
    SharedPreferences.setMockInitialValues({
      'theme_mode': 'dark',
      'appearance.accent_source': 'custom',
      'appearance.preset': 'daiqing',
      'appearance.custom_color': 0xff22aa44,
      'wallpaper_custom': '{"path":"a.png","width":10,"height":20}',
    });
    await migrateLegacyPreferences(store);

    expect((await store.read('ui.theme_mode'))!.valueJson, 'dark');
    expect((await store.read('ui.appearance'))!.valueJson, contains('daiqing'));
    expect((await store.read('ui.wallpaper'))!.valueJson, contains('a.png'));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty);
  });

  test('只有新键：不动已有数据', () async {
    SharedPreferences.setMockInitialValues({'theme_mode': 'light'});
    await store.write('ui.theme_mode', '"dark"', domain: 'ui');
    await migrateLegacyPreferences(store);

    expect((await store.read('ui.theme_mode'))!.valueJson, '"dark"');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('theme_mode'), isNull);
  });

  test('旧键和新键同时存在：保留新键、清掉旧键', () async {
    SharedPreferences.setMockInitialValues({
      'theme_mode': 'light',
      'appearance.preset': 'paper',
    });
    await store.write('ui.appearance', '{"source":"custom"}', domain: 'ui');
    await migrateLegacyPreferences(store);

    expect((await store.read('ui.appearance'))!.valueJson, contains('custom'));
    expect((await store.read('ui.theme_mode'))!.valueJson, 'light');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty);
  });

  test('壁纸 JSON 坏了：保留旧键，不写坏数据', () async {
    SharedPreferences.setMockInitialValues({'wallpaper_custom': '{not json'});
    await migrateLegacyPreferences(store);

    expect(await store.read('ui.wallpaper'), isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('wallpaper_custom'), '{not json');
  });

  test('迁移不把秘密值复制进 kv', () async {
    SharedPreferences.setMockInitialValues({
      'theme_mode': 'dark',
      'password': 'secret',
      'appearance.notify_color': 42,
    });
    await migrateLegacyPreferences(store);

    final keys = (await store.readDomain('ui')).map((r) => r.key);
    expect(keys, ['ui.theme_mode']);
    expect((await store.read('ui.theme_mode'))!.valueJson, 'dark');
  });
}
