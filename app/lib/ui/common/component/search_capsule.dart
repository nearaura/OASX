// SPDX-FileCopyrightText: 2026 CikeSeven 及 dsh-go 贡献者
// SPDX-License-Identifier: AGPL-3.0
// 迁入自 dsh-go 的 ui/common/search_capsule.dart，见 THIRD_PARTY_NOTICES.md。

import 'dart:math' as math;

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:oasx/ui/themes/interaction/pressable.dart';
import 'package:oasx/ui/themes/theme.dart';

// iOS-style search: a filled capsule, no outline. The glass and the clear key each take a 44 slot, so the field keeps its size with or without text. 见 docs/openspec/changes/component-system/design.md
class SearchCapsule extends StatelessWidget {
  const SearchCapsule({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    required this.onClear,
    this.focusNode,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final FocusNode? focusNode;
  final bool autofocus;

  static const slot = 44.0;

  // What the text field leaves between the glass's slot and the text. 见 docs/openspec/changes/component-system/design.md
  static const textGap = 4.0;

  // The capsule's height at the current text size. 见 docs/openspec/changes/component-system/design.md
  static double heightOf(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium!;
    final line =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) *
        (style.height ?? 1.4);
    return math.max(slot, line + 22);
  }

  // The capsule's fill. 见 docs/openspec/changes/component-system/design.md
  static Color fillOf(BuildContext context) {
    final theme = Theme.of(context);
    return theme.brightness == Brightness.dark
        ? Colors.white.withValues(alpha: 0.07)
        : theme.colorScheme.onSurface.withValues(alpha: 0.05);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = OasxColors.of(context);
    final style = theme.textTheme.bodyMedium!;
    // Taller only when a large system text size needs it. 见 docs/openspec/changes/component-system/design.md
    final height = heightOf(context);
    const capsule = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(999)),
      borderSide: BorderSide.none,
    );
    return TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      textAlignVertical: TextAlignVertical.center,
      style: style,
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: fillOf(context),
        hintText: hint,
        hintStyle: style.copyWith(color: colors.textTertiary),
        contentPadding: EdgeInsets.zero,
        prefixIcon: Icon(AppIcons.search, size: 20, color: colors.textTertiary),
        prefixIconConstraints: BoxConstraints.tightFor(
          width: slot,
          height: height,
        ),
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) => value.text.isEmpty
              ? SizedBox(width: slot, height: height)
              : Semantics(
                  button: true,
                  label: 'searchClear'.tr(),
                  onTap: onClear,
                  excludeSemantics: true,
                  child:
                      Icon(AppIcons.clear, size: 18, color: colors.textTertiary)
                          .sizedBox(width: slot, height: height)
                          .gestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: onClear,
                          ),
                ),
        ),
        suffixIconConstraints: BoxConstraints.tightFor(
          width: slot,
          height: height,
        ),
        border: capsule,
        enabledBorder: capsule,
        focusedBorder: capsule,
      ),
    ).sizedBox(height: height);
  }
}

// A [SearchCapsule] that opens search elsewhere (the settings hub): the same capsule, glass and hint in the same places, with no field of its own. 见 docs/openspec/changes/component-system/design.md
class SearchCapsuleButton extends StatelessWidget {
  const SearchCapsuleButton({
    super.key,
    required this.hint,
    required this.onTap,
  });

  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = OasxColors.of(context);
    final style = theme.textTheme.bodyMedium!;
    final height = SearchCapsule.heightOf(context);
    return Semantics(
      button: true,
      label: hint,
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        child:
            [
              Icon(
                AppIcons.search,
                size: 20,
                color: colors.textTertiary,
              ).sizedBox(width: SearchCapsule.slot, height: height),
              // The field's own gap between its glass and the text. 见 docs/openspec/changes/component-system/design.md
              const SizedBox(width: SearchCapsule.textGap),
              Text(
                hint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style.copyWith(color: colors.textTertiary),
              ).expandedFlex(),
              const SizedBox(width: SearchCapsule.slot),
            ].row().container(
              height: height,
              decoration: ShapeDecoration(
                color: SearchCapsule.fillOf(context),
                shape: const StadiumBorder(),
              ),
            ),
      ),
    );
  }
}
