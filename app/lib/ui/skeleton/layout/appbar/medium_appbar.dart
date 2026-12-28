import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/common/layout/app_title_bar.dart';
import 'package:oasx/ui/skeleton/layout/appbar/appbar_state.dart';

class MediumAppBar extends ConsumerWidget {
  const MediumAppBar({
    super.key,
    this.title,
    this.leading,
    this.actions,
    this.content,
    this.toolbarHeight,
    this.titleSpacing,
    this.transparent = true,
    required this.customWindowChrome,
  });

  final String? title;
  final Widget? leading;
  final Widget? actions;
  final Widget? content;
  final double? toolbarHeight;
  final double? titleSpacing;
  final bool transparent;
  final bool customWindowChrome;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rawTitle = title ?? ref.watch(appBarStateProvider).title;
    return AppTitleBar(
      transparent: transparent,
      customWindowChrome: customWindowChrome,
      title: content == null ? 'OASX · $rawTitle' : '',
      content: content,
      toolbarHeight: toolbarHeight ?? kToolbarHeight,
      titleSpacing: titleSpacing,
      leading:
          leading ??
          Builder(
            builder: (context) => IconButton(
              tooltip: 'layoutOpenMenuDrawer'.tr(),
              icon: const Icon(Icons.menu),
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          ),
      actions: actions,
    );
  }
}
