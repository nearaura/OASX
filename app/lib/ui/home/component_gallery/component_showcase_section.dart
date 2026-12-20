import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/ui/home/component_gallery/component_theme_bar.dart';

// 展示页的公共外壳:标题、说明、外观入口,以及各分组。 主题由 [ComponentThemeBar] 改真实设置后生效;这里不自建主题状态,也不包 主题覆盖层(docs/openspec/changes/component-system/design.md §11.3)。 见 docs/openspec/changes/component-system/design.md
class ComponentGalleryPage extends StatelessWidget {
  const ComponentGalleryPage({
    super.key,
    required this.title,
    required this.intro,
    required this.sections,
  });

  final String title;
  final String intro;
  final List<Widget> sections;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Text(title, style: theme.textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(
          intro,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        const ComponentThemeBar(),
        const SizedBox(height: 20),
        sections.column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 24,
        ),
      ],
    );
  }
}

// 一个组件分组:标题、可选说明、以及排成一列的样例。 见 docs/openspec/changes/component-system/design.md
class ComponentShowcaseSection extends StatelessWidget {
  const ComponentShowcaseSection({
    super.key,
    required this.title,
    this.note,
    required this.children,
  });

  final String title;
  final String? note;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return [
      Text(title, style: theme.textTheme.titleSmall),
      if (note case final note?) ...[
        const SizedBox(height: 2),
        Text(
          note,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
      const SizedBox(height: 10),
      ...children,
    ].column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 10,
    );
  }
}

// 一组并列状态:左边一行小字标签,右边是组件。 见 docs/openspec/changes/component-system/design.md
class ComponentStateRow extends StatelessWidget {
  const ComponentStateRow({
    super.key,
    required this.label,
    required this.child,
  });

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return [
      Text(
        label,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ).sizedBox(width: 88),
      child.expandedFlex(),
    ].row(crossAxisAlignment: CrossAxisAlignment.center);
  }
}
