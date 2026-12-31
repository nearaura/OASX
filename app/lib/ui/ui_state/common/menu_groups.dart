import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/instance_state.dart';

Map<String, String> menuGroupLabels() => {
  'home': 'menuHome'.tr(),
  for (final id in instanceTasks.keys) id: id,
  'settings': 'menuSettings'.tr(),
};
