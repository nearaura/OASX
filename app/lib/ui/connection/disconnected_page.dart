import 'package:flutter/material.dart';

import '../skeleton/layout/independent_layout.dart';

class DisconnectedPage extends StatelessWidget {
  const DisconnectedPage({super.key, required this.onChangeHost});

  final VoidCallback onChangeHost;

  @override
  Widget build(BuildContext context) {
    return IndependentLayout(
      title: '无法连接 OAS',
      content: const Text('检查主机是否在线，或更换连接地址。'),
      action: FilledButton(onPressed: onChangeHost, child: const Text('更换主机')),
    );
  }
}
