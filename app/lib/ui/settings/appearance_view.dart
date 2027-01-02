import 'dart:async';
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
import 'package:oasx/themes/page_transition_style.dart';
import 'package:oasx/themes/submenu_icon_style.dart';
import 'package:oasx/themes/surfaces.dart';
import 'package:oasx/themes/theme_library.dart';
import 'package:oasx/themes/theme_pack.dart';
import 'package:oasx/ui/common/app_overlay.dart';
import 'package:oasx/ui/common/feedback.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/common/style/style_gap.dart';
import 'package:oasx/ui/settings/settings_widgets.dart';
import 'package:oasx/ui/settings/wallpaper_section.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:oasx/ui/themes/theme_reveal.dart';

String _pageTransitionLabel(PageTransitionStyle style) => switch (style) {
  PageTransitionStyle.none => 'appearancePageTransitionNone'.tr(),
  PageTransitionStyle.flip => 'appearancePageTransitionFlip'.tr(),
  PageTransitionStyle.fadeThrough => 'appearancePageTransitionFadeThrough'.tr(),
  PageTransitionStyle.sharedAxis => 'appearancePageTransitionSharedAxis'.tr(),
};

String _wideMenuPlacementLabel(WideMenuPlacement placement) =>
    switch (placement) {
      WideMenuPlacement.left => 'appearanceWideMenuLeft'.tr(),
      WideMenuPlacement.top => 'appearanceWideMenuTop'.tr(),
    };

String _overviewStyleLabel(OverviewStyle style) => switch (style) {
  OverviewStyle.oasx => 'appearanceOverviewStyleOasx'.tr(),
  OverviewStyle.solana => 'appearanceOverviewStyleSolana'.tr(),
};

@RoutePage(name: 'AppearanceRoute')
class AppearanceView extends ConsumerWidget {
  const AppearanceView({super.key});

