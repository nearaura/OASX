import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/ui/ui_state/skeleton/appbar_state.dart';

class SkeletonPageTitle extends ConsumerWidget {
  const SkeletonPageTitle({super.key, required this.format});

  final String Function(AppBarState) format;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      Text(ref.watch(appBarStateProvider.select(format)));
}
