import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/args/args/args_validator.dart';

String argsValidationErrorMessage(ArgsValidationError error) {
  var message = error.key.tr();
  for (final entry in error.params.entries) {
    message = message.replaceAll('{${entry.key}}', entry.value);
  }
  return message;
}