  static const path = 'settings/appearanceview';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      menuId: 'settings',
      id: 'appearance',
      label: 'menuSettingsAppearance',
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
        showFeedback(
          context,
          'appearanceOperationFailed'.tr().replaceAll('{error}', '$e'),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(appearanceProvider);
    final actions = ref.read(appearanceProvider.notifier);
    final settings = ref.watch(settingsProvider);
    final mode = settings.themeMode;
    final glassMode = settings.glassRenderMode;
    final pageTransition = settings.pageTransitionStyle;
    final wideMenuPlacement = settings.wideMenuPlacement;
    final overviewStyle = settings.overviewStyle;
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
          title: 'menuSettingsAppearance'.tr(),
          children: [
            SettingsTile(
              title: 'appearanceMode'.tr(),
              subtitle: switch (mode) {
                ThemeMode.system => 'commonFollowSystem'.tr(),
                ThemeMode.light => 'appearanceLight'.tr(),
                ThemeMode.dark => 'appearanceDark'.tr(),
              },
              onTap: () => _run(context, () async {
                final selected = await showAppMenu<ThemeMode>(
                  context: context,
                  items: [
                    ('commonFollowSystem'.tr(), ThemeMode.system),
                    ('appearanceLight'.tr(), ThemeMode.light),
                    ('appearanceDark'.tr(), ThemeMode.dark),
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
              title: 'appearanceGlassRender'.tr(),
              subtitle: switch (glassMode) {
                GlassRenderMode.auto => 'appearanceGlassAuto'.tr(),
                GlassRenderMode.premium => 'appearanceGlassPremium'.tr(),
                GlassRenderMode.standard => 'appearanceGlassStandard'.tr(),
              },
              onTap: () => _run(context, () async {
                final selected = await showAppMenu<GlassRenderMode>(
                  context: context,
                  items: [
                    ('appearanceGlassAutoShort'.tr(), GlassRenderMode.auto),
                    (
                      'appearanceGlassPremiumShort'.tr(),
                      GlassRenderMode.premium,
                    ),
                    (
                      'appearanceGlassStandardShort'.tr(),
                      GlassRenderMode.standard,
                    ),
                  ],
                );
                if (selected != null) {
                  await ref
                      .read(settingsProvider.notifier)
                      .setGlassRenderMode(selected);
                }
              }),
            ),
            SettingsTile(
              title: 'appearancePageTransition'.tr(),
              subtitle: _pageTransitionLabel(pageTransition),
              onTap: () => _run(context, () async {
                final selected = await showAppMenu<PageTransitionStyle>(
                  context: context,
                  items: [
                    for (final style in PageTransitionStyle.values)
                      (_pageTransitionLabel(style), style),
                  ],
                );
                if (selected != null) {
                  await ref
                      .read(settingsProvider.notifier)
                      .setPageTransitionStyle(selected);
                }
              }),
            ),
            SettingsTile(
              title: 'appearanceWideMenuLayout'.tr(),
              subtitle: _wideMenuPlacementLabel(wideMenuPlacement),
              onTap: () => _run(context, () async {
                final selected = await showAppMenu<WideMenuPlacement>(
                  context: context,
                  items: [
                    for (final placement in WideMenuPlacement.values)
                      (_wideMenuPlacementLabel(placement), placement),
                  ],
                );
                if (selected != null) {
                  await ref
                      .read(settingsProvider.notifier)
                      .setWideMenuPlacement(selected);
                }
              }),
            ),
            SettingsTile(
              key: const ValueKey('appearance-overview-style'),
              title: 'appearanceOverviewStyle'.tr(),
              subtitle: _overviewStyleLabel(overviewStyle),
              onTap: () => _run(context, () async {
                final selected = await showAppMenu<OverviewStyle>(
                  context: context,
                  items: [
                    for (final style in OverviewStyle.values)
                      (_overviewStyleLabel(style), style),
                  ],
                );
                if (selected != null) {
                  await ref
                      .read(settingsProvider.notifier)
                      .setOverviewStyle(selected);
                }
              }),
            ),
          ],
        ),
        SettingsSection(
          title: 'appearanceSubmenuIconStyle'.tr(),
          footer: Text('appearanceSubmenuIconStyleSubtitle'.tr()),
          children: [
            _SubmenuIconStylePicker(
              selected: appearance.submenuIconStyle,
              onSelected: (style) =>
                  unawaited(actions.selectSubmenuIconStyle(style)),
            ),
            const _SubmenuFillSection(),
          ],
        ),
        SettingsSection(
          title: 'appearanceAccent'.tr(),
          children: [
            SettingsTile(
              title: 'appearanceAccent'.tr(),
              subtitle: activePack == null
                  ? switch (appearance.source) {
                      AccentSource.preset => AppAccent.preset(
                        appearance.presetId,
                      ).label,
                      AccentSource.custom => 'appearanceAccentCustom'.tr(),
                      AccentSource.wallpaper => 'stateWallpaper'.tr(),
                    }
                  : ref.watch(accentProvider).label,
              onTap: () => _run(context, () async {
                final selected = await showAppMenu<String>(
                  context: context,
                  items: [
                    for (final accent in AppAccent.presets)
                      (accent.label, accent.id),
                    ('appearanceAccentCustom'.tr(), 'custom'),
                    if (wallpaperAvailable)
                      ('stateWallpaper'.tr(), 'wallpaper'),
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
              _HueSlider(
                color: appearance.customColor,
                onCommit: (color) =>
                    _run(context, () => actions.selectCustom(color)),
              ).paddingOnly(left: 16, top: 6, right: 16, bottom: 14),
          ],
        ),
        SettingsSection(
          title: 'appearanceWallpaper'.tr(),
          footer: Text('appearanceWallpaperFooter'.tr()),
          children: const [WallpaperSection()],
        ),
        SettingsSection(
          title: 'appearanceThemePacks'.tr(),
          children: [
            SettingsTile(
              title: 'appearanceDefaultGlass'.tr(),
              subtitle: unavailable ? 'appearanceThemeUnavailable'.tr() : null,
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
                  title: 'appearanceThemeLoadFailed'.tr().replaceAll(
                    '{error}',
                    '$error',
                  ),
                  trailing: TextButton(
                    onPressed: () => ref.invalidate(userThemesProvider),
                    child: Text('commonRetry'.tr()),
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
                        tooltip: 'appearanceDeleteTheme'.tr(),
                        icon: const Icon(AppIcons.delete),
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
              icon: AppIcons.download,
              title: 'appearanceImportTheme'.tr(),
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
              icon: AppIcons.share,
              title: 'appearanceExportTheme'.tr(),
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

// 自定义色相滑杆：拖动只改本地草稿，松手后才写外观设置。 见 docs/openspec/changes/theme/design.md
class _SubmenuIconStylePicker extends StatelessWidget {
  const _SubmenuIconStylePicker({
    required this.selected,
    required this.onSelected,
  });

  final SubmenuIconStyle selected;
  final ValueChanged<SubmenuIconStyle> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return [
      for (final style in SubmenuIconStyle.values)
        _styleCard(style, theme, scheme),
    ].toWrap(spacing: 8, runSpacing: 8).padding(const EdgeInsets.all(12));
  }

  Widget _styleCard(
    SubmenuIconStyle style,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    final selectedStyle = style == selected;
    final borderRadius = BorderRadius.circular(12);
    return Semantics(
      button: true,
      selected: selectedStyle,
      label: _label(style),
      child: Material(
        color: Colors.transparent,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            color: selectedStyle
                ? scheme.primaryContainer.withValues(alpha: 0.55)
                : scheme.surfaceContainerLow.withValues(alpha: 0.55),
            borderRadius: borderRadius,
            border: Border.all(
              color: selectedStyle ? scheme.primary : scheme.outlineVariant,
            ),
          ),
          child: InkWell(
            key: ValueKey('submenu-icon-style-${style.name}'),
            borderRadius: borderRadius,
            onTap: () => onSelected(style),
            overlayColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.pressed)) {
                return scheme.onSurface.withValues(alpha: 0.12);
              }
              if (states.contains(WidgetState.hovered)) {
                return scheme.onSurface.withValues(alpha: 0.07);
              }
              return null;
            }),
            child:
                [
                      _stylePreview(style, theme, scheme),
                      6.0.gapVertical,
                      Text(
                        _label(style),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurface,
                          fontWeight: selectedStyle
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                    ]
                    .column(mainAxisAlignment: MainAxisAlignment.center)
                    .sizedBox(width: 104, height: 76),
          ),
        ),
      ),
    );
  }

  Widget _stylePreview(
    SubmenuIconStyle style,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    if (style == SubmenuIconStyle.none) {
      return Text('A', style: theme.textTheme.titleMedium);
    }
    if (style == SubmenuIconStyle.native) {
      return [
        for (final asset in const [
          'AreaBoss.png',
          'SixRealms.png',
          'Delegation.png',
        ])
          Image.asset(
            'assets/icons/submenu/native/$asset',
            width: 20,
            height: 20,
          ),
      ].toWrap(spacing: 3, alignment: WrapAlignment.center);
    }
    return [
      for (final icon in const [AppIcons.folder, AppIcons.play, AppIcons.jobs])
        Icon(AppIcons.resolve(icon, style), size: 18, color: scheme.onSurface),
    ].toWrap(spacing: 4, alignment: WrapAlignment.center);
  }

  String _label(SubmenuIconStyle style) => switch (style) {
    SubmenuIconStyle.none => 'appearanceSubmenuIconNone'.tr(),
    SubmenuIconStyle.native => 'appearanceSubmenuIconNative'.tr(),
    SubmenuIconStyle.outline => 'appearanceSubmenuIconOutline'.tr(),
    SubmenuIconStyle.semiBold => 'appearanceSubmenuIconSemiBold'.tr(),
    SubmenuIconStyle.filled => 'appearanceSubmenuIconFilled'.tr(),
  };
}

class _SubmenuFillSection extends ConsumerStatefulWidget {
  const _SubmenuFillSection();

  @override
  ConsumerState<_SubmenuFillSection> createState() =>
      _SubmenuFillSectionState();
}

class _SubmenuFillSectionState extends ConsumerState<_SubmenuFillSection> {
  double? _draft;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final stored = ref.watch(
      appearanceProvider.select(
        (settings) => settings.submenuFillFor(brightness),
      ),
    );
    final value = _draft ?? stored ?? OasxSurfaces.of(context).submenu.fill.a;
    return SettingsSliderTile(
      key: const ValueKey('submenu-fill'),
      title: 'appearanceSubmenuFill'.tr(),
      subtitle: 'appearanceSubmenuFillSubtitle'.tr(),
      value: value,
      onChanged: (next) => setState(() => _draft = next),
      onChangeEnd: (next) {
        setState(() => _draft = null);
        unawaited(
          ref
              .read(appearanceProvider.notifier)
              .setSubmenuFill(brightness, next),
        );
      },
    );
  }
}

class _HueSlider extends StatefulWidget {
  const _HueSlider({required this.color, required this.onCommit});

  final int color;
  final Future<void> Function(int color) onCommit;

  @override
  State<_HueSlider> createState() => _HueSliderState();
}

class _HueSliderState extends State<_HueSlider> {
  double? _draft;

  @override
  Widget build(BuildContext context) {
    final hue = _draft ?? HSVColor.fromColor(Color(widget.color)).hue;
    return Slider(
      value: hue,
      min: 0,
      max: 360,
      divisions: 360,
      padding: EdgeInsets.zero,
      onChanged: (value) => setState(() => _draft = value),
      onChangeEnd: (value) {
        setState(() => _draft = null);
        final color = HSVColor.fromAHSV(1, value, .5, .65).toColor().toARGB32();
        unawaited(widget.onCommit(color));
      },
    );
  }
}
