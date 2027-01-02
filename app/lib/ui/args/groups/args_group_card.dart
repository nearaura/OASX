import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/args/groups/args_group_state.dart';
import 'package:oasx/themes/surfaces.dart';
import 'package:oasx/ui/args/common/args_field_description.dart';
import 'package:oasx/ui/args/common/args_icon.dart';
import 'package:oasx/ui/args/common/args_layout.dart';
import 'package:oasx/ui/common/component/expand_reveal.dart';
import 'package:oasx/ui/themes/glass.dart';
import 'package:oasx/ui/themes/theme_style.dart';

class ArgsGroupCard extends StatelessWidget {
  const ArgsGroupCard({
    super.key,
    required this.group,
    required this.children,
    required this.onToggle,
    required this.onReset,
    required this.onImport,
    required this.onExport,
  });

  final ArgsGroupState group;
  final List<Widget> children;
  final VoidCallback onToggle;
  final VoidCallback onReset;
  final VoidCallback? onImport;
  final VoidCallback? onExport;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final icon = argsFieldIcon(group.schema.icon);
    final cardShape = OasxThemeStyle.of(context).cardShape();
    final title = Semantics(
      button: true,
      expanded: !group.collapsed,
      child: InkWell(
        key: ValueKey('argsGroupHeader:${group.schema.id}'),
        onTap: onToggle,
        borderRadius: BorderRadius.circular(12),
        child: [
          if (icon != null)
            Icon(icon, size: 24, color: theme.colorScheme.primary),
          Text(
            group.schema.title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ).expandedFlex(),
        ].row(spacing: 12).paddingSymmetric(horizontal: 16, vertical: 14),
      ),
    );
    final actionColor = theme.colorScheme.onSurfaceVariant;
    final header = [
      title.expandedFlex(),
      _headerAction(
        Icons.restore_rounded,
        'argsGroupReset'.tr(),
        onReset,
        color: actionColor.withValues(alpha: 0.55),
      ),
      _headerAction(
        Icons.file_download_outlined,
        'argsGroupImport'.tr(),
        onImport,
      ),
      _headerAction(Icons.copy_outlined, 'argsGroupExport'.tr(), onExport),
      _headerAction(
        group.collapsed
            ? Icons.chevron_right_rounded
            : Icons.expand_more_rounded,
        (group.collapsed ? 'argsGroupExpand' : 'argsGroupCollapse').tr(),
        onToggle,
        size: 24,
      ).paddingOnly(right: 8),
    ].row(spacing: 0);
    final content =
        [
          if (group.schema.description case final description?)
            ArgsFieldDescription(text: description),
          ...children,
        ].column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: kArgsFieldSpacing,
        );
    return GlassSurface(
      tier: GlassTier.card,
      shape: cardShape,
      child: [
        header,
        Divider(
          height: 1,
          thickness: 1,
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
        ExpandReveal(open: !group.collapsed, child: content.paddingAll(16)),
      ].column(crossAxisAlignment: CrossAxisAlignment.stretch),
    );
  }

  Widget _headerAction(
    IconData icon,
    String tooltip,
    VoidCallback? action, {
    Color? color,
    double size = 18,
  }) => IconButton(
    icon: Icon(icon, size: size),
    color: color,
    tooltip: tooltip,
    onPressed: action,
    visualDensity: VisualDensity.compact,
    padding: const EdgeInsets.all(6),
    constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
  );
}
