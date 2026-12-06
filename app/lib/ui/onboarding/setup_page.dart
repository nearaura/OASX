import 'package:flutter/material.dart';

import '../skeleton/layout/independent_layout.dart';

class SetupPage extends StatelessWidget {
  const SetupPage({
    super.key,
    this.actionLabel = '打开演示',
    required this.onContinue,
  });

  final String actionLabel;
  final VoidCallback onContinue;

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
      action: FilledButton(onPressed: onContinue, child: Text(actionLabel)),
    );
  }
}
