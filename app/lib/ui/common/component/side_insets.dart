// SPDX-FileCopyrightText: 2026 CikeSeven 及 dsh-go 贡献者
// SPDX-License-Identifier: AGPL-3.0
// 迁入自 dsh-go 的 ui/common/side_insets.dart，见 THIRD_PARTY_NOTICES.md。

// The horizontal safe area, mirrored. A phone on its side reports its camera cutout (or a three-button navigation bar) on one side only. Content keeps clear of it on both sides, the way iOS hands out landscape safe areas, so a centred layout stays centred on the glass and left / right keys stay mirror images. 见 docs/openspec/changes/component-system/design.md

import 'dart:math' as math;

import 'package:exui/exui.dart';
import 'package:flutter/widgets.dart';

// The larger of the left and right system insets: what content keeps clear of on each side. 见 docs/openspec/changes/component-system/design.md
double sideInsetOf(BuildContext context) =>
    sideInsetFor(MediaQuery.paddingOf(context));

// [sideInsetOf] for a known [padding]. 见 docs/openspec/changes/component-system/design.md
double sideInsetFor(EdgeInsets padding) =>
    math.max(padding.left, padding.right);

// [media] for content [inset] in from both sides: narrower by both insets, with no horizontal system insets left (they are behind it now). 见 docs/openspec/changes/component-system/design.md
MediaQueryData sideTrimmed(MediaQueryData media, double inset) {
  EdgeInsets trim(EdgeInsets e) => EdgeInsets.fromLTRB(0, e.top, 0, e.bottom);
  return media.copyWith(
    size: Size(math.max(0, media.size.width - 2 * inset), media.size.height),
    padding: trim(media.padding),
    viewPadding: trim(media.viewPadding),
    viewInsets: trim(media.viewInsets),
    systemGestureInsets: trim(media.systemGestureInsets),
  );
}

// Insets [child] by [sideInsetOf] on both sides and hands it a window without horizontal insets, so it lays out as if there were no cutout. Draws nothing itself: a page's backdrop stays edge to edge behind it. The same widgets wrap [child] at every inset (zero when upright), so turning the phone keeps its state. 见 docs/openspec/changes/component-system/design.md
class SideSafeArea extends StatelessWidget {
  const SideSafeArea({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final inset = sideInsetFor(media.padding);
    return MediaQuery(
      data: sideTrimmed(media, inset),
      child: child,
    ).padding(EdgeInsets.symmetric(horizontal: inset));
  }
}

// Hands everything under it symmetric side insets: both the larger of the two (padding and view padding alike). Sits at the app's root, so every [SafeArea], sheet and dialog stays centred on a phone on its side, as on iOS. 见 docs/openspec/changes/component-system/design.md
class MirroredSideInsets extends StatelessWidget {
  const MirroredSideInsets({super.key, required this.child});

  final Widget child;

  static EdgeInsets mirror(EdgeInsets e) {
    final side = sideInsetFor(e);
    return EdgeInsets.fromLTRB(side, e.top, side, e.bottom);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        padding: mirror(media.padding),
        viewPadding: mirror(media.viewPadding),
      ),
      child: child,
    );
  }
}
