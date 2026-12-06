import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

import '../common/layout/independent_layout.dart';
import '../skeleton/router/app_router.gr.dart';

@RoutePage()
class SetupPage extends StatelessWidget {
  const SetupPage({super.key, this.fromConnection = false});

  static const path = '/setup';

  final bool fromConnection;

  void _complete(BuildContext context) {
    final router = context.router.root;
    if (fromConnection && router.canPop()) {
      router.pop();
    } else {
      router.replaceAll([const SkeletonRoute()]);
    }
  }

  @override
  Widget build(BuildContext context) {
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
        onPressed: () => _complete(context),
        child: Text(fromConnection ? '完成' : '打开演示'),
      ),
    );
  }
}
