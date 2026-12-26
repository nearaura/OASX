import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';

import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/common/feedback.dart';
import 'package:oasx/ui/common/layout/independent_layout.dart';
import 'package:oasx/ui/common/navigator/page_navigation.dart';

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
    showFeedback(context, 'loginNotAvailable'.tr());
  }

  @override
  Widget build(BuildContext context) => IndependentLayout(
    title: 'loginTitle'.tr(),
    content: Form(
      key: _form,
      child: [
        TextFormField(
          keyboardType: TextInputType.url,
          decoration: InputDecoration(labelText: 'loginServerLabel'.tr()),
          validator: (value) => value == null || value.trim().isEmpty
              ? 'loginServerRequired'.tr()
              : null,
        ),
        const SizedBox(height: 20),
        TextFormField(
          autofillHints: const [AutofillHints.username],
          decoration: InputDecoration(labelText: 'loginUsernameLabel'.tr()),
        ),
        const SizedBox(height: 20),
        TextFormField(
          autofillHints: const [AutofillHints.password],
          obscureText: true,
          onFieldSubmitted: (_) => _submit(),
          decoration: InputDecoration(labelText: 'loginPasswordLabel'.tr()),
        ),
      ].column(),
    ),
    action: [
      FilledButton(onPressed: _submit, child: Text('loginSubmit'.tr())),
      TextButton(
        onPressed: () => replacePathWithPageTransition(
          context,
          context.router,
          '/onboarding',
        ),
        child: Text('onboardingTitle'.tr()),
      ),
    ].column(crossAxisAlignment: CrossAxisAlignment.stretch),
  );
}
