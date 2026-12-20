import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/appearance_state.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/themes/accent.dart';
import 'package:oasx/themes/theme_library.dart';
import 'package:oasx/themes/theme_pack.dart';
import 'package:oasx/ui/common/app_overlay.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/settings/settings_widgets.dart';
import 'package:oasx/ui/settings/wallpaper_section.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:oasx/ui/themes/theme_reveal.dart';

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
    } on Object catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('操作失败：$e')));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(appearanceProvider);
    final actions = ref.read(appearanceProvider.notifier);
    final mode = ref.watch(settingsProvider).themeMode;
    final glassMode = ref.watch(settingsProvider).glassRenderMode;
    final installed = ref.watch(userThemesProvider);
    final wallpaperAvailable = ref.watch(wallpaperAccentProvider).value != null;
    final selectedId = appearance.themePackId;
    final selectedPack = selectedId == null
        ? null
        : ref.watch(themePackByIdProvider(selectedId));
    final unavailable =
        selectedPack is AsyncData<ThemePack?> && selectedPack.value == null;
    final activePack = ref.watch(activeThemePackProvider);
    Future<void> selectThemePack(String? id) => _run(
      context,
      () => ThemeRevealHost.run(context, () => actions.selectThemePack(id)),
    );
    Future<void> refreshLibrary() async {
      ref.invalidate(userThemesProvider);
      final id = ref.read(appearanceProvider).themePackId;
      if (id != null) {
        ref.invalidate(themePackByIdProvider(id));
        ref.invalidate(themeLoadedFontsProvider(id));
      }
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SettingsSection(
          title: '外观',
          children: [
            SettingsSwitchTile(
              title: '显示状态标签',
              value: ref.watch(showStatusTagProvider),
              onChanged: ref.read(showStatusTagProvider.notifier).setVisible,
            ),
            SettingsTile(
              title: '外观模式',
              subtitle: switch (mode) {
                ThemeMode.system => '跟随系统',
                ThemeMode.light => '浅色',
                ThemeMode.dark => '深色',
              },
              onTap: () => _run(context, () async {
                final selected = await showAppMenu<ThemeMode>(
                  context: context,
                  items: const [
                    ('跟随系统', ThemeMode.system),
                    ('浅色', ThemeMode.light),
                    ('深色', ThemeMode.dark),
                  ],
                );
                if (selected != null && context.mounted) {
                  final settings = ref.read(settingsProvider.notifier);
                  await ThemeRevealHost.run(
                    context,
                    () => settings.setThemeMode(selected),
                  );
                }
              }),
            ),
            SettingsTile(
              title: '玻璃渲染',
              subtitle: switch (glassMode) {
                GlassRenderMode.auto => '自动（按平台能力选择）',
                GlassRenderMode.premium => '最高（premium 折射与色散）',
                GlassRenderMode.standard => '标准（轻量毛玻璃）',
              },
              onTap: () => _run(context, () async {
                final selected = await showAppMenu<GlassRenderMode>(
                  context: context,
                  items: const [
                    ('自动', GlassRenderMode.auto),
                    ('最高', GlassRenderMode.premium),
                    ('标准', GlassRenderMode.standard),
                  ],
                );
                if (selected != null) {
                  await ref
                      .read(settingsProvider.notifier)
                      .setGlassRenderMode(selected);
                }
              }),
            ),
          ],
        ),
        SettingsSection(
          title: '配色',
          children: [
            SettingsTile(
              title: '配色',
              subtitle: activePack == null
                  ? switch (appearance.source) {
                      AccentSource.preset => AppAccent.preset(
                        appearance.presetId,
                      ).label,
                      AccentSource.custom => '自定义色相',
                      AccentSource.wallpaper => '壁纸取色',
                    }
                  : ref.watch(accentProvider).label,
              onTap: () => _run(context, () async {
                final selected = await showAppMenu<String>(
                  context: context,
                  items: [
                    for (final accent in AppAccent.presets)
                      (accent.label, accent.id),
                    ('自定义色相', 'custom'),
                    if (wallpaperAvailable) ('壁纸取色', 'wallpaper'),
                  ],
                );
                if (selected == null) return;
                if (selected == 'custom') {
                  await actions.selectCustom();
                } else if (selected == 'wallpaper') {
                  await actions.selectWallpaper();
                } else {
                  await actions.selectPreset(selected);
                }
              }),
            ),
            if (appearance.source == AccentSource.custom &&
                appearance.themePackId == null)
              Slider(
                value: HSVColor.fromColor(Color(appearance.customColor)).hue,
                min: 0,
                max: 360,
                divisions: 360,
                padding: EdgeInsets.zero,
                onChanged: (hue) => _run(
                  context,
                  () => actions.selectCustom(
                    HSVColor.fromAHSV(1, hue, .5, .65).toColor().toARGB32(),
                  ),
                ),
              ).paddingOnly(left: 16, top: 6, right: 16, bottom: 14),
          ],
        ),
        const SettingsSection(
          title: '壁纸',
          footer: Text(
            '用于除启动门外的所有页面。提亮在浅色模式、压暗在深色模式下各自生效。'
            'PNG、JPEG、WebP，15 MB 以内，不支持动图。',
          ),
          children: [WallpaperSection()],
        ),
        SettingsSection(
          title: '主题包',
          children: [
            SettingsTile(
              title: '默认玻璃',
              subtitle: unavailable ? '原主题已不可用，请重新选择或导入。' : null,
              selected: selectedId == null || unavailable,
              onTap: () => selectThemePack(null),
            ),
            for (final pack in ThemePack.builtIns)
              SettingsTile(
                title: pack.displayName(AppLocale.languageCode),
                selected: appearance.themePackId == pack.id,
                onTap: () => selectThemePack(pack.id),
              ),
            ...installed.when(
              loading: () => [
                const LinearProgressIndicator().paddingSymmetric(vertical: 12),
              ],
              error: (error, _) => [
                SettingsTile(
                  title: '主题加载失败：$error',
                  trailing: TextButton(
                    onPressed: () => ref.invalidate(userThemesProvider),
                    child: const Text('重试'),
                  ),
                  chevron: false,
                ),
              ],
              data: (packs) => [
                for (final pack in packs)
                  SettingsTile(
                    title: pack.displayName(AppLocale.languageCode),
                    subtitle: pack.description.isEmpty
                        ? null
                        : pack.description,
                    selected: appearance.themePackId == pack.id,
                    trailing: [
                      if (appearance.themePackId == pack.id)
                        Icon(
                          AppIcons.selected,
                          size: 18,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      IconButton(
                        tooltip: '删除主题',
                        icon: const Icon(Icons.delete_outline),
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                        onPressed: () => _run(context, () async {
                          await ref.read(themeLibraryProvider).remove(pack.id);
                          if (ref.read(appearanceProvider).themePackId ==
                              pack.id) {
                            await actions.selectThemePack(null);
                          }
                          await refreshLibrary();
                        }),
                      ),
                    ].row(mainAxisSize: MainAxisSize.min),
                    chevron: false,
                    onTap: () => selectThemePack(pack.id),
                  ),
              ],
            ),
            SettingsTile(
              icon: Icons.file_open_outlined,
              title: '导入主题',
              onTap: () => _run(context, () async {
                final files = await FilePicker.pickFiles(
                  type: FileType.custom,
                  allowedExtensions: ['zip'],
                );
                if (files.isEmpty) return;
                final bytes = await files.single.readAsBytes();
                final saved = await ref
                    .read(themeLibraryProvider)
                    .installBytes(bytes);
                await actions.selectThemePack(saved.id);
                await refreshLibrary();
              }),
            ),
            SettingsTile(
              icon: Icons.file_download_outlined,
              title: '导出主题',
              onTap: () => _run(context, () async {
                final library = ref.read(themeLibraryProvider);
                final id = ref.read(appearanceProvider).themePackId;
                final Uint8List bytes;
                if (id != null) {
                  bytes = await library.exportBytes(id);
                } else {
                  final accent = ref.read(accentProvider);
                  final pack = ThemePack(
                    id: 'default-glass',
                    name: 'OASX',
                    palette: ThemePaletteSpec(
                      seed: accent.seed.toARGB32(),
                      seedDark: accent.seedDark.toARGB32(),
                      tintHue: accent.tintHue,
                      tintChroma: accent.tintChroma,
                    ),
                  );
                  final archive = Archive()
                    ..add(
                      ArchiveFile.bytes(
                        'theme.json',
                        utf8.encode(jsonEncode(pack.toJson())),
                      ),
                    );
                  bytes = Uint8List.fromList(ZipEncoder().encode(archive));
                }
                await FilePicker.saveFile(
                  fileName: '${id ?? 'default-glass'}.zip',
                  allowedExtensions: ['zip'],
                  mimeType: 'application/zip',
                  bytes: bytes,
                );
              }),
            ),
          ],
        ),
      ],
    );
  }
}
