import '../../../core/domain/result.dart';
import '../../../i18n/strings.g.dart';

/// Why the Regole could not be read or changed, and what to do.
String ruleFailureText(Translations t, Failure failure) => switch (failure) {
  RulesScopeFailure() || DriveScopeFailure() || MissingPermissionFailure() => t.regole.failedDenied,
  CancelledFailure() => t.regole.failedCancelled,
  WrongAccountFailure(:final expected) => t.regole.failedWrongAccount(address: expected),
  OfflineFailure() => t.regole.failedOffline,
  RuleUnsureFailure() => t.regole.failedUnsure,
  AuthFailure() => t.regole.failedAuth,
  _ => t.regole.failedOther(reason: '$failure'),
};
