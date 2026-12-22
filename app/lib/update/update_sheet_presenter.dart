import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef AppUpdateSheetPresenter = Future<void> Function(BuildContext context);

// The About page and the automatic host share one sheet; app.dart binds the UI implementation. 见 docs/release.md
final appUpdateSheetPresenterProvider = Provider<AppUpdateSheetPresenter>(
  (ref) => (context) async {},
);
