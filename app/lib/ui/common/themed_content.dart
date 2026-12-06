import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mix/mix.dart';
import '../themes/styles/content_style.dart';
import '../themes/theme_scope.dart';

class ThemedMessage extends StatelessWidget {
  const ThemedMessage({super.key, required this.user, required this.text});
  final bool user;
  final String text;
  @override
  Widget build(BuildContext context) {
    final theme = AppThemeScope.of(context);
    final label =
        theme.pack.section('components')[user ? 'userLabel' : 'assistantLabel']
            as Map<String, Object?>?;
    return Box(
      style: contentStyle(user ? 'userBubble' : 'assistantBubble'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label != null)
            Text(
              (label[Localizations.localeOf(context).languageCode] ??
                      label['zh'] ??
                      label['en'])
                  as String,
            ),
          StyledText(
            text,
            style: readingStyle.color(
              theme.palette[user ? 'onUserBubble' : 'onAssistantBubble'],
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
  Widget build(BuildContext context) => Box(
    style: contentStyle('codeWellBg'),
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
          style: Theme.of(context).textTheme.bodyMedium!.copyWith(
            fontFamily: 'monospace',
            color: AppThemeScope.of(context).palette['codeWellFg'],
          ),
        ),
      ],
    ),
  );
}

class ThemedEmptyConversation extends StatelessWidget {
  const ThemedEmptyConversation({super.key});
  @override
  Widget build(BuildContext context) {
    final values = AppThemeScope.of(context).pack.section('emptyState');
    final greeting = values['greeting'] as Map<String, Object?>?;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (values['heroStyle'] != 'hidden')
          Text(
            values['heroGlyph'] as String? ?? 'OASX',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        Text((greeting?['zh'] ?? greeting?['en'] ?? '开始新对话') as String),
      ],
    );
  }
}
