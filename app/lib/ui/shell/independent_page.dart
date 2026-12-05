import 'package:flutter/material.dart';

class IndependentPage extends StatelessWidget {
  const IndependentPage({
    super.key,
    this.disconnected = false,
    required this.onContinue,
  });

  final bool disconnected;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Image.asset(
                      'assets/images/Icon-app.png',
                      width: 44,
                      height: 44,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    disconnected ? '无法连接 OAS' : '首次配置',
                    style: text.headlineMedium,
                  ),
                  const SizedBox(height: 16),
                  if (disconnected)
                    const Text('检查主机是否在线，或更换连接地址。')
                  else
                    const TextField(
                      keyboardType: TextInputType.url,
                      decoration: InputDecoration(
                        labelText: 'OAS 地址',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: onContinue,
                    child: Text(disconnected ? '更换主机' : '打开演示'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
