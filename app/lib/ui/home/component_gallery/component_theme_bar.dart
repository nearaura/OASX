import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/appearance_state.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/ui/common/app_overlay.dart';
import 'package:oasx/ui/themes/theme.dart';

// 展示页的外观入口:只调用现有设置,不自己保存主题状态(docs/openspec/ changes/component-system/design.md §11.3)。 见 docs/openspec/changes/component-system/design.md
class ComponentThemeBar extends ConsumerWidget {
  const ComponentThemeBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return [
      OutlinedButton.icon(
        onPressed: () => _pickMode(context, ref),
        icon: Icon(Icons.brightness_6_outlined, color: muted),
        label: Text('外观：${_modeLabel(ref.watch(settingsProvider).themeMode)}'),
      ),
      OutlinedButton.icon(
        onPressed: () => _pickAccent(context, ref),
        icon: Icon(Icons.palette_outlined, color: muted),
        label: Text('配色：${ref.watch(accentProvider).label}'),
      ),
    ].column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
    );
  }

  Future<void> _pickMode(BuildContext context, WidgetRef ref) async {
    final picked = await showAppMenu<ThemeMode>(
      context: context,
      items: const [
        ('跟随系统', ThemeMode.system),
        ('浅色', ThemeMode.light),
        ('深色', ThemeMode.dark),
      ],
    );
    if (picked == null || !context.mounted) return;
    await ThemeRevealHost.run(
      context,
      () => ref.read(settingsProvider.notifier).setThemeMode(picked),
    );
  }

  Future<void> _pickAccent(BuildContext context, WidgetRef ref) async {
    final picked = await showAppMenu<String>(
      context: context,
      items: [
        for (final accent in AppAccent.presets) (accent.label, accent.id),
      ],
    );
    if (picked == null || !context.mounted) return;
    await ThemeRevealHost.run(
      context,
      () => ref.read(appearanceProvider.notifier).selectPreset(picked),
    );
  }
}

String _modeLabel(ThemeMode mode) => switch (mode) {
  ThemeMode.system => '跟随系统',
  ThemeMode.light => '浅色',
  ThemeMode.dark => '深色',
};
