import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/locale_provider.dart';

Future<void> runL10nStage(WidgetRef ref) async {
  try {
    await ref.read(l10nReadyProvider.future);
    // 文案失败继续使用内置表，见 docs/openspec/changes/root-gate/design.md §3。
    // ignore: avoid_catching_errors
  } on Object {
    return;
  }
}
