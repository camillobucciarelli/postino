import '../../../i18n/strings.g.dart';
import '../../domain/account.dart';
import '../../domain/result.dart';
import 'rule_provider.dart';
import 'rule_texts.dart';

/// Why the Regole of an Account of [provider] could not be read or changed, and what to do.
String ruleFailureText(Translations t, ProviderKind provider, Failure failure) {
  final texts = RuleTexts.of(t, provider);
  return switch (failure) {
    RulesScopeFailure() when rulesOfOutlook(provider) => t.regole.failedScopeOutlook,
    RulesScopeFailure() || DriveScopeFailure() || MissingPermissionFailure() => texts.denied,
    CancelledFailure() => texts.cancelled,
    WrongAccountFailure(:final expected) => texts.wrongAccount(expected),
    OfflineFailure() => t.regole.failedOffline,
    RuleUnsureFailure() => texts.unsure,
    AuthFailure() => texts.auth,
    NotFoundFailure() => texts.gone,
    AdminConsentFailure() => t.regole.failedAdmin,
    OrganizationPolicyFailure() => t.connect.organizationPolicy,
    RulesConfirmFailure() => t.regole.failedConfirm,
    RulesServerFailure(:final problem) => switch (problem) {
      RulesServerProblem.missing => t.regole.serverMissing,
      RulesServerProblem.notEncrypted => t.regole.serverNotEncrypted,
      RulesServerProblem.untrusted => t.regole.serverUntrusted,
      RulesServerProblem.referred => t.regole.serverReferred,
      RulesServerProblem.login => t.regole.serverLogin,
    },
    _ => texts.other('$failure'),
  };
}
