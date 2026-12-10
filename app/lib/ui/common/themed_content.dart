import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:oasx/themes/surfaces.dart';
import 'package:oasx/themes/theme_pack.dart';
import 'package:oasx/ui/themes/semantic_colors.dart';
import 'package:oasx/ui/themes/theme_style.dart';

class ThemedMessage extends StatelessWidget {
  const ThemedMessage({super.key, required this.user, required this.text});
  final bool user;
  final String text;
  @override
  Widget build(BuildContext context) {
    final style = OasxThemeStyle.of(context);
    final surface = OasxSurfaces.of(context);
    final label = user
        ? style.components.userLabel
        : style.components.assistantLabel;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: style.shapes.bubblePadH,
        vertical: style.shapes.bubblePadV,
      ),
      decoration: ShapeDecoration(
        color: user ? surface.userBubble : style.assistantBubble,
        shape: user ? style.bubbleShape() : style.cardShape(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label != null)
            Text(label.resolve(Localizations.localeOf(context).languageCode)!),
          Text(
            text,
            style: style
                .readingTextStyle(Theme.of(context).textTheme.bodyMedium!)
                .copyWith(
                  color: user ? surface.onUserBubble : style.onAssistantBubble,
                ),
          ),
        ],
      ),
    );
  }
}

class ThemedCodeBlock extends StatelessWidget {
  const ThemedCodeBlock({super.key, required this.code, this.language = ''});
  final String code, language;
  @override
  Widget build(BuildContext context) {
    final colors = OasxColors.of(context);
    final style = OasxThemeStyle.of(context);
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: ShapeDecoration(
        color: colors.codeWellBg,
        shape: style.shapeFor(BorderRadius.circular(style.codeRadius)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(language)),
              IconButton(
                tooltip: '复制代码',
                icon: const Icon(Icons.content_copy_rounded, size: 18),
                onPressed: () => Clipboard.setData(ClipboardData(text: code)),
              ),
            ],
          ),
          SelectableText(
            code,
            style: style
                .applyFontRole(
                  Theme.of(context).textTheme.bodyMedium!,
                  style.typography.codeFont,
                )
                .copyWith(color: colors.codeWellFg),
          ),
        ],
      ),
    );
  }
}

class ThemedEmptyConversation extends StatelessWidget {
  const ThemedEmptyConversation({super.key});
  @override
  Widget build(BuildContext context) {
    final values = OasxThemeStyle.of(context).emptyState;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (values.heroStyle != ThemeHeroStyle.hidden)
          Text(
            values.heroGlyph ?? 'OASX',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        Text(
          values.greeting?.resolve(
                Localizations.localeOf(context).languageCode,
              ) ??
              '开始新对话',
        ),
      ],
    );
  }
}
