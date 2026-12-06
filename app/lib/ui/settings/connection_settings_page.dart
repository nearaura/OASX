import 'package:flutter/material.dart';

class ConnectionSettingsPage extends StatelessWidget {
  const ConnectionSettingsPage({super.key, required this.onConfigure});

  final VoidCallback onConfigure;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          leading: const Icon(Icons.dns_outlined),
          title: const Text('设置 OAS 地址'),
          onTap: onConfigure,
          trailing: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}
