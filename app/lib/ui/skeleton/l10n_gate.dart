import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/locale_provider.dart';

// 启动门闩的一部分：等 OTA 缓存读进内存再放行首帧。网络订阅在后台进行，不在这里等待。 见 docs/openspec/changes/skeleton/design.md
class L10nGate extends ConsumerWidget {
  const L10nGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(l10nReadyProvider)
        .when(
          data: (_) => child,
          loading: () => const SizedBox.shrink(),
          error: (_, __) => child,
        );
  }
}
