import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/themes/theme_pack.dart';
import 'package:oasx/themes/builtin_themes.dart';
import 'package:oasx/themes/theme_pack_validator.dart';

Uint8List zip(Map<String, List<int>> files) {
  final a = Archive();
  for (final e in files.entries) {
    a.add(ArchiveFile(e.key, e.value.length, e.value));
  }
  return Uint8List.fromList(ZipEncoder().encode(a));
}

Map<String, Object?> minimal() => {'schema': 1, 'id': 'sample', 'name': '示例'};
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('最小主题补齐六个空分区且不暴露可变映射', () {
    final raw = minimal()..['palette'] = {'seed': '#726291'};
    final p = ThemePack.parse(raw);
    expect(p.sections.keys, containsAll(themeSections));
    expect(
      () => p.section('palette')['seed'] = '#000000',
      throwsUnsupportedError,
    );
    (raw['palette'] as Map)['seed'] = '#000000';
    expect(p.section('palette')['seed'], '#726291');
  });
  test('所有内置主题可往返解析且继承导出为独立主题', () {
    for (final p in builtInThemes.values) {
      expect(ThemePack.parse(p.toJson()).toJson(), p.toJson());
    }
    final p = ThemePack.parse({
      ...minimal(),
      'extends': 'paper',
      'palette': {'seed': '#112233'},
    }, builtIns: builtInThemes);
    expect(p.section('surfaces')['preset'], 'paper');
    expect(p.section('palette')['seed'], '#112233');
    expect(p.toJson().containsKey('extends'), isFalse);
    expect(
      () => ThemePack.parse({
        ...minimal(),
        'extends': 'not-installed',
      }, builtIns: builtInThemes),
      throwsFormatException,
    );
  });
  test('拒绝未知字段、无效数值、素材路径和枚举', () {
    for (final raw in [
      {...minimal(), 'extra': true},
      {
        ...minimal(),
        'surfaces': {'preset': 'liquid'},
      },
      {
        ...minimal(),
        'surfaces': {'chromeBlur': 41},
      },
      {
        ...minimal(),
        'surfaces': {'backdropImage': '../bad.png'},
      },
      {
        ...minimal(),
        'palette': {
          'light': {'unknown': '#123456'},
        },
      },
    ]) {
      expect(() => ThemePack.parse(raw), throwsFormatException);
    }
  });
  test('最小 ZIP 可导入并展开导出再导入', () async {
    final data = zip({
      'theme.json': utf8.encode(jsonEncode({...minimal(), 'extends': 'paper'})),
    });
    final p = await validateThemeArchive(data);
    final again = await validateThemeArchive(exportTheme(p));
    expect(again.pack.toJson(), p.pack.toJson());
  });
  test('拒绝路径穿越、缺失素材和额外文件', () async {
    for (final files in [
      {'../theme.json': utf8.encode(jsonEncode(minimal()))},
      {
        'theme.json': utf8.encode(
          jsonEncode({
            ...minimal(),
            'surfaces': {'backdropImage': 'missing.png'},
          }),
        ),
      },
      {
        'theme.json': utf8.encode(jsonEncode(minimal())),
        'extra.txt': [1],
      },
    ]) {
      await expectLater(
        validateThemeArchive(zip(files)),
        throwsFormatException,
      );
    }
  });
}
