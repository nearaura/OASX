import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

void main() {
  const entry = String.fromEnvironment('OASX_LAYOUT_ENTRY');
  runApp(
    ProviderScope(
      child: OasxApp(
        initialScreen: switch (entry) {
          'setup' => EntryScreen.setup,
          'disconnected' => EntryScreen.disconnected,
          _ => EntryScreen.main,
        },
      ),
    ),
  );
}
