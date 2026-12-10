import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

import 'package:oasx/ui/common/layout/independent_layout.dart';

@RoutePage()
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  static const path = '/login';

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();

  void _submit() {
    if (!_form.currentState!.validate()) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('尚未接入 OAS 登录服务。')));
  }

  @override
  Widget build(BuildContext context) => IndependentLayout(
    title: '登录 OAS',
    content: Form(
      key: _form,
      child: Column(
        children: [
          TextFormField(
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(labelText: '服务器地址'),
            validator: (value) =>
                value == null || value.trim().isEmpty ? '请输入服务器地址' : null,
          ),
          const SizedBox(height: 20),
          TextFormField(
            autofillHints: const [AutofillHints.username],
            decoration: const InputDecoration(labelText: '用户名'),
          ),
          const SizedBox(height: 20),
          TextFormField(
            autofillHints: const [AutofillHints.password],
            obscureText: true,
            onFieldSubmitted: (_) => _submit(),
            decoration: const InputDecoration(labelText: '密码'),
          ),
        ],
      ),
    ),
    action: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(onPressed: _submit, child: const Text('登录')),
        TextButton(
          onPressed: () => context.router.replacePath('/setup'),
          child: const Text('首次配置'),
        ),
      ],
    ),
  );
}
