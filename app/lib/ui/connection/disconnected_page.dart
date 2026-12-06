import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

import '../common/layout/independent_layout.dart';
import '../skeleton/router/app_router.gr.dart';

@RoutePage()
class DisconnectedPage extends StatelessWidget {
  const DisconnectedPage({super.key});

  static const path = '/disconnected';

  @override
  Widget build(BuildContext context) {
    return IndependentLayout(
      title: '无法连接 OAS',
      content: const Text('检查主机是否在线，或更换连接地址。'),
      action: FilledButton(
        onPressed: () => context.router.root.replace(SetupRoute()),
        child: const Text('更换主机'),
      ),
    );
  }
}
