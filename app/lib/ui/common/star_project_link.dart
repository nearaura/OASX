import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/community/star_prompt_state.dart';
import 'package:oasx/ui/common/feedback.dart';

// 打开 OAS 仓库并结束求 star 提示；打不开时复制地址并轻提示。对话框和「设置 › 关于」都走这里，地址只在 [starProjectPage] 维护一份。通知测试页的预览传 `finish: false`，只验打开动作、不改记录。 见 docs/openspec/changes/skeleton/design.md
Future<void> openStarProject(
  WidgetRef ref,
  BuildContext context, {
  bool finish = true,
}) async {
  if (finish) await ref.read(starPromptProvider.notifier).finish();
  final opened = await ref.read(starPromptLinkOpenerProvider)(
    Uri.parse(starProjectPage),
  );
  if (opened || !context.mounted) return;
  await Clipboard.setData(const ClipboardData(text: starProjectPage));
  if (context.mounted) showFeedback(context, 'starPromptUrlCopied'.tr());
}
