import '../../../core/domain/account.dart';
import '../../../core/domain/result.dart';
import '../../../i18n/strings.g.dart';
import 'rule_provider.dart';

/// Why the Regole of an Account of [provider] could not be read or changed, and what to do.
String ruleFailureText(Translations t, ProviderKind provider, Failure failure) {
  final (:webmail, :company) = ruleProviderOf(provider);
  return switch (failure) {
    RulesScopeFailure() when rulesOfOutlook(provider) => t.regole.failedScopeOutlook,
    RulesScopeFailure() ||
    DriveScopeFailure() ||
    MissingPermissionFailure() => t.regole.failedDenied(company: company, webmail: webmail),
    CancelledFailure() => t.regole.failedCancelled(company: company),
    WrongAccountFailure(:final expected) => t.regole.failedWrongAccount(company: company, address: expected),
    OfflineFailure() => t.regole.failedOffline,
    RuleUnsureFailure() => t.regole.failedUnsure(webmail: webmail),
    AuthFailure() => t.regole.failedAuth(webmail: webmail),
    NotFoundFailure() => t.regole.failedGone(webmail: webmail),
    AdminConsentFailure() => t.regole.failedAdmin,
    OrganizationPolicyFailure() => t.connect.organizationPolicy,
    _ => t.regole.failedOther(webmail: webmail, reason: '$failure'),
  };
}
