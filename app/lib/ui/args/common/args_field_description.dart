import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';

class ArgsFieldDescription extends StatefulWidget {
  const ArgsFieldDescription({super.key, required this.text, this.style});

  final String text;
  final TextStyle? style;

  @override
  State<ArgsFieldDescription> createState() => _ArgsFieldDescriptionState();
}

class _ArgsFieldDescriptionState extends State<ArgsFieldDescription> {
  bool _expanded = false;

  @override
  void didUpdateWidget(ArgsFieldDescription oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.text != oldWidget.text) _expanded = false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base =
        widget.style ??
        theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        );
    final style = DefaultTextStyle.of(context).style.merge(base);
    return LayoutBuilder(
      builder: (context, constraints) {
        var overflowing = false;
        if (constraints.hasBoundedWidth) {
          final painter = TextPainter(
            text: TextSpan(text: widget.text, style: style),
            maxLines: 2,
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          );
          painter.layout(maxWidth: constraints.maxWidth);
          overflowing = painter.didExceedMaxLines;
          painter.dispose();
        }
        final text = Text(
          widget.text,
          maxLines: _expanded ? null : 2,
          overflow: _expanded ? null : TextOverflow.ellipsis,
          style: style,
        );
        if (!overflowing) return text;
        final content = Stack(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 22),
              child: SizedBox(width: double.infinity, child: text),
            ),
            PositionedDirectional(
              end: 0,
              bottom: 0,
              child: Icon(
                _expanded
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        );
        return Semantics(
          button: true,
          hint:
              (_expanded
                      ? 'argsDescriptionCollapseHint'
                      : 'argsDescriptionExpandHint')
                  .tr(),
          child: InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: content,
          ),
        );
      },
    );
  }
}
