import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/onboarding_state.dart';

import 'package:oasx/ui/common/layout/independent_layout.dart';

@RoutePage()
class OnboardingPage extends ConsumerWidget {
  const OnboardingPage({super.key, this.fromConnection = false});

  static const path = '/onboarding';

  final bool fromConnection;

  Future<void> _complete(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(onboardingDoneProvider.notifier).complete();
    } on Exception {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('保存配置失败，请检查本地存储后重试。')));
      return;
    }
    if (!context.mounted) return;
    final router = context.router.root;
    if (fromConnection && router.canPop()) {
      router.pop();
    } else {
      await router.replacePath('/homeview');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IndependentLayout(
      title: '首次配置',
      content: const TextField(
        keyboardType: TextInputType.url,
        decoration: InputDecoration(
          labelText: 'OAS 地址',
          border: OutlineInputBorder(),
        ),
      ),
      action: FilledButton(
        onPressed: () => _complete(context, ref),
        child: Text(fromConnection ? '完成' : '打开演示'),
      ),
    );
  }
}
