import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/common/app_overlay.dart';
import 'package:oasx/ui/themes/motion.dart';

// 用户在提示里的三种选择；返回 null（返回键、点外面）按「下次再说」处理。 见 docs/design/star-prompt.md
enum StarPromptChoice { star, done, later }

Future<StarPromptChoice?> showStarPrompt(
  BuildContext context, {
  required int hours,
  required int ask,
  required VoidCallback onShown,
}) {
  return showAppDialog<StarPromptChoice>(
    context: context,
    builder: (_) => StarPromptDialog(hours: hours, ask: ask, onShown: onShown),
  );
}

// 在接近中点处断成两行：不让「啦~」这类短尾巴单独占一行。中文按 2、其他字符按 1 估宽，只在空格后或两个中日韩字符之间断行。 见 docs/design/star-prompt.md
String balanceTitle(String text) {
  if (text.contains('\n')) return text;
  final runes = text.runes.toList();
  if (runes.length < 4) return text;
  final weights = [for (final rune in runes) _isWideRune(rune) ? 2 : 1];
  final total = weights.fold(0, (sum, weight) => sum + weight);
  var best = -1;
  var bestDiff = total;
  var left = 0;
  for (var index = 1; index < runes.length; index++) {
    left += weights[index - 1];
    final right = total - left;
    if (left == 0 || right == 0) continue;
    if (!_breakableAfter(runes[index - 1], runes[index])) continue;
    final diff = (left - right).abs();
    if (diff < bestDiff) {
      bestDiff = diff;
      best = index;
    }
  }
  if (best <= 0) return text;
  final head = String.fromCharCodes(runes.sublist(0, best)).trimRight();
  final tail = String.fromCharCodes(runes.sublist(best)).trimLeft();
  if (head.isEmpty || tail.isEmpty) return text;
  return '$head\n$tail';
}

bool _isWideRune(int rune) =>
    rune >= 0x2E80 && rune <= 0x9FFF || rune >= 0xFF00 && rune <= 0xFF60;

bool _breakableAfter(int left, int right) {
  if (left == 0x20) return true;
  return _isWideRune(left) && _isWideRune(right);
}

class StarPromptDialog extends StatefulWidget {
  const StarPromptDialog({
    required this.hours,
    required this.ask,
    required this.onShown,
    super.key,
  });

  // 累计前台时长的小时数（向下取整），第一句写它。 见 docs/design/star-prompt.md
  final int hours;

  // 第几次问（0 起），选正文和请求。 见 docs/design/star-prompt.md
  final int ask;

  // 对话框真正出现时回写记录；显示失败时不会被调用。 见 docs/design/star-prompt.md
  final VoidCallback onShown;

  @override
  State<StarPromptDialog> createState() => _StarPromptDialogState();
}

class _StarPromptDialogState extends State<StarPromptDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _pop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    );
    _fade = CurvedAnimation(parent: _pop, curve: Curves.easeOut);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onShown();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_pop.isAnimating || _pop.isCompleted) return;
    if (AppMotion.reduced(context)) {
      _pop.value = 1;
    } else {
      _pop.forward();
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  String _title() {
    final raw = switch (widget.hours) {
      <= 0 => 'starPromptTitleHalf'.tr(),
      1 => 'starPromptTitleOne'.tr(),
      final hours => 'starPromptTitleHours'.tr().replaceAll(
        '{hours}',
        '$hours',
      ),
    };
    return balanceTitle(raw);
  }

  String _bodyKey() => switch (widget.ask) {
    1 => 'starPromptBody2',
    2 => 'starPromptBody3',
    3 => 'starPromptBody4',
    4 => 'starPromptBody5',
    _ => 'starPromptBody',
  };

  String _pleaKey() => switch (widget.ask) {
    1 => 'starPromptPlea2',
    2 => 'starPromptPlea3',
    3 => 'starPromptPlea4',
    4 => 'starPromptPlea5',
    _ => 'starPromptPlea',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textTheme = theme.textTheme;
    return FadeTransition(
      opacity: _fade,
      child: AnimatedBuilder(
        animation: _pop,
        child:
            SingleChildScrollView(
              child:
                  [
                    Text(
                      _title(),
                      textAlign: TextAlign.center,
                      style: textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _bodyKey().tr(),
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _pleaKey().tr(),
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: () =>
                          Navigator.of(context).pop(StarPromptChoice.star),
                      child: [
                        const Icon(Icons.star_rounded, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'starPromptStar'.tr(),
                          textAlign: TextAlign.center,
                        ).flex(),
                      ].row(mainAxisSize: MainAxisSize.min),
                    ),
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed: () =>
                          Navigator.of(context).pop(StarPromptChoice.done),
                      child: Text(
                        'starPromptDone'.tr(),
                        style: TextStyle(color: colors.primary),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pop(StarPromptChoice.later);
                      },
                      child: Text(
                        'starPromptLater'.tr(),
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                    ),
                  ].column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                  ),
            ).constrainedBox(
              key: const ValueKey('star-prompt-content'),
              constraints: const BoxConstraints(maxWidth: 340),
            ),
        builder: (context, child) {
          final t = Curves.easeOutBack.transform(_pop.value);
          return Transform.translate(
            offset: Offset(0, 14 * (1 - t)),
            child: Transform.scale(scale: 0.86 + 0.14 * t, child: child),
          );
        },
      ),
    );
  }
}
