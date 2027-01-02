import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/ui/args/components/args_option_display.dart';
import 'package:oasx/ui/themes/shapes.dart';
import 'package:oasx/ui/themes/theme_style.dart';

class ArgsOptionControl extends StatefulWidget {
  const ArgsOptionControl({
    super.key,
    required this.field,
    required this.value,
    required this.onChanged,
    required this.enabled,
  });

  final ArgsFieldSchema field;
  final Object? value;
  final ValueChanged<Object?> onChanged;
  final bool enabled;

  @override
  State<ArgsOptionControl> createState() => _ArgsOptionControlState();
}

class _ArgsOptionControlState extends State<ArgsOptionControl> {
  static const _menuInset = 5.0;
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final options = argsOptionsForDisplay(widget.field);
    if (options.isEmpty) return Text('argsFieldNoOptions'.tr());
    final current = options
        .where((option) => argsValueEquals(option.value, widget.value))
        .firstOrNull;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final themeStyle = OasxThemeStyle.of(context);
    final itemShape = themeStyle.shapeFor(
      themeStyle.scaledBorderRadius(AppShape.sm),
    );
    final menuStyle = theme.menuTheme.style ?? const MenuStyle();
    final currentIcon = argsOptionIcon(current?.icon);
    return LayoutBuilder(
      builder: (context, constraints) => MenuAnchor(
        childFocusNode: _focus,
        crossAxisUnconstrained: false,
        alignmentOffset: const Offset(0, 4),
        style: menuStyle.copyWith(
          alignment: AlignmentDirectional.bottomStart,
          padding: const WidgetStatePropertyAll(EdgeInsets.all(_menuInset)),
          visualDensity: VisualDensity.standard,
          fixedSize: WidgetStatePropertyAll(
            Size(constraints.maxWidth, double.infinity),
          ),
        ),
        menuChildren: [
          for (final option in options)
            Semantics(
              selected: option == current,
              child: MenuItemButton(
                autofocus:
                    widget.enabled && option == (current ?? options.first),
                onPressed: widget.enabled && option.value != null
                    ? () => widget.onChanged(option.value)
                    : null,
                leadingIcon: argsOptionIcon(option.icon),
                style: MenuItemButton.styleFrom(
                  minimumSize: Size(constraints.maxWidth - 2 * _menuInset, 38),
                  shape: itemShape,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  backgroundColor: option == current
                      ? colors.secondaryContainer
                      : null,
                  foregroundColor: option == current
                      ? colors.onSecondaryContainer
                      : colors.onSurface,
                  textStyle: theme.textTheme.bodyMedium,
                ),
                child: Text(
                  option.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
        ],
        builder: (context, controller, _) =>
            TextButton(
              focusNode: _focus,
              onPressed: widget.enabled
                  ? () => controller.isOpen
                        ? controller.close()
                        : controller.open()
                  : null,
              style: TextButton.styleFrom(
                foregroundColor: colors.onSurface,
                textStyle: theme.textTheme.bodyMedium,
                padding: const EdgeInsetsDirectional.only(end: 2),
                minimumSize: const Size(0, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: [
                if (currentIcon != null) currentIcon,
                Text(
                  current?.title ?? 'argsFieldNoSelection'.tr(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ).expandedFlex(),
                Icon(
                  controller.isOpen
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  size: 18,
                  color: widget.enabled ? colors.onSurfaceVariant : null,
                ),
              ].row(spacing: 6),
            ).decoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: controller.isOpen
                        ? colors.primary
                        : colors.outlineVariant,
                  ),
                ),
              ),
            ),
      ),
    );
  }
}
