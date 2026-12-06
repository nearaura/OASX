import 'package:flutter/material.dart';

import '../../onboarding/setup_page.dart';

abstract final class AppRouter {
  static Future<void> openHostConfiguration(BuildContext context) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => SetupPage(
          actionLabel: '完成',
          onContinue: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }
}
