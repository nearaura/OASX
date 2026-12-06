import '../common/app_overlay.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../common/navigator/menu_destination.dart';
import '../../state/appearance_state.dart';
import '../../themes/builtin_themes.dart';
import '../../themes/theme_pack.dart';
import '../../themes/theme_pack_validator.dart';
import '../../themes/theme_library.dart';
import '../themes/palette.dart';
import 'package:file_picker/file_picker.dart';

@RoutePage(name: 'AppearanceRoute')
class AppearancePage extends ConsumerWidget {
  const AppearancePage({super.key});

  static const path = 'settings/appearanceview';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'settings',
      id: 'appearance',
      label: '外观',
    ),
  };

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('操作失败：$e')));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(appearanceProvider);
    final actions = ref.read(appearanceProvider.notifier);
    return value.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('外观加载失败：$error'),
            TextButton(
              onPressed: () => ref.invalidate(appearanceProvider),
              child: const Text('重试'),
            ),
          ],
        ),
      ),
      data: (appearance) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: const Text('显示状态标签'),
            value: ref.watch(showStatusTagProvider),
            onChanged: ref.read(showStatusTagProvider.notifier).setVisible,
          ),
          if (appearance.problem != null) Text(appearance.problem!),
          ListTile(
            title: const Text('外观模式'),
            subtitle: Text(
              {'system': '跟随系统', 'light': '浅色', 'dark': '深色'}[appearance.mode]!,
            ),
            onTap: () => _run(context, () async {
              final selected = await showAppMenu<String>(
                context: context,
                items: const [
                  ('跟随系统', 'system'),
                  ('浅色', 'light'),
                  ('深色', 'dark'),
                ],
              );
              if (selected != null) await actions.change(mode: selected);
            }),
          ),
          ListTile(
            title: const Text('配色'),
            subtitle: Text(
              accentPresets[appearance.preset]?.$1 ??
                  (appearance.preset == 'custom' ? '自定义色相' : '壁纸取色'),
            ),
            onTap: () => _run(context, () async {
              final selected = await showAppMenu<String>(
                context: context,
                items: [
                  for (final e in accentPresets.entries) (e.value.$1, e.key),
                  ('自定义色相', 'custom'),
                  if (ref.read(wallpaperColorProvider).value != null)
                    ('壁纸取色', 'wallpaper'),
                ],
              );
              if (selected != null) await actions.change(preset: selected);
            }),
          ),
          if (appearance.preset == 'custom')
            Slider(
              value: appearance.hue,
              min: 0,
              max: 360,
              divisions: 360,
              label: '色相 ${appearance.hue.round()}',
              onChanged: (v) => _run(context, () => actions.change(hue: v)),
            ),
          const SizedBox(height: 16),
          ListTile(
            title: const Text('材质'),
            subtitle: Text(
              {
                'glass': '磨砂玻璃',
                'paper': '纸面',
                'flat': '平面',
                'outlined': '线框',
              }[appearance.material.name]!,
            ),
            onTap: () => _run(context, () async {
              final selected = await showAppMenu<SurfacePreset>(
                context: context,
                items: const [
                  ('磨砂玻璃', SurfacePreset.glass),
                  ('纸面', SurfacePreset.paper),
                  ('平面', SurfacePreset.flat),
                  ('线框', SurfacePreset.outlined),
                ],
              );
              if (selected != null) {
                await actions.change(material: selected, clearTheme: true);
              }
            }),
          ),
          const SizedBox(height: 24),
          Text('主题包', style: Theme.of(context).textTheme.titleMedium),
          for (final pack in builtInThemes.values)
            RadioListTile<String>(
              title: Text(pack.name),
              value: pack.id,
              groupValue: appearance.themeId,
              onChanged: (v) => _run(context, () => actions.change(themeId: v)),
            ),
          for (final id in ThemeLibrary(
            ref.watch(preferencesProvider).requireValue,
          ).ids)
            ListTile(
              title: Text(id),
              selected: appearance.themeId == 'user:$id',
              onTap: () =>
                  _run(context, () => actions.change(themeId: 'user:$id')),
              trailing: IconButton(
                tooltip: '删除主题',
                icon: const Icon(Icons.delete_outlined),
                onPressed: () => _run(context, () => actions.removeTheme(id)),
              ),
            ),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.file_open_outlined),
                label: const Text('导入主题'),
                onPressed: () => _run(context, () async {
                  final result = await FilePicker.platform.pickFiles(
                    type: FileType.custom,
                    allowedExtensions: ['zip'],
                    withData: true,
                  );
                  if (result != null) {
                    final bytes = result.files.single.bytes;
                    if (bytes == null) throw const FormatException('无法读取主题文件');
                    await actions.importTheme(bytes);
                  }
                }),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.file_download_outlined),
                label: const Text('导出主题'),
                onPressed: () => _run(context, () async {
                  final pack =
                      appearance.installed ??
                      InstalledTheme(appearance.pack, {});
                  await FilePicker.platform.saveFile(
                    fileName: '${pack.pack.id}.zip',
                    type: FileType.custom,
                    allowedExtensions: ['zip'],
                    bytes: exportTheme(pack),
                  );
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
