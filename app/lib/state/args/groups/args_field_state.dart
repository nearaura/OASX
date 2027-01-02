import 'package:oasx/state/args/args/args_validator.dart';

const _unset = Object();

class ArgsFieldState {
  const ArgsFieldState({
    this.confirmed,
    this.draft,
    this.draftVersion = 0,
    this.pendingVersion,
    this.error,
  });

  final Object? confirmed;
  final Object? draft;
  final int draftVersion;
  final int? pendingVersion;
  final ArgsValidationError? error;

  bool get isPending => pendingVersion != null;

  ArgsFieldState copyWith({
    Object? confirmed = _unset,
    Object? draft = _unset,
    int? draftVersion,
    Object? pendingVersion = _unset,
    Object? error = _unset,
  }) {
    return ArgsFieldState(
      confirmed: identical(confirmed, _unset) ? this.confirmed : confirmed,
      draft: identical(draft, _unset) ? this.draft : draft,
      draftVersion: draftVersion ?? this.draftVersion,
      pendingVersion: identical(pendingVersion, _unset)
          ? this.pendingVersion
          : pendingVersion as int?,
      error: identical(error, _unset)
          ? this.error
          : error as ArgsValidationError?,
    );
  }
}
